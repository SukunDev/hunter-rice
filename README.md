<div align="center">

<img src="docs/assets/title.png" width="760" alt="RISE · SUNBREAK: a Monster Hunter Rise: Sunbreak rice for Hyprland + Quickshell">

Kamura's ink meets Elgado's gothic brass: midnight navy, moon silver, brass filigree and one qurio crimson for what is live.
Japanese is only decoration (seals, panel accents, the scroll bar); everything you act on is in English.
Runs on Hyprland (the full look), [niri](#niri), [sway / SwayFX](#sway--swayfx) and [other compositors](#other-compositors).

Grown from the engine of [**glyph-rice**](https://github.com/Nebelung-cloud/glyph-rice) by [**Nebelung-cloud**](https://github.com/Nebelung-cloud); stands on its own now, Hyprland config included (see [Credits](#credits)).

<br>

![RISE · Sunbreak desktop](docs/screenshots/desktop.jpg)

</div>

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">What's inside</h2>

| | | |
|---|---|:---:|
| **Bar** | a hanging scroll on the left: crest (launcher), kanji workspaces, a vertical clock with the day's seal (click: Hunt Calendar), status icons, battery as a stamina gauge | |
| **Home** | the hunt clock and a greeting; widgets as cards you pick in Options → Home: Expedition (weather), calendar, health / stamina / forge / pouch meters, Song with lyrics, Guild Card, Palico, Horn | |
| **Quest Board** | launcher: apps, style, windows, calculator | tap `Super` |
| **Hunter's Kit** | quick settings: Wi-Fi, Bluetooth, toggles, sliders, power modes, game mode, song, notifications; also opens from the right edge | `Super` `A` |
| **Hunter Status** | dashboard from the bottom edge: time of day, weather, vitals, courier (network), song, quests | `Super` `Space` |
| **Camp** | power menu; destructive actions ask twice | `Super` `Esc` |
| **Quest Paused** | lock screen | `Super` `L` |
| **Quest Update** | notification toasts in the style of Sunbreak's unlock notices | |
| **Options** | settings: home widgets, Hunter Status cards, bar, look, style, windows, display, power, input, idle | `Super` `I` |
| **Snapshot** | drag an area, pick a window, full screen or record | `Print` or `Super` `Shift` `S` |
| **Item Box** | clipboard history | `Super` `V` |
| **Charm Pouch** | kaomoji, emoji, symbols | `Super` `.` |
| **Scenery** | wallpapers, drawn as ink, mono or colour; new ones bleed in like ink | `Super` `Shift` `W` |
| **Hunt Calendar** | month and a focus hunt timer | click the clock |
| **Wyverian Gateway** | Clash Verge VPN panel | `Super` `P` |
| **Hunting Map** | every workspace as a zone with live thumbnails: click to go, drag a window to another zone, middle-click to close | `Super` `Tab` |
| **Alt-Tab** | window cards with live thumbnails, most recent first; let go of Alt to focus | `Alt` `Tab` |
| **Quest Log** | to-dos as quests with a QUEST CLEAR stamp and a Hunter Rank (+50 per quest, +25 per focus session) | `Super` `J` |
| **Rampage alerts** | a great banner when the cpu is under siege, it runs hot, or memory or a disk is nearly full | |
| **Window groups** | brass border (crimson when locked) and a groupbar of soft pills, the chosen tab in crimson | |

Also themed: Hyprland borders, shadows and motion (windows bloom in, workspaces glide vertically), kitty, starship,
fastfetch (a Guild Card with the crest), btop, cava, GTK 3/4, Qt and Papirus folders.

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">Screenshots</h2>

| | |
|:---:|:---:|
| ![Hunter's Kit](docs/screenshots/hunters-kit.jpg) **Hunter's Kit** | ![Hunter Status](docs/screenshots/hunter-status.jpg) **Hunter Status** |
| ![Quest Board](docs/screenshots/quest-board.jpg) **Quest Board** | ![Camp](docs/screenshots/camp.jpg) **Camp** |
| ![Options](docs/screenshots/options.jpg) **Options** | ![Scenery](docs/screenshots/scenery.jpg) **Scenery** |
| ![Quest Log](docs/screenshots/quest-log.jpg) **Quest Log** | ![Quest Update](docs/screenshots/quest-update.jpg) **Quest Update** |
| ![Rampage alert](docs/screenshots/rampage.jpg) **Rampage alert** | ![Quest Paused](docs/screenshots/lock.jpg) **Quest Paused** |
| ![Login](docs/screenshots/login.jpg) **Login** (SDDM) | ![GRUB](docs/screenshots/grub.jpg) **Boot menu** (GRUB) |
| ![Plymouth](docs/screenshots/plymouth.jpg) **Boot splash** (Plymouth) | |

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">Install</h2>

> [!NOTE]
> RISE brings its own Hyprland config. Before it links `~/.config/hypr`, `kitty` and `qtengine`, the installer checks the config with `Hyprland --verify-config` and stops if it fails, so a broken config never reaches your login. A folder already there is moved to `<name>.bak-<date>`, never deleted.

```sh
git clone https://github.com/SukunDev/hunter-rice ~/Documents/hunter-rice
~/Documents/hunter-rice/install.sh
```

| | |
|---|---|
| `./install.sh` | links the Hyprland config, the shell, fonts, kitty/qt themes and the `rice` script, copies the bundled wallpapers to `~/Pictures/Wallpapers`, turns on the release check, starts RISE |
| `./install.sh --remove` | stops RISE, turns off the release check and removes the shell links; the repo is untouched |
| `./install.sh --niri` | also links the niri config, for a RISE session on [niri](#niri) |
| `./install.sh --sway` | also links the sway config and adds a "RISE (Sway)" login session (sudo), see [Sway](#sway--swayfx) |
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
| `quickshell/rise/term/` | `kitty/` `qtengine/` `starship.toml` `fastfetch/` `btop/` `cava/` `gtk-*/gtk.css` `qtengine.colors` in `~/.config` |
| `fonts/` | `~/.local/share/fonts/rise` |
| `systemd/rise-update.*` | `~/.config/systemd/user` (the release check) |

`rice start`, `rice restart`, `rice kill` and `rice lock` control the shell. `rice do <action>` runs any panel or
action (`rice do` lists them: `overview`, `quick`, `settings`, `switchNext`…), so the binds of any compositor can reach the
shell; on Hyprland the binds use its globals (`shell:<action>`) instead. Your own Hyprland binds and tweaks go in
`~/.config/rise/user.lua`, loaded last and never touched by updates. The shell keeps its settings in `~/.config/rise/`
(`rules.json`) and `~/.local/state/rice/rise.json`, caches in `~/.cache/rise/`.

<h3 align="center">Niri</h3>

RISE also runs as a [niri](https://github.com/YaLTeR/niri) session (26.04 or newer): `sudo pacman -S niri xwayland-satellite`,
then `./install.sh --niri`, then pick niri on the login screen. The shell paints niri's borders, tabs, gaps, rounding and
shadow (`~/.config/rise/niri-look.kdl`, reloaded live); your own outputs, layouts and binds go in `~/.config/rise/niri-user.kdl`.

What differs from Hyprland: the Quest Board is `Mod` `D` (niri can't bind a bare tap of Super); window groups are niri's
tabbed columns (`Mod` `,` takes the next window in, `Mod` `U` lets it out, `Mod` `Shift` `,` shows them as tabs); the
Hunting Map shows app icons instead of live thumbnails; no blur, and night light needs `wlsunset`. The rest of the shell, Alt-Tab included, behaves as on Hyprland. Other compositors get the panels too: bind `rice do <action>` in their config.

<h3 align="center">Sway / SwayFX</h3>

RISE runs on sway 1.12 and, better, on [SwayFX](https://github.com/WillPower3309/swayfx) (`sudo pacman -S swayfx`, a drop-in
replacement), which adds rounded corners, shadows and blur behind the shell's panels. `./install.sh --sway` links the
config and adds a **RISE (Sway)** session to the login screen; your own outputs, layouts and binds go in
`~/.config/rise/sway-user.conf`.

What differs from Hyprland: a tap of `Super` still opens the Quest Board (or `Mod` `D`); borders are one colour (sway draws
no gradients) and windows don't animate; window groups are tabbed containers (`Mod` `,` makes one, `Mod` `Shift` `,` splits
it again); the Hunting Map shows app icons instead of live thumbnails; night light needs `wlsunset`. On plain sway the corners are square
and there is no blur.

<h3 align="center">Other compositors</h3>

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

<h3 align="center">Updates</h3>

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

> [!TIP]
> Add yourself to the `input` group (`sudo usermod -aG input $USER`, then log in again) so letting go of Alt focuses the window in Alt-Tab: Hyprland reports no modifier release once Tab was pressed, so the switcher reads the Alt key from `/dev/input` while it is open (`bin/modup.py`, nothing else is read). Without it, pick with Enter or a click.

<h3 align="center">Beyond the shell</h3>

| | how |
|---|---|
| **VS Code**: "RISE · Sunbreak" colour theme | `apps/vscode/build.sh && code --install-extension apps/vscode/rise-sunbreak.vsix`, then `Ctrl` `K` `Ctrl` `T` |
| **Chrome**: frame, toolbar, tabs, new-tab page | `chrome://extensions` → Developer mode → Load unpacked → `apps/chrome` |

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">Dependencies</h2>

| | |
|---|---|
| **Compositor** | `hyprland` 0.56+ (Lua config), or `niri` 26.04+ (+ `xwayland-satellite`), or `swayfx` / `sway` 1.12, or another wlroots compositor |
| **Shell** | `quickshell` 0.3+ (Qt 6.9+) · `python3` · `jq` · `curl` (weather, lyrics from lrclib) |
| **Session** | `polkit-gnome` · `gnome-keyring` · `wl-clipboard` + `cliphist` · `hypridle` · `hyprsunset` (night light) · `brightnessctl` · `playerctl` · `wireplumber` · `trash-cli` · `bluez-utils` (`mpris-proxy`) |
| **Tools** | `grim` + `slurp` (Snapshot) · `gpu-screen-recorder` · `hyprpicker` · `ydotool` · `thunar` · `pavucontrol` |
| **Look** | `imagemagick` (screen-sized wallpaper copies) · `kitty` (image logo in fastfetch) · `papirus-icon-theme` |
| **Other compositors** | `wlr-randr` (display modes) · `wlopm` (screens off when idle) · `wlsunset` (night light on niri, sway and the rest) |
| **Optional** | `sddm` (login theme) · `grub` + `plymouth` (boot themes) · `qt6-shadertools` (only to rebuild the shaders: `qsb --qt6`) |

Fonts are bundled under the OFL in `fonts/`: **Cinzel**, **Zen Maru Gothic** and **Yuji Syuku** (subset to the glyphs RISE uses).

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">Colours</h2>

<div align="center"><img src="docs/assets/palette.png" width="720" alt="Elgado Night palette: bg #090B12, panel #10131D, tile #181C2A, line #272C3F, mute #4A506B, grey #8C91A7, parchment #E8E4D8; qurio crimson #C72A5C, qurio glow #FF5C93, elgado brass #C9A35B, mh yellow #EAD37C, moon silver #C3C9D6, lunagaron ice #7CC3E8, health #7CC94F"></div>

<br>

**Elgado Night**, dark by default, with a parchment-and-ink light theme. Crimson marks the one live thing on screen; brass is
decoration only, never a state. Options → Style can also take colour from the wallpaper or another palette.
Four wallpapers are bundled in `quickshell/rise/assets/walls/` (**magnamalo-dusk** is the default).

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">FAQ</h2>

**Some kanji went blank after I updated the fonts.**
The running shell still holds the old font file. Run `fc-cache -f && rice restart`.

**The login screen is still Noctalia (or another greeter).**
CachyOS's Hyprland edition logs in through greetd. The SDDM theme only shows once SDDM is the display manager:
`sudo systemctl disable greetd && sudo systemctl enable sddm`, then reboot (back: swap the two names).

**Alt-Tab stays open when I let go of Alt.**
Your user isn't in the `input` group; see the tip under [Install](#install).

**Where do my own binds go?**
In `~/.config/rise/`, which updates never touch: `user.lua` on Hyprland, `niri-user.kdl` on niri, `sway-user.conf` on
sway. On Hyprland a `Super`+key of your own also needs the launcher interrupt (examples in that file), or a tap of `Super`
opens the Quest Board after it.

**I used glyph-rice before.**
The installer copies your old `~/.config/hypr/user.lua` to `~/.config/rise/user.lua` and repoints the links; glyph's
files stay where they are. `./install.sh --restore-glyph` brings its configs back.

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">Credits</h2>

- [**glyph-rice**](https://github.com/Nebelung-cloud/glyph-rice) by [**Nebelung-cloud**](https://github.com/Nebelung-cloud): where RISE started (services, state, panel logic, and the Hyprland config RISE's own grew from).
- [**kitty-kitten-search**](https://github.com/trygveaa/kitty-kitten-search) by **trygveaa**: search in kitty (`Ctrl` `F`).
- [**end4-pC**](https://github.com/pctrade/end4-pC) by [**pctrade**](https://github.com/pctrade): ideas for the lyrics, the overview and the README.
- [**lrclib**](https://lrclib.net): synced lyrics.
- **Monster Hunter Rise: Sunbreak** by Capcom: the look, the names and the mood.

<div align="center"><img src="docs/assets/divider.svg" width="720" alt=""></div>

<h2 align="center">License</h2>

[GPL-3.0](LICENSE-glyph), like glyph-rice. Fonts are under the [OFL](fonts/OFL.txt).
Monster Hunter is a trademark of Capcom; this is a fan project, not affiliated with Capcom. The bundled wallpapers are fan
and promotional art and belong to their creators.

<div align="center">

<br>

```
月下の狩人 · the hunt goes on
```

</div>
