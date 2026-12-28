# Memasang RISE

[← kembali ke README](../README.md)

```sh
git clone https://github.com/SukunDev/hunter-rice ~/Documents/hunter-rice
~/Documents/hunter-rice/install.sh
```

> [!NOTE]
> RISE membawa config Hyprland-nya sendiri. Sebelum me-link `~/.config/hypr`, `kitty` dan `qtengine`, installer mengecek config dengan `Hyprland --verify-config` dan berhenti kalau gagal, jadi config yang rusak tidak pernah sampai ke login kamu. Folder yang sudah ada dipindah ke `<name>.bak-<date>`, tidak pernah dihapus.

## Flag installer

| | |
|---|---|
| `./install.sh` | me-link config Hyprland, shell, font, tema kitty/qt dan script `rice`, menyalin wallpaper bawaan ke `~/Pictures/Wallpapers`, menyalakan cek rilis, menjalankan RISE |
| `./install.sh --remove` | menghentikan RISE, mematikan cek rilis dan menghapus link shell; repo tidak disentuh |
| `./install.sh --niri` | sekalian me-link config niri, untuk sesi RISE di [niri](COMPOSITORS.md#niri) |
| `./install.sh --sway` | sekalian me-link config sway dan menambah sesi login "RISE (Sway)" (sudo), lihat [Sway](COMPOSITORS.md#sway--swayfx) |
| `./install.sh --restore-glyph` | mengarahkan `~/.config/{hypr,kitty,qtengine}` kembali ke glyph-rice, kalau dulu kamu pakai |
| `./install.sh --sddm` | tema login (sudo); preview dulu: `sddm-greeter-qt6 --test-mode --theme sddm/rise` |
| `./install.sh --sddm-off` | membuang tema login RISE, kembali ke tema sebelumnya (sudo) |
| `boot/install-boot.sh` | menu GRUB "Select your quest" + splash Plymouth (sudo); batalkan dengan `--off` |

| repo | ke |
|---|---|
| `hypr/` | `~/.config/hypr` (Hyprland: bind, rule, autostart, default) |
| `niri/` | `~/.config/niri` (hanya dengan `--niri`) |
| `sway/` | `~/.config/sway` (hanya dengan `--sway`) |
| `quickshell/rise/` | `~/.config/quickshell/rise` |
| `bin/rice` | `~/.config/quickshell/rice/rice`, `~/.local/bin/rice` |
| `quickshell/rise/term/` | `kitty/` `qtengine/` `starship.toml` `fastfetch/` `cava/` `gtk-*/gtk.css` `qtengine.colors` di `~/.config`; `fish/rise.fish` di `~/.config/fish/conf.d`, kalau kamu pakai fish |
| `quickshell/rise/term/btop/` | `~/.config/btop`: temanya link, `btop.conf` salinan milikmu sendiri |
| `fonts/` | `~/.local/share/fonts/rise` |
| `systemd/rise-update.*` | `~/.config/systemd/user` (cek rilis) |


## Perintah `rice`

`rice start`, `rice restart`, `rice kill` dan `rice lock` mengontrol shell. `rice do <action>` menjalankan panel atau
aksi apa pun (`rice do` menampilkan daftarnya: `overview`, `quick`, `settings`, `switchNext`…), jadi bind di compositor
mana pun bisa menjangkau shell; di Hyprland, bind-nya pakai global (`shell:<action>`). Bind dan tweak Hyprland milikmu
sendiri taruh di `~/.config/rise/user.lua`, dimuat paling akhir dan tidak pernah disentuh update;
setelan kitty milikmu di `~/.config/rise/kitty-user.conf`. Shell menyimpan
pengaturannya di `~/.config/rise/` (`rules.json`) dan `~/.local/state/rice/rise.json`, cache di `~/.cache/rise/`.

> [!TIP]
> Masukkan dirimu ke grup `input` (`sudo usermod -aG input $USER`, lalu login ulang) supaya melepas Alt langsung memfokuskan jendela di Alt-Tab: Hyprland tidak melaporkan modifier dilepas setelah Tab ditekan, jadi switcher membaca tombol Alt dari `/dev/input` selama terbuka (`bin/modup.py`, tidak ada yang lain yang dibaca). Tanpa itu, pilih pakai Enter atau klik.


## Update

Update cukup satu perintah: `rice update`. Repo di-fast-forward ke rilis terbaru (tag `v1.2.3`) dan `install.sh` hanya dijalankan ulang kalau file install-nya berubah; sisanya di-reload shell sendiri.

Tiap 6 jam `rise-update.timer` menanyakan rilis terbaru ke GitHub. Defaultnya cuma memberi tahu, sekali per rilis, lewat notifikasi: klik (di toast atau nanti di Hunter's Kit) untuk update. Tidak mau ditanya? `rice auto on` memasang rilis baru begitu keluar, dengan notifikasi setelahnya.

Apa pun pilihannya, update ditolak (beserta alasannya) kalau repo punya perubahan yang belum di-commit, tidak di `main`, atau punya commit yang tidak ada di rilis, jadi editan kamu sendiri tidak pernah tertimpa.

| | |
|---|---|
| `rice update [tag]` | pasang rilis terbaru (atau yang disebut) |
| `rice auto on` / `rice auto off` | pasang rilis baru otomatis / cuma diumumkan (default) |
| `rice auto` | mode mana yang aktif |
| `rice check` | cek rilis baru sekarang |
| `systemctl --user disable --now rise-update.timer` | berhenti mengecek sama sekali |

Untuk merilis: `git tag -a v1.2.3 -m "RISE v1.2.3" && git push origin v1.2.3`, atau buat release di GitHub (tag-nya ikut dibuat).

## Dependensi

| | |
|---|---|
| **Compositor** | `hyprland` 0.56+ (config Lua), atau `niri` 26.04+ (+ `xwayland-satellite`), atau `swayfx` / `sway` 1.12, atau compositor wlroots lain |
| **Shell** | `quickshell` 0.3+ (Qt 6.9+) · `python3` · `jq` · `curl` (cuaca, lirik dari lrclib) |
| **Sesi** | `polkit-gnome` · `gnome-keyring` · `wl-clipboard` + `cliphist` · `hypridle` · `hyprsunset` (night light) · `brightnessctl` · `playerctl` · `wireplumber` · `trash-cli` · `bluez-utils` (`mpris-proxy`) |
| **Tool** | `grim` + `slurp` (Snapshot) · `gpu-screen-recorder` · `hyprpicker` · `ydotool` · `thunar` · `pavucontrol` |
| **Tampilan** | `imagemagick` (salinan wallpaper seukuran layar) · `kitty` (logo gambar di fastfetch) · `papirus-icon-theme` |
| **Compositor lain** | `wlr-randr` (mode display) · `wlopm` (layar mati saat idle) · `wlsunset` (night light di niri, sway dan lainnya) |
| **Opsional** | `fd` (file di Quest Board) · `tesseract` + `tesseract-data-eng` atau bahasamu (teks di Snapshot) · `sddm` (tema login) · `grub` + `plymouth` (tema boot) · `qt6-shadertools` (hanya untuk build ulang shader: `qsb --qt6`) |

Font sudah dibundel dengan lisensi OFL di `fonts/`: **Cinzel**, **Zen Maru Gothic** dan **Yuji Syuku** (di-subset ke glyph yang dipakai RISE).


## Warna

<img src="../assets/palette.png" width="720" alt="Palet Elgado Night">

**Elgado Night**, gelap secara default, dengan tema terang ala perkamen-dan-tinta. Merah crimson menandai satu hal yang
sedang aktif di layar; kuningan cuma dekorasi, tidak pernah menandai state. Options → Style juga bisa mengambil warna
dari wallpaper atau palet lain. Empat wallpaper dibundel di `quickshell/rise/assets/walls/` (**magnamalo-dusk** jadi default).


## Di luar shell

| | caranya |
|---|---|
| **VS Code**: tema warna "RISE · Sunbreak" | `apps/vscode/build.sh && code --install-extension apps/vscode/rise-sunbreak.vsix`, lalu `Ctrl` `K` `Ctrl` `T` |
| **Chrome**: frame, toolbar, tab, halaman new-tab | `chrome://extensions` → Developer mode → Load unpacked → `apps/chrome` |

