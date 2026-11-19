---------------------
---- VARIABLES   ----
---------------------
local mainMod     = "SUPER"
local terminal    = "uwsm app -- kitty --class 'super-enter'"
local fileManager = "uwsm app -- thunar"
local menu        = "uwsm app -- walker"
local fx          = __require("functions")

-- Declared here so gesture handlers can reference the implementation below.
local toggle_recent_special_workspace
local cycle_special_workspaces
local last_visible_special

local function hide_special_or_toggle_overview()
    local workspace = hl.get_active_special_workspace()
    if workspace then
        local name = workspace.addressable_name or workspace.name
        local target = name:gsub("^special:", "")
        last_visible_special = "special:" .. target
        hl.dispatch(hl.dsp.workspace.toggle_special(target))
    elseif hl.plugin.hymission ~= nil then
        hl.plugin.hymission.toggle()
    end
end

-----------------------------
---- CUSTOM ACTIONS/GESTURES ----
-----------------------------
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({
    fingers = 3,
    direction = "down",
    action = function()
        cycle_special_workspaces()
    end,
})
hl.gesture({
    fingers = 3,
    direction = "up",
    action = hide_special_or_toggle_overview,
})

-- Native 2-finger pinch zoom follows the cursor. Keyboard zoom binds below
-- provide precise step/toggle control as well.
hl.gesture({ fingers = 2, direction = "pinch", action = "cursor_zoom", zoom_level = 1, mode = "live" })

---------------------------------
---- HYPRGRASS TOUCH GESTURES ----
---------------------------------
if hl.plugin.hyprgrass ~= nil then
    hl.plugin.hyprgrass.gesture({
        pattern = { kind = "swipe", fingers = 3, direction = "horizontal" },
        action = "workspace",
    })

    hl.plugin.hyprgrass.gesture({
        pattern = { kind = "swipe", fingers = 3, direction = "down" },
        action = function()
            cycle_special_workspaces()
        end,
    })

    hl.plugin.hyprgrass.gesture({
        pattern = { kind = "swipe", fingers = 3, direction = "up" },
        action = hide_special_or_toggle_overview,
    })

    -- Swipe down from top edge: Toggle Overview (Hymission)
    hl.plugin.hyprgrass.gesture({
        pattern = { kind = "edge", origin = "u", direction = "d" },
        action = function()
            if hl.plugin.hymission ~= nil then
                hl.plugin.hymission.toggle()
            end
        end,
    })

    -- Swipe up from bottom edge: Toggle System Monitoring
    hl.plugin.hyprgrass.gesture({
        pattern = { kind = "edge", origin = "d", direction = "u" },
        action = function()
            hl.dispatch(hl.dsp.workspace.toggle_special("system-monitoring"))
        end,
    })
end

---------------------
---- KEYBINDINGS ----
---------------------

-- System & Power
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || uwsm stop"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd([[hyprshutdown -t 'Restarting System...' --post-cmd 'systemctl reboot']]))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd([[hyprshutdown -t 'Powering Off...' --post-cmd 'systemctl poweroff']]))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("systemctl suspend"))
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("dunstctl history-pop"))

-- Lid Switches
hl.bind("switch:off:Lid Switch", hl.dsp.dpms({ action = "enable" }), { locked = true })
hl.bind("switch:on:Lid Switch", function()
    hl.dispatch(hl.dsp.exec_cmd("loginctl lock-session"))
    hl.timer(function()
        hl.dispatch(hl.dsp.dpms({ action = "disable" }))
    end, { timeout = 800, type = "oneshot" })
end, { locked = true })

-- Core Launchers
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + ALT + RETURN", hl.dsp.exec_cmd("uwsm app -- kitty"))
hl.bind(mainMod .. " + SHIFT + RETURN", hl.dsp.exec_cmd("uwsm app -- kitty --class 'super-shift-enter'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("uwsm app -- hyprland-run"))
hl.bind(mainMod .. " + K", hl.dsp.exec_cmd("/home/ron/Projects/Jeevus/build/jeevus-cli toggle"))
-- Hyprneuro application-aware assistant overlay (toggle bottom-right layer-shell UI)
hl.bind(mainMod .. " + ALT + H", hl.dsp.exec_cmd("/home/ron/Projects/Hyprneuro/python/.venv/bin/hyprneuro ui toggle"))

-- Window Management
hl.bind(mainMod .. " + X", hl.dsp.window.close())
hl.bind(mainMod .. " + SPACE", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pin())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))

-- Focus the opposite window mode (i3-style focus mode_toggle)
hl.bind(mainMod .. " + CTRL + SPACE", fx.focus_other_mode)

-- Urgent window if one exists, otherwise the last-focused window.
hl.bind(mainMod .. " + U", fx.focus_urgent_or_last)

-- Layout Toggle
local current_layout = "dwindle"
hl.bind(mainMod .. " + J", function()
    current_layout = (current_layout == "master") and "dwindle" or "master"
    hl.dispatch(hl.dsp.exec_cmd("hyprctl keyword general:layout " .. current_layout))
end)

-- Window Focus & Movement
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

hl.bind(mainMod .. " + SLASH", hl.dsp.layout("togglesplit"))

-- Directional Split Preselect Binds
hl.bind(mainMod .. " + ALT + left", function() fx.preselect_with_border("l", 0) end)
hl.bind(mainMod .. " + ALT + right", function() fx.preselect_with_border("r", 180) end)
hl.bind(mainMod .. " + ALT + up", function() fx.preselect_with_border("u", 90) end)
hl.bind(mainMod .. " + ALT + down", function() fx.preselect_with_border("d", 270) end)

-- Native tiled mouse movement. SUPER+LMB keeps tiled windows in the layout
-- and reorders/reinserts them according to the pointer's drop position.
-- Precise mouse placement is enabled only for the duration of the drag so the
-- normal Dwindle configuration remains identical to the original config.
hl.bind(mainMod .. " + mouse:272", fx.tiled_drag, { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Tilde/tmux: launch if absent, otherwise show/hide; keep swipe behavior.
hl.bind(mainMod .. " + GRAVE", fx.toggle_tilde)
hl.bind(mainMod .. " + SHIFT + GRAVE", hl.dsp.window.move({ workspace = "special:system-monitoring" }))

-- Native, self-contained special-workspace handlers. No external module methods,
-- subprocesses, sleeping, or polling. Cycle occupied monitoring, Pi, Hermes, and park-N workspaces.
local SYSTEM_MONITORING = "special:system-monitoring"
local MAX_PARKED_WORKSPACES = 90

-- Bounded, in-memory MRU of occupied managed special workspaces.
-- No external processes, delayed jobs, or polling are used.
local recent_special_workspaces = {}

local function is_managed_special(name)
    if name == SYSTEM_MONITORING or name == "special:pi" or name == "special:hermes" then return true end
    if type(name) ~= "string" then return false end
    local n = tonumber(name:match("^special:park%-(%d+)$"))
    return n ~= nil and n >= 1 and n <= MAX_PARKED_WORKSPACES
end

local function remember_special(name)
    if not is_managed_special(name) then return end
    for index = #recent_special_workspaces, 1, -1 do
        if recent_special_workspaces[index] == name then
            table.remove(recent_special_workspaces, index)
        end
    end
    table.insert(recent_special_workspaces, 1, name)
    if #recent_special_workspaces > MAX_PARKED_WORKSPACES + 2 then
        table.remove(recent_special_workspaces)
    end
end

local function special_workspace_name(workspace)
    if not workspace then return nil end
    local name = workspace.addressable_name or workspace.name
    if type(name) ~= "string" then return nil end
    if workspace.special and name:sub(1, 8) ~= "special:" then
        return "special:" .. name
    end
    return name
end

local function occupied_special_workspaces()
    local parked = {}
    local monitoring, pi, hermes = false, false, false
    for _, window in ipairs(hl.get_windows()) do
        local name = special_workspace_name(window.workspace)
        if name == SYSTEM_MONITORING then
            monitoring = true
        elseif name == "special:pi" then
            pi = true
        elseif name == "special:hermes" then
            hermes = true
        elseif name then
            local number = tonumber(name:match("^special:park%-(%d+)$"))
            if number and number >= 1 and number <= MAX_PARKED_WORKSPACES then
                parked[number] = true
            end
        end
    end
    return parked, monitoring, pi, hermes
end

-- Hyprland reports special workspace opening here. A nil workspace denotes
-- hiding it; deliberately retain the last seen name for the next swipe.
hl.on("workspace.special_active", function(workspace)
    if workspace then
        last_visible_special = special_workspace_name(workspace)
        remember_special(last_visible_special)
    end
end)

-- A parked window should be retrievable before its workspace has ever opened.
hl.on("window.move_to_workspace", function(_, workspace)
    if workspace then
        remember_special(special_workspace_name(workspace))
    end
end)

-- On reload, capture a currently visible special workspace when possible.
last_visible_special = special_workspace_name(hl.get_active_special_workspace())
remember_special(last_visible_special)

-- Swipe down to toggle the last used/parked workspace. When stale (its last
-- window closed), use the next known occupied workspace; fall back to the
-- highest parked slot, and finally the original system-monitoring workspace.
toggle_recent_special_workspace = function()
    local parked, monitoring, pi, hermes = occupied_special_workspaces()
    local active = special_workspace_name(hl.get_active_special_workspace())

    local function occupied(name)
        if name == SYSTEM_MONITORING then return monitoring end
        if name == "special:pi" then return pi end
        if name == "special:hermes" then return hermes end
        if type(name) ~= "string" then return false end
        local n = tonumber(name:match("^special:park%-(%d+)$"))
        return n ~= nil and parked[n] == true
    end

    local target
    for _, name in ipairs(recent_special_workspaces) do
        if occupied(name) then
            target = name
            break
        end
    end
    if not target and occupied(active) then target = active end
    if not target then
        for n = MAX_PARKED_WORKSPACES, 1, -1 do
            if parked[n] then
                target = "special:park-" .. n
                break
            end
        end
    end
    if not target then target = SYSTEM_MONITORING end

    -- A second swipe hides the currently displayed target.
    if active == target then
        hl.dispatch(hl.dsp.workspace.toggle_special(target:sub(9)))
        return
    end

    -- Switch specials explicitly so the gesture works even if another special
    -- workspace is already open on this monitor.
    if active and active:sub(1, 8) == "special:" then
        hl.dispatch(hl.dsp.workspace.toggle_special(active:sub(9)))
    end
    remember_special(target)
    hl.dispatch(hl.dsp.workspace.toggle_special(target:sub(9)))
end

local function park_active_window()
    local window = hl.get_active_window()
    if not window then return end
    if window.pinned then return end

    local parked = occupied_special_workspaces()
    for number = 1, MAX_PARKED_WORKSPACES do
        if not parked[number] then
            hl.dispatch(hl.dsp.window.move({
                window = window,
                workspace = "special:park-" .. number,
                follow = false,
            }))
            remember_special("special:park-" .. number)
            return
        end
    end
end

cycle_special_workspaces = function()
    if not hl.get_active_special_workspace() and last_visible_special then
        hl.dispatch(hl.dsp.workspace.toggle_special(last_visible_special:sub(9)))
        return
    end

    local parked, monitoring, pi, hermes = occupied_special_workspaces()
    local names = {}
    if monitoring then
        names[#names + 1] = SYSTEM_MONITORING
    end
    if pi then
        names[#names + 1] = "special:pi"
    end
    if hermes then
        names[#names + 1] = "special:hermes"
    end
    for number = 1, MAX_PARKED_WORKSPACES do
        if parked[number] then
            names[#names + 1] = "special:park-" .. number
        end
    end
    if #names == 0 then return end
    if #names == 1 and special_workspace_name(hl.get_active_special_workspace()) == names[1] then
        return
    end

    local active = special_workspace_name(hl.get_active_special_workspace())
    local next_index = 1
    for index, name in ipairs(names) do
        if name == active then
            hl.dispatch(hl.dsp.workspace.toggle_special(active:sub(9)))
            next_index = index % #names + 1
            active = nil
            break
        end
    end

    if active and active:sub(1, 8) == "special:" then
        hl.dispatch(hl.dsp.workspace.toggle_special(active:sub(9)))
    end
    hl.dispatch(hl.dsp.workspace.toggle_special(names[next_index]:sub(9)))
end

-- Direct local function references: always valid Lua callbacks at bind time.
hl.bind(mainMod .. " + SHIFT + DELETE", park_active_window)
hl.bind(mainMod .. " + DELETE", cycle_special_workspaces)

-- Rebound Tab Actions
hl.bind("ALT + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. " + TAB", function()
    if hl.plugin.hymission ~= nil then
        hl.plugin.hymission.toggle()
    end
end)

hl.bind(mainMod .. " + Next", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + Prior", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Cursor zoom
hl.bind(mainMod .. " + Z", fx.zoom)
hl.bind(mainMod .. " + equal", function() fx.zoom(0.25) end, { repeating = true })
hl.bind(mainMod .. " + minus", function() fx.zoom(-0.25) end, { repeating = true })

-- Toggle blur/shadows/animations for battery or low-latency use. The previous
-- values are snapshotted and restored rather than assuming hard-coded defaults.
hl.bind(mainMod .. " + CTRL + B", fx.toggle_performance_mode)

-- Hardware & Media
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 5"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 5"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pamixer -t"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pactl set-source-mute 0 toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
hl.bind("XF86Display", hl.dsp.exec_cmd("uwsm app -- nwg-displays"))
hl.bind("XF86Favorites", hl.dsp.exec_cmd("uwsm app -- localsend"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("pkill -SIGUSR1 '^waybar$'"))

-- Screenshots
hl.bind("PRINT", hl.dsp.exec_cmd("uwsm app -- grimblast save screen"))
hl.bind("ALT + PRINT", hl.dsp.exec_cmd("uwsm app -- grimblast save active"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("uwsm app -- grimblast copy screen"))
hl.bind("ALT + SHIFT + PRINT", hl.dsp.exec_cmd("uwsm app -- grimblast copy active"))
hl.bind("XF86SelectiveScreenshot", hl.dsp.exec_cmd("uwsm app -- grimblast save area"))
hl.bind("SHIFT + XF86SelectiveScreenshot", hl.dsp.exec_cmd("uwsm app -- grimblast copy area"))

-- Applications
local function run_in_ws(ws, cmd)
    return function()
        hl.dispatch(hl.dsp.focus({ workspace = ws }))
        hl.dispatch(hl.dsp.exec_cmd("uwsm app -- " .. cmd))
    end
end

hl.bind(mainMod .. " + F1", run_in_ws(1, "google-chrome-stable"))
hl.bind(mainMod .. " + ALT + F1", hl.dsp.exec_cmd("uwsm app -- google-chrome-stable --incognito"))
hl.bind(mainMod .. " + F2", run_in_ws(2, "kitty -1"))
hl.bind(mainMod .. " + F3", run_in_ws(3, "thunar"))
hl.bind(mainMod .. " + F4", run_in_ws(4, "code"))
hl.bind(mainMod .. " + F5", run_in_ws(5, "gimp"))
hl.bind(mainMod .. " + F6", run_in_ws(6, "vmware"))
hl.bind(mainMod .. " + F7", run_in_ws(7, "libreoffice --writer"))
hl.bind(mainMod .. " + F8", run_in_ws(8, "env GTK_THEME=Adwaita:dark prusa-slicer"))
hl.bind(mainMod .. " + SHIFT + F12", function()
    local active = special_workspace_name(hl.get_active_special_workspace())
    if active ~= "special:hermes" then
        hl.dispatch(hl.dsp.workspace.toggle_special("hermes"))
    end
    if #hl.get_windows({ class = "com.nousresearch.hermes" }) == 0 then
        hl.dispatch(hl.dsp.exec_cmd("uwsm app -- gtk-launch com.nousresearch.hermes"))
    end
end)
hl.bind(mainMod .. " + F12", function()
    local active = special_workspace_name(hl.get_active_special_workspace())
    if active ~= "special:pi" then
        hl.dispatch(hl.dsp.workspace.toggle_special("pi"))
    end
    if #hl.get_windows({ class = "pi-terminal" }) == 0 then
        hl.dispatch(hl.dsp.exec_cmd("uwsm app -- kitty -1 --class pi-terminal -e tmux new-session -A -s pi -c /home/ron /home/ron/.pi/agent/bin/pi"))
    end
end)

