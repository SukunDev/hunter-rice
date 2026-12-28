local vars = require("variables")
local fn   = require("hyprland.functions")

-- the shell's panels are Hyprland globals, shell:<name> (registered by the RISE shell: shell.qml)
-- Quest Board (launcher): a tap on Super opens it on release. Without the interrupts Super+1 would open it too,
-- so every Super+<key> also sends launcherInterrupt, without consuming the key (bindin catch-all broke in 0.55).
-- A Super+<key> you add in user.lua needs its interrupt as well:
--   hl.bind("SUPER + <key>", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + SUPER_L", hl.dsp.global("shell:launcher"), { release = true, description = "Panels: Quest Board (tap)" })
-- after a Super+<key> the release bind above never fires and the interrupt would stick: reset it when Super goes down
hl.bind("SUPER_L", hl.dsp.global("shell:launcherArm"), { ignore_mods = true, non_consuming = true })
for _, key in ipairs({
    -- secondary modifiers: cover every Super+Mod+key combo
    "Control_L", "Control_R", "Shift_L", "Shift_R", "Alt_L", "Alt_R",
    -- workspaces
    "0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
    -- Super+<key> binds below
    "Q", "W", "E", "R", "T", "A", "D", "F", "G", "K", "L", "C", "V", "M", "N", "P", "J", "Tab", "Return",
    "Z", "X", "U", "S", "H", "I", "space", "Escape",
    "Comma", "Period", "slash", "Minus", "Equal", "Backslash",
    "left", "right", "up", "down",
    "Page_Up", "Page_Down", "F12",
    "mouse:272", "mouse:273", "mouse:274", "mouse:275", "mouse:276", "mouse:277",
    "mouse_up", "mouse_down",
}) do
    hl.bind("SUPER + " .. key, hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
end

-- Shell panels
-- `description = "Group: what it does"` puts a bind into Hunter's Notes (Super+/), yours in user.lua too
hl.bind("SUPER + slash", hl.dsp.global("shell:keys"), { description = "Panels: Hunter's Notes (this list)" })
hl.bind(vars.kbStatus, hl.dsp.global("shell:altar"), { description = "Panels: Hunter Status" })        -- Hunter Status
hl.bind("SUPER + I", hl.dsp.global("shell:settings"), { description = "Panels: Options" })       -- Options
hl.bind("SUPER + N", hl.dsp.global("shell:ward"), { description = "Panels: Hunter's Kit" })           -- Hunter's Kit (also Super+A)
hl.bind("SUPER + P", hl.dsp.global("shell:pact"), { description = "Panels: Wyverian Gateway (VPN)" })           -- Wyverian Gateway (VPN)
hl.bind("SUPER + A", hl.dsp.global("shell:quick"), { description = "Panels: Hunter's Kit" })          -- Hunter's Kit
hl.bind("SUPER + SHIFT + W", hl.dsp.global("shell:wall"), { description = "Panels: Scenery (wallpapers)" })   -- Scenery
hl.bind("SUPER + Tab", hl.dsp.global("shell:overview"), { description = "Panels: Hunting Map" })     -- Hunting Map
hl.bind("SUPER + J", hl.dsp.global("shell:quests"), { description = "Panels: Quest Log" })         -- Quest Log
hl.bind(vars.kbSession, hl.dsp.global("shell:power"), { description = "Panels: Camp (power menu)" })
hl.bind(vars.kbPower, hl.dsp.global("shell:power"), { description = "Panels: Camp (power menu)" })
hl.bind(vars.kbLock, hl.dsp.exec_cmd(vars.lockCmd), { description = "Panels: Lock" })
hl.bind(vars.kbRestoreLock, hl.dsp.exec_cmd(vars.lockCmd), { locked = true, description = "Panels: Bring the lock back" }) -- the lock crashed: bring it back (the session is still locked, hence locked)

-- Brightness: set by the shell (services/Backlight), so the OSD moves at once and brightnessctl catches up
hl.bind("XF86MonBrightnessUp", hl.dsp.global("shell:briUp"), { locked = true, repeating = true, description = "Media: Brightness" })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("shell:briDown"), { locked = true, repeating = true, description = "Media: Brightness" })

-- Media
hl.bind("CTRL + SUPER + Space", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media: Play / pause" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media: Play / pause" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("CTRL + SUPER + Equal", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media: Next song" })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media: Next song" })
hl.bind("CTRL + SUPER + Minus", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media: Previous song" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media: Previous song" })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { locked = true })

-- Kill/restart
hl.bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd(vars.rice .. " kill"), { release = true, description = "Tools: Stop the shell" })
hl.bind("CTRL + SUPER + ALT + R", hl.dsp.exec_cmd(vars.rice .. " restart"), { release = true, description = "Tools: Restart the shell" })

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(vars.kbGoToWs .. " + " .. key, fn.wsaction("focus", "", i), { description = "Workspaces: Go to workspace" })
    hl.bind(vars.kbMoveWinToWs .. " + " .. key, fn.wsaction("move", "", i), { description = "Workspaces: Move window to workspace" })
    hl.bind(vars.kbGoToWsGroup .. " + " .. key, fn.wsaction("focus", "group", i), { description = "Workspaces: Go to group of ten" })
    hl.bind(vars.kbMoveWinToWsGroup .. " + " .. key, fn.wsaction("move", "group", i), { description = "Workspaces: Move window to group of ten" })
end

-- Go to workspace -1/+1
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }))
hl.bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), { repeating = true, description = "Workspaces: Previous / next" })
hl.bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), { repeating = true, description = "Workspaces: Previous / next" })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + Page_down", hl.dsp.focus({ workspace = "+1" }), { repeating = true })

-- Go to workspace group -1/+1
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "-10" }))
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "+10" }))

-- Move window to workspace -1/+1
hl.bind("SUPER + ALT + Page_Up", hl.dsp.window.move({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + ALT + Page_Down", hl.dsp.window.move({ workspace = "+1" }), { repeating = true })
hl.bind("SUPER + ALT + mouse_down", hl.dsp.window.move({ workspace = "-1" }))
hl.bind("SUPER + ALT + mouse_up", hl.dsp.window.move({ workspace = "+1" }))
hl.bind("CTRL + SUPER + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { repeating = true, description = "Workspaces: Take window along" })
hl.bind("CTRL + SUPER + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { repeating = true, description = "Workspaces: Take window along" })

-- Move window to/from special workspace
hl.bind("CTRL + SUPER + SHIFT + up", hl.dsp.window.move({ workspace = "special:special" }))
hl.bind("CTRL + SUPER + SHIFT + down", hl.dsp.window.move({ workspace = "e+0" }))
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special" }), { description = "Workspaces: Window to the special workspace" })

-- Alt-Tab: the shell's window switcher (cards with live thumbnails, most recent first). Hold Alt, Tab / Shift+Tab to
-- choose, let go of Alt to focus. Hyprland sends no Alt release once Tab was pressed, so the switcher also watches
-- Alt itself (bin/modup.py, needs the input group); the release binds cover the rest
hl.bind("ALT + Tab", hl.dsp.global("shell:switchNext"), { repeating = true, description = "Windows: Switch window" })
hl.bind("SHIFT + ALT + Tab", hl.dsp.global("shell:switchPrev"), { repeating = true, description = "Windows: Switch window, backwards" })
hl.bind("ALT + Alt_L", hl.dsp.global("shell:switchCommit"), { release = true })
hl.bind("SHIFT + ALT + Alt_L", hl.dsp.global("shell:switchCommit"), { release = true })
hl.bind("ALT + Escape", hl.dsp.global("shell:switchCancel"))

-- Window groups
hl.bind("CTRL + ALT + Tab", hl.dsp.group.next(), { repeating = true, description = "Window groups: Next in group" })
hl.bind("CTRL + SHIFT + ALT + Tab", hl.dsp.group.prev(), { repeating = true, description = "Window groups: Previous in group" })
hl.bind(vars.kbToggleGroup, hl.dsp.group.toggle(), { description = "Window groups: Make / dissolve" })
hl.bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }), { description = "Window groups: Take window out" })
-- group.lock() only took over lock_active()'s meaning in 0.57; on 0.56 lock() is the all-groups lock
local kbLockGroup = hl.version():match("^0%.5[0-6]%.") and hl.dsp.group.lock_active() or hl.dsp.group.lock()
hl.bind("SUPER + SHIFT + Comma", kbLockGroup, { description = "Window groups: Lock" })

-- Window actions
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }), { description = "Windows: Focus" })
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }), { description = "Windows: Focus" })
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }), { description = "Windows: Focus" })
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }), { description = "Windows: Focus" })
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ direction = "left" }), { description = "Windows: Move" })
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "right" }), { description = "Windows: Move" })
hl.bind("SUPER + SHIFT + up", hl.dsp.window.move({ direction = "up" }), { description = "Windows: Move" })
hl.bind("SUPER + SHIFT + down", hl.dsp.window.move({ direction = "down" }), { description = "Windows: Move" })
hl.bind("SUPER + Minus", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { repeating = true, description = "Windows: Width" })
hl.bind("SUPER + Equal", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { repeating = true, description = "Windows: Width" })
hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { repeating = true, description = "Windows: Height" })
hl.bind("SUPER + SHIFT + Equal", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { repeating = true, description = "Windows: Height" })
hl.bind("SUPER + ALT + left", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { repeating = true, description = "Windows: Resize" })
hl.bind("SUPER + ALT + right", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { repeating = true, description = "Windows: Resize" })
hl.bind("SUPER + ALT + up", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { repeating = true, description = "Windows: Resize" })
hl.bind("SUPER + ALT + down", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { repeating = true, description = "Windows: Resize" })

hl.bind("SUPER + SHIFT + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Windows: Drag" })
hl.bind(vars.kbMoveWindow, hl.dsp.window.drag(), { mouse = true, description = "Windows: Drag" })
hl.bind("SUPER + mouse:272", hl.dsp.window.resize(), { mouse = true, description = "Windows: Drag to resize" })
hl.bind(vars.kbResizeWindow, hl.dsp.window.resize(), { mouse = true, description = "Windows: Drag to resize" })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.center(), { description = "Windows: Centre" })
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.center())
hl.bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end, { description = "Windows: Picture in picture" })
hl.bind(vars.kbPinWindow, hl.dsp.window.pin(), { description = "Windows: Pin on every workspace" })
hl.bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Windows: Fullscreen" })
hl.bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }), { description = "Windows: Maximize" })
hl.bind(vars.kbToggleWindowFloating, hl.dsp.window.float(), { description = "Windows: Float" })
hl.bind(vars.kbCloseWindow, hl.dsp.window.close(), { description = "Windows: Close" })

-- Special workspace toggles
hl.bind(vars.kbSpecialWs, fn.toggle_special("special"), { description = "Workspaces: Special workspace" })
hl.bind(vars.kbSystemMonitorWs, fn.toggle_special("sysmon"), { description = "Apps: System monitor" })
hl.bind(vars.kbMusicWs, fn.toggle_special("music"), { description = "Apps: Music" })
hl.bind(vars.kbCommunicationWs, fn.toggle_special("communication"), { description = "Apps: Chat" })
hl.bind(vars.kbTodoWs, fn.toggle_special("todo"), { description = "Apps: To-dos" })

-- Apps
hl.bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal), { description = "Apps: Terminal" })
hl.bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser), { description = "Apps: Browser" })
hl.bind(vars.kbEditor, function() if vars.apps.editor then hl.exec_cmd(vars.apps.editor) end end, { description = "Apps: Editor" })
hl.bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer), { description = "Apps: Files" })
hl.bind("CTRL + ALT + V", hl.dsp.global("shell:mixer"), { description = "Panels: Hunting Horn (mixer)" })    -- Hunting Horn (sound mixer)

-- Utilities
hl.bind("Print", hl.dsp.global("shell:shot"), { description = "Tools: Snapshot" })
hl.bind("SUPER + SHIFT + S", hl.dsp.global("shell:shot"), { description = "Tools: Snapshot" })
hl.bind("SUPER + ALT + R", fn.record(false, true), { description = "Tools: Record screen with sound" })
hl.bind("CTRL + ALT + R", fn.record(false, false), { description = "Tools: Record screen" })
hl.bind("SUPER + SHIFT + ALT + R", fn.record(true, false), { description = "Tools: Record an area" })
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Tools: Pick a colour" })
hl.bind("SUPER + SHIFT + U", hl.dsp.exec_cmd("hyprctl kill"), { description = "Tools: Kill a window by click" })
-- Volume
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(vars.rice .. " micmute"), { locked = true, description = "Media: Mute microphones" }) -- every mic: the key's LED follows the built-in one
hl.bind("XF86TouchpadToggle", fn.touchpad_toggle, { description = "Tools: Touchpad on / off" })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, description = "Media: Mute" })
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, description = "Media: Mute" })
hl.bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l " ..
        (vars.volumeMax / 100) .. " @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
    ),
    { locked = true, repeating = true, description = "Media: Volume" }
)
hl.bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    { locked = true, repeating = true, description = "Media: Volume" }
)

-- Sleep
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd(vars.sleepGestureCmd), { locked = true, description = "Tools: Sleep" })

-- Clipboard
hl.bind("SUPER + V", hl.dsp.global("shell:clip"), { description = "Panels: Item Box (clipboard)" })
hl.bind("SUPER + Period", hl.dsp.global("shell:charms"), { description = "Panels: Charm Pouch (emoji)" })
hl.bind(
    "CTRL + SHIFT + ALT + V",
    hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"'),
    { locked = true }
)

-- Testing
hl.bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    ),
    { description = "Tools: Test notification" } -- keep this one last: Hunter's Notes takes what follows for yours (user.lua)
)
