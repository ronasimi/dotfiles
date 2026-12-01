typeset -U PATH path

# Available to login, interactive, and non-interactive shells (including desktop launchers).
path=("$HOME/.pi/agent/bin" "$HOME/.local/bin" "$HOME/.bin" "$HOME/.cargo/bin" /usr/local/bin $path)
# Drop nonexistent directories, including stale entries inherited from the session.
path=(${^path}(N-/))
export PATH

# Pin durable-subagents to the stable managed launcher, independent of PATH.
export DSA_PI_BIN=/home/ron/.pi/agent/bin/pi

# Load machine-local secrets (see home/.zsh-secrets.example in dotfiles).
[[ -r "$HOME/.zsh-secrets" ]] && source "$HOME/.zsh-secrets"
