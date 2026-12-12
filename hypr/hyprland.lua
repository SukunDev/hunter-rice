-- RISE · Sunbreak — Hyprland config. ~/.config/hypr links here (install.sh).
-- These are the defaults the shell starts from; once it is up it repaints borders, groups, gaps, blur and motion
-- from Options (Theme.apply) and sets monitor, input and idle from its house rules (settings/Rules.qml).
-- Your own binds and tweaks go in ~/.config/rise/user.lua: outside the repo, so `rice update` never touches it.

-- Monitor: let Hyprland pick; the shell applies the scale chosen in Options → Display
hl.monitor({ output = "", mode = "highres", position = "auto", scale = "auto" })

-- XWayland is scaled by Hyprland: blurry on HiDPI but the right size at any scale. For crisp apps at an integer scale,
-- put this in user.lua:  hl.config({ xwayland = { force_zero_scaling = true } }); hl.env("GDK_SCALE", "2")

require("hyprland.env")
require("hyprland.general")
require("hyprland.input")
require("hyprland.misc")
require("hyprland.animations")
require("hyprland.decoration")
require("hyprland.group")
require("hyprland.execs")
require("hyprland.rules")
require("hyprland.gestures")
require("hyprland.keybinds")

-- your layer on top: ~/.config/rise/user.lua (install.sh moves an old ~/.config/hypr/user.lua there)
local user = os.getenv("HOME") .. "/.config/rise/user.lua"
local f = io.open(user)
if f then f:close(); dofile(user) end
