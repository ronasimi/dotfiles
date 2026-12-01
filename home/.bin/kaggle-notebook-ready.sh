#!/usr/bin/env bash
#
# kaggle-notebook-ready.sh — bring up a Kaggle notebook and notify when its
# endpoint is ready.
#
# What it does:
#   1. Opens the notebook URL in your default browser (so you can click
#      "Run all" / launch the app).
#   2. Polls the readiness endpoint (by default the notebook URL) until it
#      returns HTTP 200 (and optionally contains a marker string).
#   3. Sends a desktop notification via notify-send.
#
# Usage:
#   kaggle-notebook-ready.sh [options]
#
# Options:
#   -u URL        Notebook URL to open in the browser (default: Qwen3 notebook)
#   -r URL        Readiness endpoint to poll (default: same as -u)
#   -m STRING     Body marker that must be present in the response (optional)
#   -t TOKEN      Bearer token sent to the readiness endpoint (for private pages)
#   -i SECONDS    Poll interval (default: 15)
#   -T SECONDS    Give up after this many seconds (default: 1800)
#   -s            Do NOT open the browser, only poll
#   -k SLUG       Poll `kaggle kernels status <SLUG>` instead of the HTTP endpoint.
#                 Ready = status COMPLETE (ERROR/FAILED notifies and exits).
#   -g DIR        Full startup: `kaggle kernels push -p DIR` to start a run, then
#                 watch `kaggle kernels logs` for the tunnl.gg URL and verify
#                 GET $URL/v1/models returns 401 anon / 200 with $KAGGLE_AGENT_API_KEY.
#                 DIR must contain kernel-metadata.json (pulled automatically if not).
#   -G URL        Verify a known tunnl.gg base URL only (no push, no log scraping).
#   -h            Help
#
# Env: KAGGLE_URL, KAGGLE_READY_URL, KAGGLE_MARKER, KAGGLE_TOKEN,
#      KAGGLE_AGENT_API_KEY (bearer for /v1), KAGGLE_SLUG (for -g/-G)
#
set -euo pipefail

NOTEBOOK_URL="${KAGGLE_URL:-https://www.kaggle.com/code/ronasimi/swift-1-5-qwen3-8-27b-iq4-xs/}"
READY_URL="${KAGGLE_READY_URL:-$NOTEBOOK_URL}"
MARKER="${KAGGLE_MARKER:-}"
TOKEN="${KAGGLE_TOKEN:-}"
INTERVAL=15
TIMEOUT=1800
OPEN_BROWSER=1
KAGGLE_SLUG=""
TUNNEL_DIR=""
GATEWAY_URL=""

while getopts "u:r:m:t:i:T:sk:g:G:h" opt; do
  case "$opt" in
    u) NOTEBOOK_URL="$OPTARG"; READY_URL="$OPTARG" ;;
    r) READY_URL="$OPTARG" ;;
    m) MARKER="$OPTARG" ;;
    t) TOKEN="$OPTARG" ;;
    i) INTERVAL="$OPTARG" ;;
    T) TIMEOUT="$OPTARG" ;;
    s) OPEN_BROWSER=0 ;;
    k) KAGGLE_SLUG="$OPTARG" ;;
    g) TUNNEL_DIR="$OPTARG" ;;
    G) GATEWAY_URL="$OPTARG" ;;
    h) grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option (see -h)" >&2; exit 2 ;;
  esac
done

notify() {
  # $1 = urgency, $2 = title, $3 = message
  notify-send -u "$1" -a "kaggle-notebook-ready" "$2" "$3" 2>/dev/null || true
}

if [[ "$OPEN_BROWSER" -eq 1 ]]; then
  echo "Opening notebook: $NOTEBOOK_URL"
  xdg-open "$NOTEBOOK_URL" >/dev/null 2>&1 &
  sleep 2   # give the browser a head start before we start polling
fi

deadline=$(( $(date +%s) + TIMEOUT ))
attempt=0

if [[ -n "$TUNNEL_DIR" || -n "$GATEWAY_URL" ]]; then
  SLUG="${KAGGLE_SLUG:-ronasimi/swift-1-5-qwen3-8-27b-iq4-xs}"
  KEY="${KAGGLE_AGENT_API_KEY:-}"

  if [[ -n "$TUNNEL_DIR" ]]; then
    if [[ ! -f "$TUNNEL_DIR/kernel-metadata.json" ]]; then
      echo "Pulling notebook source to $TUNNEL_DIR"
      mkdir -p "$TUNNEL_DIR"
      kaggle kernels pull "$SLUG" -p "$TUNNEL_DIR"
    fi
    echo "Starting run: kaggle kernels push -p $TUNNEL_DIR"
    kaggle kernels push -p "$TUNNEL_DIR"
  fi

  echo "Waiting for tunnl.gg endpoint (every ${INTERVAL}s, timeout ${TIMEOUT}s)${GATEWAY_URL:+ — $GATEWAY_URL}"
  notify normal "Kaggle notebook" "Waiting for tunnl.gg endpoint: $SLUG"
  while (( $(date +%s) < deadline )); do
    attempt=$((attempt + 1))
    status_out="$(kaggle kernels status "$SLUG" 2>&1 || true)"
    if printf '%s' "$status_out" | grep -qE 'KernelWorkerStatus\.(ERROR|FAILED|JOB_STATE_ERROR|JOB_STATE_FAILED)'; then
      notify critical "Kaggle notebook failed" "$status_out"
      exit 1
    fi
    url="$GATEWAY_URL"
    if [[ -z "$url" ]]; then
      url="$(kaggle kernels logs "$SLUG" 2>/dev/null | grep -oE 'https://[a-zA-Z0-9-]+\.tunnl\.gg' | tail -1 || true)"
    fi
    if [[ -n "$url" ]]; then
      anon="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$url/v1/models" 2>/dev/null || echo 000)"
      if [[ "$anon" == "401" && -n "$KEY" ]]; then
        auth_code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -H "Authorization: Bearer $KEY" "$url/v1/models" 2>/dev/null || echo 000)"
        if [[ "$auth_code" == "200" ]]; then
          echo "READY: $url/v1 (401 anon, 200 auth) after ${attempt} attempts"
          notify normal "Kaggle endpoint READY" "$url/v1"
          exit 0
        fi
      fi
      printf '  [%s] attempt %d: %s up (anon %s)\n' "$(date +%H:%M:%S)" "$attempt" "$url" "$anon"
    else
      printf '  [%s] attempt %d: no tunnel URL yet — %s\n' "$(date +%H:%M:%S)" "$attempt" "$status_out"
    fi
    sleep "$INTERVAL"
  done
  notify critical "Kaggle notebook timed out" "tunnl.gg endpoint not ready after ${TIMEOUT}s: $SLUG"
  echo "Timed out after ${TIMEOUT}s." >&2
  exit 1
fi

if [[ -n "$KAGGLE_SLUG" ]]; then
  echo "Polling kaggle kernels status: $KAGGLE_SLUG (every ${INTERVAL}s, timeout ${TIMEOUT}s)"
  notify normal "Kaggle notebook" "Waiting for kernel to finish: $KAGGLE_SLUG"
  while (( $(date +%s) < deadline )); do
    attempt=$((attempt + 1))
    status_out="$(kaggle kernels status "$KAGGLE_SLUG" 2>&1 || true)"
    printf '  [%s] attempt %d: %s\n' "$(date +%H:%M:%S)" "$attempt" "$status_out"
    if printf '%s' "$status_out" | grep -qE 'KernelWorkerStatus\.(COMPLETE|JobStatus\.(COMPLETE|FINISHED))'; then
      echo "READY: $status_out"
      notify normal "Kaggle notebook ready" "Kernel complete: $KAGGLE_SLUG"
      exit 0
    fi
    if printf '%s' "$status_out" | grep -qE 'KernelWorkerStatus\.(ERROR|FAILED|JOB_STATE_ERROR|JOB_STATE_FAILED)'; then
      notify critical "Kaggle notebook failed" "$status_out"
      exit 1
    fi
    sleep "$INTERVAL"
  done
  notify critical "Kaggle notebook timed out" "Kernel not complete after ${TIMEOUT}s: $KAGGLE_SLUG"
  echo "Timed out after ${TIMEOUT}s." >&2
  exit 1
fi

auth_args=()
[[ -n "$TOKEN" ]] && auth_args=(-H "Authorization: Bearer $TOKEN")

echo "Polling: $READY_URL (every ${INTERVAL}s, timeout ${TIMEOUT}s)${MARKER:+, marker: '$MARKER'}"
notify normal "Kaggle notebook" "Opened notebook. Waiting for endpoint: $READY_URL"
while (( $(date +%s) < deadline )); do
  attempt=$((attempt + 1))
  body="$(curl -sL --max-time 30 "${auth_args[@]}" -w $'\n%{http_code}' "$READY_URL" 2>/dev/null || true)"
  code="$(printf '%s' "$body" | tail -n1)"
  rest="${body%$'\n'*}"

  if [[ "$code" == "200" ]]; then
    if [[ -z "$MARKER" ]] || printf '%s' "$rest" | grep -qF -- "$MARKER"; then
      echo "READY after ${attempt} attempts."
      notify normal "Kaggle notebook ready" "Endpoint is up: $READY_URL"
      exit 0
    fi
  fi
  printf '  [%s] attempt %d: HTTP %s\n' "$(date +%H:%M:%S)" "$attempt" "$code"
  sleep "$INTERVAL"
done

notify critical "Kaggle notebook timed out" "Endpoint not ready after ${TIMEOUT}s: $READY_URL"
echo "Timed out after ${TIMEOUT}s." >&2
exit 1
