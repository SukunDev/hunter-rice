# Installing RISE

[← back to the README](../README.md)

```sh
git clone https://github.com/SukunDev/hunter-rice ~/Documents/hunter-rice
~/Documents/hunter-rice/install.sh
```

> [!NOTE]
> RISE brings its own Hyprland config. Before it links `~/.config/hypr`, `kitty` and `qtengine`, the installer checks the config with `Hyprland --verify-config` and stops if it fails, so a broken config never reaches your login. A folder already there is moved to `<name>.bak-<date>`, never deleted.

## Installer flags

| | |
|---|---|
| `./install.sh` | links the Hyprland config, the shell, fonts, kitty/qt themes and the `rice` script, copies the bundled wallpapers to `~/Pictures/Wallpapers`, turns on the release check, starts RISE |
| `./install.sh --remove` | stops RISE, turns off the release check and removes the shell links; the repo is untouched |
| `./install.sh --niri` | also links the niri config, for a RISE session on [niri](COMPOSITORS.md#niri) |
| `./install.sh --sway` | also links the sway config and adds a "RISE (Sway)" login session (sudo), see [Sway](COMPOSITORS.md#sway--swayfx) |
| `./install.sh --restore-glyph` | points `~/.config/{hypr,kitty,qtengine}` back at glyph-rice, if you had it |
| `./install.sh --sddm` | login theme (sudo); preview first: `sddm-greeter-qt6 --test-mode --theme sddm/rise` |
| `./install.sh --sddm-off` | drops the RISE login theme, back to the one set before (sudo) |
| `boot/install-boot.sh` | GRUB "Select your quest" menu + Plymouth splash (sudo); undo with `--off` |

| repo | goes to |
|---|---|
| `hypr/` | `~/.config/hypr` (Hyprland: binds, rules, autostart, defaults) |
| `niri/` | `~/.config/niri` (only with `--niri`) |
| `sway/` | `~/.config/sway` (only with `--sway`) |
| `quickshell/rise/` | `~/.config/quickshell/rise` |
| `bin/rice` | `~/.config/quickshell/rice/rice`, `~/.local/bin/rice` |
| `quickshell/rise/term/` | `kitty/` `qtengine/` `starship.toml` `fastfetch/` `cava/` `gtk-*/gtk.css` `qtengine.colors` in `~/.config`; `fish/rise.fish` in `~/.config/fish/conf.d`, if you use fish |
| `quickshell/rise/term/btop/` | `~/.config/btop`: the theme is linked, `btop.conf` is a copy of your own |
| `fonts/` | `~/.local/share/fonts/rise` |
| `systemd/rise-update.*` | `~/.config/systemd/user` (the release check) |


## The `rice` command

`rice start`, `rice restart`, `rice kill` and `rice lock` control the shell. `rice do <action>` runs any panel or
action (`rice do` lists them: `overview`, `quick`, `settings`, `switchNext`…), so the binds of any compositor can reach the
shell; on Hyprland the binds use its globals (`shell:<action>`) instead. Your own Hyprland binds and tweaks go in
`~/.config/rise/user.lua`, loaded last and never touched by updates; your own kitty
settings go in `~/.config/rise/kitty-user.conf`. The shell keeps its settings in `~/.config/rise/`
(`rules.json`) and `~/.local/state/rice/rise.json`, caches in `~/.cache/rise/`.

> [!TIP]
> Add yourself to the `input` group (`sudo usermod -aG input $USER`, then log in again) so letting go of Alt focuses the window in Alt-Tab: Hyprland reports no modifier release once Tab was pressed, so the switcher reads the Alt key from `/dev/input` while it is open (`bin/modup.py`, nothing else is read). Without it, pick with Enter or a click.


## Updates

Updating is one command: `rice update`. It fast-forwards the repo to the newest release (tags `v1.2.3`) and reruns `install.sh` only if the install files changed; the shell reloads everything else by itself.

Every 6 hours `rise-update.timer` asks GitHub for the newest release. By default it only tells you, once per release, with a notification: click it (on the toast or later in Hunter's Kit) to update. Prefer not to be asked? `rice auto on` installs new releases as they come, with a notification afterwards.

Either way it refuses, and says why, when the repo has uncommitted changes, is not on `main`, or has commits the release lacks, so your own edits are never overwritten.

| | |
|---|---|
| `rice update [tag]` | install the newest release (or the given one) |
| `rice auto on` / `rice auto off` | install new releases by themselves / only announce them (default) |
| `rice auto` | which one is on |
| `rice check` | look for a new release now |
| `systemctl --user disable --now rise-update.timer` | stop looking altogether |

To publish a release: `git tag -a v1.2.3 -m "RISE v1.2.3" && git push origin v1.2.3`, or create a release on GitHub (it makes the tag).

## Dependencies

| | |
|---|---|
| **Compositor** | `hyprland` 0.56+ (Lua config), or `niri` 26.04+ (+ `xwayland-satellite`), or `swayfx` / `sway` 1.12, or another wlroots compositor |
| **Shell** | `quickshell` 0.3+ (Qt 6.9+) · `python3` · `jq` · `curl` (weather, lyrics from lrclib) |
| **Session** | `polkit-gnome` · `gnome-keyring` · `wl-clipboard` + `cliphist` · `hypridle` · `hyprsunset` (night light) · `brightnessctl` · `playerctl` · `wireplumber` · `trash-cli` · `bluez-utils` (`mpris-proxy`) |
| **Tools** | `grim` + `slurp` (Snapshot) · `gpu-screen-recorder` · `hyprpicker` · `ydotool` · `thunar` · `pavucontrol` |
| **Look** | `imagemagick` (screen-sized wallpaper copies) · `kitty` (image logo in fastfetch) · `papirus-icon-theme` |
| **Other compositors** | `wlr-randr` (display modes) · `wlopm` (screens off when idle) · `wlsunset` (night light on niri, sway and the rest) |
| **Optional** | `fd` (files in the Quest Board) · `tesseract` + `tesseract-data-eng` or your languages (text in Snapshot) · `sddm` (login theme) · `grub` + `plymouth` (boot themes) · `qt6-shadertools` (only to rebuild the shaders: `qsb --qt6`) |

Fonts are bundled under the OFL in `fonts/`: **Cinzel**, **Zen Maru Gothic** and **Yuji Syuku** (subset to the glyphs RISE uses).


## Colours

<img src="assets/palette.png" width="720" alt="Elgado Night palette">

**Elgado Night**, dark by default, with a parchment-and-ink light theme. Crimson marks the one live thing on screen; brass is
decoration only, never a state. Options → Style can also take colour from the wallpaper or another palette.
Four wallpapers are bundled in `quickshell/rise/assets/walls/` (**magnamalo-dusk** is the default).


## Beyond the shell

| | how |
|---|---|
| **VS Code**: "RISE · Sunbreak" colour theme | `apps/vscode/build.sh && code --install-extension apps/vscode/rise-sunbreak.vsix`, then `Ctrl` `K` `Ctrl` `T` |
| **Chrome**: frame, toolbar, tabs, new-tab page | `chrome://extensions` → Developer mode → Load unpacked → `apps/chrome` |

