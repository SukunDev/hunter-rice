# RISE di luar Hyprland

[← kembali ke README](../README.md)

Hyprland dapat tampilan lengkapnya. Shell bicara ke window manager lewat satu lapisan (`quickshell/rise/services/Wm.qml`),
jadi juga jalan di niri, sway / SwayFX dan compositor wlroots lain; halaman ini menjelaskan apa yang berubah di masing-masing.

## Niri

RISE juga jalan sebagai sesi [niri](https://github.com/YaLTeR/niri) (26.04 atau lebih baru): `sudo pacman -S niri xwayland-satellite`,
lalu `./install.sh --niri`, lalu pilih niri di layar login. Shell yang mewarnai border, tab, gap, rounding dan shadow niri
(`~/.config/rise/niri-look.kdl`, di-reload live); output, layout dan bind milikmu sendiri taruh di `~/.config/rise/niri-user.kdl`.

Bedanya dengan Hyprland: Quest Board pakai `Mod` `D` (niri tidak bisa bind tap Super saja); window groups jadi kolom
bertab niri (`Mod` `,` memasukkan jendela berikutnya, `Mod` `U` mengeluarkannya, `Mod` `Shift` `,` menampilkannya sebagai
tab); Hunting Map menampilkan ikon aplikasi, bukan thumbnail live; tidak ada blur, dan night light butuh `wlsunset`. Sisa shell, termasuk Alt-Tab, berperilaku sama seperti di Hyprland. Compositor lain juga dapat panelnya: bind `rice do <action>` di config-nya.

## Sway / SwayFX

RISE jalan di sway 1.12 dan, lebih bagus lagi, di [SwayFX](https://github.com/WillPower3309/swayfx) (`sudo pacman -S swayfx`,
pengganti drop-in) yang menambah sudut membulat, shadow dan blur di belakang panel shell. `./install.sh --sway` me-link
config dan menambah sesi **RISE (Sway)** ke layar login; output, layout dan bind milikmu sendiri taruh di
`~/.config/rise/sway-user.conf`.

Bedanya dengan Hyprland: tap `Super` tetap membuka Quest Board (atau `Mod` `D`); border cuma satu warna (sway tidak
menggambar gradien) dan jendela tidak beranimasi; window groups jadi container bertab (`Mod` `,` membuatnya, `Mod` `Shift` `,`
memecahnya lagi); Hunting Map menampilkan ikon aplikasi, bukan thumbnail live; night light butuh `wlsunset`. Di sway biasa
sudutnya kotak dan tidak ada blur.

## Compositor lain

Compositor ala wlroots apa pun yang punya layer-shell dan foreign-toplevel (labwc, river, MangoWC, Wayfire…) dapat shell
lengkap lewat protokol standar: semua panel, Alt-Tab, Hunting Map (satu zona berisi semua jendela), lock screen dan
notifikasi. Bar menampilkan workspace compositor kalau compositor-nya menyediakan ext-workspace. Helper opsional mengisi
sisanya: `wlr-randr` (mode dan scale di Options → Display), `wlopm` (layar mati saat idle), `wlsunset` (night light).
Yang tetap diatur di config compositor sendiri: border dan warnanya, pengaturan input, window rule.

Jalankan shell dari autostart compositor dengan `~/.config/quickshell/rice/rice start`, lalu bind panel ke
`~/.config/quickshell/rice/rice do <action>` (`rice do` menampilkan daftarnya):

<details>
<summary><b>labwc</b> (<code>~/.config/labwc/autostart</code> dan <code>rc.xml</code>)</summary>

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

