<div align="center">

<img src="docs/assets/title.png" width="760" alt="RISE · SUNBREAK: a Monster Hunter Rise: Sunbreak rice for Quickshell">

**A Monster Hunter Rise: Sunbreak rice for Hyprland, built on Quickshell**<br>
Kamura's ink meets Elgado's gothic brass: midnight navy, moon silver and one qurio crimson for what is live.

[Website](https://sukundev.github.io/hunter-rice/) · [Install](docs/INSTALL.md) · [What's inside](docs/FEATURES.md) · [niri, sway & others](docs/COMPOSITORS.md)

<br>

![RISE · Sunbreak desktop](docs/screenshots/desktop.jpg)

</div>

---

## 📸 Screenshots

<div align="center">

| Hunter's Kit | Hunter Status |
|:---:|:---:|
| ![Hunter's Kit](docs/screenshots/hunters-kit.jpg) | ![Hunter Status](docs/screenshots/hunter-status.jpg) |
| **Quest Board** | **Camp** |
| ![Quest Board](docs/screenshots/quest-board.jpg) | ![Camp](docs/screenshots/camp.jpg) |
| **Options** | **Scenery** |
| ![Options](docs/screenshots/options.jpg) | ![Scenery](docs/screenshots/scenery.jpg) |
| **Quest Paused** | **Login** |
| ![Quest Paused](docs/screenshots/lock.jpg) | ![Login](docs/screenshots/login.jpg) |

More in [What's inside](docs/FEATURES.md).

</div>

---

## ✨ Highlights

- **A hanging-scroll bar** with kanji workspaces, a vertical clock and a stamina-gauge battery
- **Home** widgets on the wallpaper: weather, calendar, vitals, Song with synced lyrics, Guild Card
- **Hunting Map** of every workspace and **Alt-Tab** with live thumbnails
- **Quest Log** to-dos with a Hunter Rank, **Rampage** alerts when the machine is under siege
- Lock screen, SDDM login, GRUB menu and Plymouth splash in the same style
- Themed kitty, fastfetch, btop, cava, GTK, Qt, VS Code and Chrome
- Runs on Hyprland, and also on [niri, sway / SwayFX and other compositors](docs/COMPOSITORS.md)

| Key | Opens |
|---|---|
| tap `Super` | Quest Board (launcher) |
| `Super` `A` | Hunter's Kit (quick settings) |
| `Super` `Space` | Hunter Status (dashboard) |
| `Super` `Tab` | Hunting Map |
| `Super` `I` | Options |
| `Super` `L` | Lock |
| `Super` `/` | Hunter's Notes (every key) |

---

## ⚡ Installation

```sh
git clone https://github.com/SukunDev/hunter-rice ~/Documents/hunter-rice
~/Documents/hunter-rice/install.sh
```

> [!NOTE]
> RISE brings its own Hyprland config and checks it before linking anything; existing folders are moved aside, never
> deleted. Flags, dependencies and updates (`rice update`) are in [docs/INSTALL.md](docs/INSTALL.md).

---

## ❓ FAQ

**Some kanji went blank after I updated the fonts.**<br>
Run `fc-cache -f && rice restart`.

**Alt-Tab stays open when I let go of Alt.**<br>
Add yourself to the `input` group: `sudo usermod -aG input $USER`, then log in again.

**Where do my own binds go?**<br>
In `~/.config/rise/` (`user.lua`, `niri-user.kdl` or `sway-user.conf`), which updates never touch.

---

## 🙏 Credits

- [**glyph-rice**](https://github.com/Nebelung-cloud/glyph-rice) by [**Nebelung-cloud**](https://github.com/Nebelung-cloud): where RISE started
- [**end4-pC**](https://github.com/pctrade/end4-pC) by [**pctrade**](https://github.com/pctrade): ideas for the lyrics, the overview and this README
- [**kitty-kitten-search**](https://github.com/trygveaa/kitty-kitten-search) by **trygveaa** and [**lrclib**](https://lrclib.net) for synced lyrics
- **Monster Hunter Rise: Sunbreak** by Capcom: the look, the names and the mood

[GPL-3.0](LICENSE-glyph), fonts under the [OFL](fonts/OFL.txt). A fan project, not affiliated with Capcom; the bundled
wallpapers belong to their creators.

<div align="center">

<br>

`月下の狩人 · the hunt goes on`

</div>
