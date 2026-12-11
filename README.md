# RISE · SUNBREAK

![RISE · Sunbreak desktop](docs/screenshots/desktop.jpg)

A **Monster Hunter Rise: Sunbreak** rice for Hyprland + Quickshell. Kamura's ink meets Elgado's gothic brass: midnight
navy, moon silver, brass filigree, one Malzeno crimson for what is live, Lunagaron ice for gauges. Soft, rounded,
flowing shapes; the sun-and-moon crest as the mark. Japanese appears only as decoration (seals, panel accents);
everything you act on is in English.

The engine underneath is [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (services, state, panel logic, the
shared Hyprland config and the `rice` switcher). Every surface on top has been redrawn with its own layout.

```sh
./install.sh            # links ~/.config/quickshell/rise, fonts and the rice script, adds the wallpaper to ~/Pictures/Wallpapers, starts rise
./install.sh --remove   # stop the rise shell and unlink
./install.sh --sddm     # login theme (sudo) — preview first: sddm-greeter-qt6 --test-mode --theme sddm/rise
./install.sh --sddm-off # back to glyph's login theme (sudo)
```

**Login (SDDM):** `sddm/rise` — the Quest Paused look before any session: crest, Cinzel clock, a hunter picker
(←/→), a brass-diamond password plate that turns qurio pink and shakes on failure, session chips (Tab), and
Sleep / Reboot / Power off plates. Self-contained (SDDM can't read your home), with its own fonts and background.

## Screenshots

| | |
|:---:|:---:|
| ![Hunter's Kit](docs/screenshots/hunters-kit.jpg) **Hunter's Kit** — quick settings | ![Hunter Status](docs/screenshots/hunter-status.jpg) **Hunter Status** — dashboard |
| ![Quest Board](docs/screenshots/quest-board.jpg) **Quest Board** — launcher | ![Camp](docs/screenshots/camp.jpg) **Camp** — power menu |
| ![Options](docs/screenshots/options.jpg) **Options** — settings | ![Scenery](docs/screenshots/scenery.jpg) **Scenery** — wallpapers |
| ![Quest Log](docs/screenshots/quest-log.jpg) **Quest Log** — quests & Hunter Rank | ![Quest Update](docs/screenshots/quest-update.jpg) **Quest Update** — notifications |
| ![Rampage alert](docs/screenshots/rampage.jpg) **Rampage alert** | ![Quest Paused](docs/screenshots/lock.jpg) **Quest Paused** — lock screen |
| ![Login](docs/screenshots/login.jpg) **Login** — SDDM | ![GRUB](docs/screenshots/grub.jpg) **Boot menu** — GRUB |
| ![Plymouth](docs/screenshots/plymouth.jpg) **Boot splash** — Plymouth | |

## Surfaces

| | | |
|---|---|---|
| **Bar** | a floating ribbon with a hanging clock plate (click: Hunt Calendar). Crest = launcher, workspaces as diamonds (the active one a glowing crimson capsule), window title, tray, status icons (click: Hunter's Kit), battery as a stamina gauge (hover: power card) | |
| **Home** | the hunt clock bottom-left with a greeting brushed in crimson. On the right: **Guild Card** (hunt time, cpu = health, memory = stamina, disk = pouch), **Expedition** (weather), **Now Playing** | |
| **Quest Board** | launcher: apps, style, windows, calc | tap `Super` |
| **Hunter's Kit** | quick settings drawer: Wi-Fi, Bluetooth, toggles, sliders, power modes, game mode, media, quest log | `Super A`, right edge |
| **Hunter Status** | dashboard drawer: clock, weather, performance, network, media | `Super Space`, bottom edge |
| **Camp** | power menu, seal kanji per action, destructive actions ask twice | `Super Esc` |
| **Quest Update** | notification toasts; urgent ones glow crimson | |
| **Gauges** | volume / brightness / task progress plates | media keys |
| **Quest Paused** | lock screen | `Super L` |
| **Options, Item Box, Charm Pouch, Snapshot, Scenery, Hunt Calendar, VPN** | prefs, clipboard, charms, screenshots, wallpapers, calendar, VPN | `Super I`, `Super V`, `Super .`, `Print`, `Super Shift W`, clock, `Super P` |

## More from the hunt

| | | |
|---|---|---|
| **Hunting Map** | every workspace as a zone with live window thumbnails; click a zone or window, drag a window to another zone, middle-click to close | `Super Tab` |
| **Alt-Tab** | cards with live thumbnails, most recent first; release Alt to focus | `Alt Tab` |

> Release-Alt-to-focus needs your user in the `input` group: Hyprland reports no modifier release once Tab was pressed, so the switcher reads the Alt key from `/dev/input` while it is open (`bin/modup.py`, nothing else is read). Without it, pick with Enter or a click.
| **Quest Log** | to-dos as quests, a QUEST CLEAR stamp, a Hunter Rank from cleared quests (+50 HRP) and focus sessions (+25) — shown on the Guild Card | `Super J`, Hunter's Kit |
| **Rampage alerts** | a great banner when cpu is under siege, it runs hot, memory or a disk is nearly full (click: btop) | |
| **Lyrics** | the line being sung (lrclib) on Now Playing and in Hunter Status | |

The binds for these live in `hypr/rise.lua`; `install.sh` adds one line to `~/.config/hypr/user.lua` that loads it.

## Beyond the shell

| | how |
|---|---|
| **VS Code** — "RISE · Sunbreak" colour theme | `apps/vscode/build.sh && code --install-extension apps/vscode/rise-sunbreak.vsix`, then Ctrl+K Ctrl+T |
| **Chrome** — frame, toolbar, tabs, new-tab page | `chrome://extensions` → Developer mode → Load unpacked → `apps/chrome` |
| **Login** (SDDM) | `./install.sh --sddm` (sudo) |
| **Boot** — GRUB "Select your quest" menu + Plymouth splash with a breathing crest | `boot/install-boot.sh` (sudo); undo: `boot/install-boot.sh --off` |

## Palette — Elgado Night

| role | hex | | role | hex |
|---|---|---|---|---|
| bg | `#090B12` | | brass | `#C9A35B` |
| panel | `#10131D` | | Malzeno crimson | `#C8233F` |
| tile | `#181C2A` | | crimson glow | `#FF4867` |
| line | `#272C3F` | | moon silver | `#C3C9D6` |
| mute | `#4A506B` | | Lunagaron ice | `#7CC3E8` |
| grey | `#8C91A7` | | parchment (fg) | `#E8E4D8` |

Light theme: parchment and ink. Prefs → Style can still take colour from the wallpaper or a palette ("elgado" is the default).
Fonts (OFL, `fonts/`): **Cinzel** (titles, numerals, labels), **Zen Maru Gothic** (UI text), **Yuji Syuku** (kanji accents).

The wallpaper is drawn as a moonlit ink wash (or mono / colour, in Scenery); new wallpapers bleed in like ink.
Window borders crimson→brass, soft ink shadows, windows bloom in with a gentle settle. Terminal, GTK, Qt, btop, cava,
fastfetch and Papirus folders (indigo) follow the palette.

State lives apart from glyph: `~/.local/state/rice/rise.json`, cache `~/.cache/rise/`.

## Layout

```
quickshell/rise/          the shell
  Theme.qml               palette, fonts, motion, Hyprland + kitty look
  components/             Panel, Crest, Filigree, Title, Gauge, Brush, Hanko, Diamond, Ring, Wave, Seigaiha, Dm (ink shader) …
  components/shaders/     dots.frag (ink wash), wall.frag (wallpaper + ink bleed) — qsb --qt6 -o X.qsb X
  bar/ home/ quick/ deck/ launcher/ power/ glyph/ (toasts + gauges) lock/ prefs/ clip/ charms/ shot/ wall/ cal/ buds/ vpn/
  services/ settings/     from glyph: system data, house rules (~/.config/demonshot/rules.json)
  term/                   starship, fastfetch, btop, cava, gtk, qt
  assets/walls/           bundled wallpapers (magnamalo-dusk is the default)
bin/rice                  start / restart / kill / lock the shell (qs runs without transparent huge pages), theme the terminal
fonts/                    Yuji Syuku is subset to the glyphs rise uses
archive/rise-v1/          the first standalone attempt
```

Credits: [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (GPL-3.0, see `LICENSE-glyph`); ideas from
[end4-pC](https://github.com/pctrade/end4-pC). Monster Hunter is a trademark of Capcom; this is a fan theme.
