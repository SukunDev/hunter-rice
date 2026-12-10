# RISE · SUNBREAK

A **Monster Hunter Rise: Sunbreak** rice for Hyprland + Quickshell. Kamura's ink meets Elgado's gothic brass: midnight
navy, moon silver, brass filigree, one Malzeno crimson for what is live, Lunagaron ice for gauges. Soft, rounded,
flowing shapes; the sun-and-moon crest as the mark. Japanese appears only as decoration (seals, panel accents);
everything you act on is in English.

The engine underneath is [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (services, state, panel logic, the
shared Hyprland config and the `rice` switcher). Every surface on top has been redrawn with its own layout.

```sh
./install.sh            # links ~/.config/quickshell/rise + fonts, adds the wallpaper to ~/Pictures/Wallpapers
rice switch rise        # try it
rice switch glyph       # back to glyph at any time
./install.sh --remove   # unlink (switches back to glyph first)
./install.sh --sddm     # login theme (sudo) — preview first: sddm-greeter-qt6 --test-mode --theme sddm/rise
./install.sh --sddm-off # back to glyph's login theme (sudo)
```

**Login (SDDM):** `sddm/rise` — the Quest Paused look before any session: crest, Cinzel clock, a hunter picker
(←/→), a brass-diamond password plate that turns qurio pink and shakes on failure, session chips (Tab), and
Sleep / Reboot / Power off plates. Self-contained (SDDM can't read your home), with its own fonts and background.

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
  assets/wall.jpg         default wallpaper
fonts/
archive/rise-v1/          the first standalone attempt
```

Credits: [glyph-rice](https://github.com/Nebelung-cloud/glyph-rice) (GPL-3.0, see `LICENSE-glyph`); ideas from
[end4-pC](https://github.com/pctrade/end4-pC). Monster Hunter is a trademark of Capcom; this is a fan theme.
