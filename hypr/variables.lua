-- RISE · Sunbreak — values the config files share. Change them from ~/.config/rise/user.lua, e.g.
--   require("variables").apps.editor = "codium"
-- Binds read `apps` and `sleepGestureCmd` when pressed, so changing those there is enough; anything bound at load
-- (terminal, browser…) needs an unbind + bind in user.lua.

local home   = os.getenv("HOME")

-- Elgado Night (the shell's palette); the shell repaints with the live palette once it starts
local c      = {
    bg      = "090B12",
    panel   = "10131D",
    tile    = "181C2A",
    line    = "272C3F",
    mute    = "4A506B",
    fg      = "E8E4D8",
    crimson = "C72A5C",
    glow    = "FF5C93",
    brass   = "C9A35B",
    brassD  = "5E4D2E",
}

-- RISE_NESTED=1 Hyprland -c ~/.config/hypr/hyprland.lua — a nested session for testing: the session daemons
-- already run outside
local nested = os.getenv("RISE_NESTED") ~= nil
-- full path: ~/.local/bin isn't in Hyprland's PATH
local rice   = home .. "/.config/quickshell/rice/rice"

return {
    colors                     = c,
    nested                     = nested,

    -- Shell
    rice                       = rice,
    lockCmd                    = rice .. " lock", -- the shell's lock; never a second one

    -- Apps
    terminal                   = "kitty -1", -- single instance: new windows come from the running process, ~40 ms
    browser                    = "google-chrome-stable",
    fileExplorer               = "thunar",
    audioSettings              = "pavucontrol",
    -- what a special workspace launches when it is empty, and the editor (Super+Shift+K). Not installed: the
    -- workspace just opens empty
    apps                       = {
        sysmon        = "kitty --class btop -T btop btop",
        music         = "spotify-launcher",
        communication = "discord",
    },

    -- Touchpad
    touchpadDisableTyping      = false,
    touchpadScrollFactor       = 0.3,
    gestureFingers             = 4,
    workspaceSwipeFingers      = 3,
    gestureFingersMore         = 5,

    -- Blur
    blurEnabled                = true,
    blurSpecialWs              = false,
    blurPopups                 = true,
    blurInputMethods           = true,
    blurSize                   = 8,
    blurPasses                 = 2,
    blurXray                   = false,

    -- Shadow: a faint crimson glow on focus
    shadowEnabled              = true,
    shadowRange                = 24,
    shadowRenderPower          = 3,
    shadowColour               = "rgba(" .. c.crimson .. "30)",

    -- Gaps
    workspaceGaps              = 15,
    windowGapsIn               = 6,
    windowGapsOut              = 14,

    -- Window styling
    windowOpacity              = 1,
    windowRounding             = 12,
    windowBorderSize           = 2,
    activeWindowBorderColour   = {
        colors = { "rgb(" .. c.crimson .. ")", "rgb(" .. c.brass .. ")" },
        angle = 135,
    },
    inactiveWindowBorderColour = "rgb(" .. c.line .. ")",

    -- Misc
    volumeStep                 = 5,
    volumeMax                  = 100,
    cursorTheme                = "Bibata-Modern-Classic",
    cursorSize                 = 23,
    sleepGestureCmd            = "systemctl suspend-then-hibernate || systemctl suspend", -- no hibernation: plain sleep

    ------------------
    ---- KEYBINDS ----
    ------------------

    -- Workspaces
    kbMoveWinToWs              = "SUPER + ALT",
    kbMoveWinToWsGroup         = "CTRL + SUPER + ALT",
    kbGoToWs                   = "SUPER",
    kbGoToWsGroup              = "CTRL + SUPER",
    kbNextWs                   = "CTRL + SUPER + Right",
    kbPrevWs                   = "CTRL + SUPER + Left",

    -- Window groups (Alt+Tab is the shell's window switcher; cycling inside a group is Ctrl+Alt+Tab)
    kbUngroup                  = "SUPER + U",
    kbToggleGroup              = "SUPER + Comma",

    -- Window actions
    kbMoveWindow               = "SUPER + Z",
    kbResizeWindow             = "SUPER + X",
    kbWindowPip                = "SUPER + ALT + backslash",
    kbPinWindow                = "SUPER + SHIFT + P", -- Super+P is the VPN panel
    kbWindowFullscreen         = "SUPER + ALT + F",
    kbWindowBorderedFullscreen = "SUPER + F", -- maximized: keeps the bar and the gaps
    kbToggleWindowFloating     = "SUPER + ALT + space",
    kbCloseWindow              = "SUPER + Q",

    -- Special workspaces
    kbSpecialWs                = "SUPER + S",
    kbSystemMonitorWs          = "CTRL + SHIFT + Escape",
    kbMusicWs                  = "SUPER + M",
    kbCommunicationWs          = "SUPER + D",
    kbTodoWs                   = "SUPER + R",

    -- Apps
    kbTerminal                 = "SUPER + Return",
    kbBrowser                  = "SUPER + W",
    kbEditor                   = "SUPER + SHIFT + K",
    kbFileExplorer             = "SUPER + E",

    -- Shell
    kbSession                  = "CTRL + ALT + Delete",
    kbPower                    = "SUPER + Escape",
    kbStatus                   = "SUPER + Space", -- Hunter Status
    kbLock                     = "SUPER + L",
    kbRestoreLock              = "SUPER + ALT + L",
}
