# RISE beyond Hyprland

[← back to the README](../README.md)

Hyprland gets the full look. The shell talks to the window manager through one layer (`quickshell/rise/services/Wm.qml`),
so it also runs on niri, sway / SwayFX and other wlroots compositors; this page says what changes on each.

## Niri

RISE also runs as a [niri](https://github.com/YaLTeR/niri) session (26.04 or newer): `sudo pacman -S niri xwayland-satellite`,
then `./install.sh --niri`, then pick niri on the login screen. The shell paints niri's borders, tabs, gaps, rounding and
shadow (`~/.config/rise/niri-look.kdl`, reloaded live); your own outputs, layouts and binds go in `~/.config/rise/niri-user.kdl`.

What differs from Hyprland: the Quest Board is `Mod` `D` (niri can't bind a bare tap of Super); window groups are niri's
tabbed columns (`Mod` `,` takes the next window in, `Mod` `U` lets it out, `Mod` `Shift` `,` shows them as tabs); the
Hunting Map shows app icons instead of live thumbnails; no blur, and night light needs `wlsunset`. The rest of the shell, Alt-Tab included, behaves as on Hyprland. Other compositors get the panels too: bind `rice do <action>` in their config.

## Sway / SwayFX

RISE runs on sway 1.12 and, better, on [SwayFX](https://github.com/WillPower3309/swayfx) (`sudo pacman -S swayfx`, a drop-in
replacement), which adds rounded corners, shadows and blur behind the shell's panels. `./install.sh --sway` links the
config and adds a **RISE (Sway)** session to the login screen; your own outputs, layouts and binds go in
`~/.config/rise/sway-user.conf`.

What differs from Hyprland: a tap of `Super` still opens the Quest Board (or `Mod` `D`); borders are one colour (sway draws
no gradients) and windows don't animate; window groups are tabbed containers (`Mod` `,` makes one, `Mod` `Shift` `,` splits
it again); the Hunting Map shows app icons instead of live thumbnails; night light needs `wlsunset`. On plain sway the corners are square
and there is no blur.

## Other compositors

Any wlroots-style compositor with layer-shell and foreign-toplevel (labwc, river, MangoWC, Wayfire…) gets the whole shell
through standard protocols: every panel, Alt-Tab, the Hunting Map (one zone with every window), the lock screen and
notifications. The bar lists the compositor's workspaces if it offers ext-workspace. Optional helpers fill in the rest:
`wlr-randr` (mode and scale in Options → Display), `wlopm` (screens off when idle), `wlsunset` (night light).
What stays with the compositor's own config: borders and their colours, input settings, window rules.

Start the shell from the compositor's autostart with `~/.config/quickshell/rice/rice start`, and bind the panels to
`~/.config/quickshell/rice/rice do <action>` (`rice do` lists them):

<details>
<summary><b>labwc</b> (<code>~/.config/labwc/autostart</code> and <code>rc.xml</code>)</summary>

```sh
# autostart
~/.config/quickshell/rice/rice start &
```

```xml
<!-- inside <keyboard> in rc.xml -->
<keybind key="W-d"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice do launcher'"/></keybind>
<keybind key="W-Tab"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice do overview'"/></keybind>
<keybind key="W-a"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice do quick'"/></keybind>
<keybind key="W-space"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice do altar'"/></keybind>
<keybind key="W-l"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice lock'"/></keybind>
<keybind key="A-Tab"><action name="Execute" command="sh -c '~/.config/quickshell/rice/rice do switchNext'"/></keybind>
```
</details>

<details>
<summary><b>river</b> (<code>~/.config/river/init</code>)</summary>

```sh
rice=~/.config/quickshell/rice/rice
riverctl spawn "$rice start"
riverctl map normal Super D spawn "$rice do launcher"
riverctl map normal Super Tab spawn "$rice do overview"
riverctl map normal Super A spawn "$rice do quick"
riverctl map normal Super Space spawn "$rice do altar"
riverctl map normal Super L spawn "$rice lock"
riverctl map normal Alt Tab spawn "$rice do switchNext"
```
</details>

<details>
<summary><b>MangoWC</b> (<code>~/.config/mango/config.conf</code>)</summary>

```ini
exec-once=~/.config/quickshell/rice/rice start
bind=SUPER,d,spawn_shell,~/.config/quickshell/rice/rice do launcher
bind=SUPER,Tab,spawn_shell,~/.config/quickshell/rice/rice do overview
bind=SUPER,a,spawn_shell,~/.config/quickshell/rice/rice do quick
bind=SUPER,space,spawn_shell,~/.config/quickshell/rice/rice do altar
bind=SUPER,l,spawn_shell,~/.config/quickshell/rice/rice lock
bind=ALT,Tab,spawn_shell,~/.config/quickshell/rice/rice do switchNext
```
</details>

