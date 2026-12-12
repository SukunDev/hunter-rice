// RISE site: every word of the landing page in English and Indonesian. Panel names stay as the shell has them.
window.RISE_I18N = {
  en: {
    "nav.shots": "Screenshots", "nav.features": "Features", "nav.wm": "Compositors", "nav.install": "Install", "nav.docs": "Docs",
    "nav.menu": "Menu", "theme.toggle": "Light / dark",
    "hero.kicker": "A Monster Hunter Rise: Sunbreak rice",
    "hero.tag": "Kamura's ink meets Elgado's gothic brass: midnight navy, moon silver and one qurio crimson for what is live. A full desktop shell for Hyprland, built on Quickshell.",
    "hero.install": "Install", "hero.github": "View on GitHub",
    "shots.title": "Screenshots", "shots.lede": "Click any shot to see it large. Esc closes, the arrows step through.",
    "feat.title": "What's inside", "feat.lede": "Every panel is drawn for this rice. Japanese is only decoration; everything you act on is in English.",
    "keys.title": "Keys",
    "wm.title": "Runs on", "wm.lede": "Hyprland gets the full look. The shell talks to the window manager through one layer, so it also runs elsewhere.",
    "wm.more": "What differs on each →",
    "inst.title": "Install", "inst.lede": "Clone the repo and run the installer. It links everything and starts the shell.",
    "inst.note": "<strong>Nothing is overwritten.</strong> The Hyprland config is checked before anything is linked, and folders already there are moved aside, never deleted. Updates later: <code>rice update</code>.",
    "inst.more": "Flags, dependencies and updates →",
    "pal.title": "Colours", "pal.lede": "Elgado Night, dark by default, with a parchment-and-ink light theme. Crimson marks the one live thing on screen; brass is decoration, never a state.",
    "faq.title": "FAQ",
    "foot.credits": "Credits", "foot.license": "GPL-3.0, like glyph-rice. Fonts under the OFL. A fan project, not affiliated with Capcom; the bundled wallpapers belong to their creators.",
    "foot.links": "Links", "copy": "Copy", "copied": "Copied",
    "docs.side": "Documentation", "docs.toc": "On this page", "docs.loading": "Loading…", "docs.fail": "This page could not be loaded.",
    "docs.install": "Install", "docs.features": "Features", "docs.compositors": "Compositors"
  },
  id: {
    "nav.shots": "Tangkapan layar", "nav.features": "Fitur", "nav.wm": "Compositor", "nav.install": "Pasang", "nav.docs": "Dokumentasi",
    "nav.menu": "Menu", "theme.toggle": "Terang / gelap",
    "hero.kicker": "Rice bertema Monster Hunter Rise: Sunbreak",
    "hero.tag": "Tinta Kamura bertemu kuningan gotik Elgado: biru malam, perak bulan, dan satu merah qurio untuk yang sedang aktif. Shell desktop lengkap untuk Hyprland, dibangun di atas Quickshell.",
    "hero.install": "Pasang", "hero.github": "Lihat di GitHub",
    "shots.title": "Tangkapan layar", "shots.lede": "Klik gambar untuk melihatnya besar. Esc menutup, panah untuk berpindah.",
    "feat.title": "Isinya", "feat.lede": "Setiap panel digambar khusus untuk rice ini. Huruf Jepang hanya hiasan; semua yang kamu pakai berbahasa Inggris.",
    "keys.title": "Tombol",
    "wm.title": "Berjalan di", "wm.lede": "Hyprland mendapat tampilan penuh. Shell bicara ke window manager lewat satu lapisan, jadi juga bisa jalan di tempat lain.",
    "wm.more": "Bedanya di tiap compositor →",
    "inst.title": "Pasang", "inst.lede": "Clone repo lalu jalankan installer. Semuanya di-link dan shell langsung jalan.",
    "inst.note": "<strong>Tidak ada yang ditimpa.</strong> Config Hyprland dicek dulu sebelum apa pun di-link, dan folder yang sudah ada dipindah ke samping, tidak pernah dihapus. Update berikutnya: <code>rice update</code>.",
    "inst.more": "Flag, dependensi dan update →",
    "pal.title": "Warna", "pal.lede": "Elgado Night, gelap secara bawaan, dengan tema terang bergaya perkamen dan tinta. Merah hanya untuk satu hal yang aktif di layar; kuningan hanya hiasan, bukan penanda status.",
    "faq.title": "Tanya jawab",
    "foot.credits": "Kredit", "foot.license": "GPL-3.0, sama seperti glyph-rice. Font berlisensi OFL. Proyek penggemar, tidak berafiliasi dengan Capcom; wallpaper bawaan milik pembuatnya masing-masing.",
    "foot.links": "Tautan", "copy": "Salin", "copied": "Tersalin",
    "docs.side": "Dokumentasi", "docs.toc": "Di halaman ini", "docs.loading": "Memuat…", "docs.fail": "Halaman ini gagal dimuat.",
    "docs.install": "Pasang", "docs.features": "Fitur", "docs.compositors": "Compositor"
  }
};

// content lists: [en, id] where the text differs
window.RISE_DATA = {
  shots: [
    ["desktop", "Home", "Beranda"], ["hunters-kit", "Hunter's Kit"], ["hunter-status", "Hunter Status"], ["quest-board", "Quest Board"],
    ["camp", "Camp"], ["options", "Options"], ["scenery", "Scenery"], ["quest-log", "Quest Log"], ["quest-update", "Quest Update"],
    ["rampage", "Rampage alert"], ["lock", "Quest Paused"], ["login", "Login · SDDM"], ["grub", "Boot menu · GRUB"], ["plymouth", "Boot splash · Plymouth"]
  ],
  features: [
    ["巻", "Bar", ["A hanging scroll on the left: crest, kanji workspaces, a vertical clock with the day's seal, battery as a stamina gauge.", "Gulungan yang tergantung di kiri: lambang, workspace kanji, jam vertikal dengan segel hari, baterai sebagai pengukur stamina."], []],
    ["拠", "Home", ["The hunt clock and a greeting, with widgets you pick: weather, calendar, vitals, Song with synced lyrics, Guild Card, Palico.", "Jam berburu dan sapaan, dengan widget pilihanmu: cuaca, kalender, vital, lagu dengan lirik tersinkron, Guild Card, Palico."], []],
    ["依", "Quest Board", ["The launcher: apps, styles, windows and a calculator.", "Launcher: aplikasi, gaya, jendela, dan kalkulator."], ["tap Super"]],
    ["袋", "Hunter's Kit", ["Quick settings: Wi-Fi, Bluetooth, toggles, sliders, power modes, notifications.", "Pengaturan cepat: Wi-Fi, Bluetooth, sakelar, slider, mode daya, notifikasi."], ["Super", "A"]],
    ["況", "Hunter Status", ["A dashboard from the bottom edge: time of day, weather, vitals, network, song, quests.", "Dasbor dari tepi bawah: waktu, cuaca, vital, jaringan, lagu, quest."], ["Super", "Space"]],
    ["狩", "Hunting Map", ["Every workspace as a zone with live thumbnails: click to go, drag a window across, middle-click to close.", "Setiap workspace sebagai zona dengan thumbnail langsung: klik untuk pindah, seret jendela, klik tengah untuk menutup."], ["Super", "Tab"]],
    ["替", "Alt-Tab", ["Window cards, most recent first; let go of Alt to focus.", "Kartu jendela, yang terakhir dipakai di depan; lepas Alt untuk fokus."], ["Alt", "Tab"]],
    ["録", "Quest Log", ["To-dos as quests with a QUEST CLEAR stamp and a Hunter Rank.", "Daftar tugas sebagai quest, dengan cap QUEST CLEAR dan Hunter Rank."], ["Super", "J"]],
    ["嵐", "Rampage alerts", ["A great banner when the CPU is under siege, runs hot, or memory or a disk is nearly full.", "Banner besar saat CPU kewalahan, terlalu panas, atau memori atau disk hampir penuh."], []],
    ["景", "Scenery", ["Wallpapers drawn as ink, mono or colour; new ones bleed in like ink.", "Wallpaper bergaya tinta, mono atau berwarna; yang baru merembes masuk seperti tinta."], ["Super", "Shift", "W"]],
    ["休", "Quest Paused", ["The lock screen, plus a matching SDDM login, GRUB menu and Plymouth splash.", "Layar kunci, beserta login SDDM, menu GRUB, dan splash Plymouth yang senada."], ["Super", "L"]],
    ["筆", "Beyond the shell", ["Themed kitty, fastfetch, btop, cava, GTK, Qt, VS Code and Chrome.", "Tema untuk kitty, fastfetch, btop, cava, GTK, Qt, VS Code, dan Chrome."], []]
  ],
  keys: [
    [["tap Super"], "Quest Board"], [["Super", "A"], "Hunter's Kit"], [["Super", "Space"], "Hunter Status"], [["Super", "Tab"], "Hunting Map"],
    [["Super", "I"], "Options"], [["Super", "V"], "Item Box"], [["Super", "Esc"], "Camp"], [["Super", "L"], "Quest Paused"]
  ],
  wms: [
    ["Hyprland", ["The full look", "Tampilan penuh"], [
      ["Gradient borders, blur, window groups and motion", "Border gradien, blur, grup jendela, dan animasi"],
      ["Live thumbnails in the Hunting Map and Alt-Tab", "Thumbnail langsung di Hunting Map dan Alt-Tab"],
      ["Everything in Options applies", "Semua pengaturan di Options berlaku"]], true],
    ["niri", ["26.04 or newer", "26.04 atau lebih baru"], [
      ["Borders, tabs, gaps and shadow painted by the shell", "Border, tab, gap, dan bayangan digambar shell"],
      ["Window groups are tabbed columns", "Grup jendela adalah kolom tab"],
      ["Launcher on Mod+D, no blur", "Launcher di Mod+D, tanpa blur"]], false],
    ["Sway / SwayFX", ["1.12 / SwayFX 0.6", "1.12 / SwayFX 0.6"], [
      ["Real window geometry in the Hunting Map", "Geometri jendela asli di Hunting Map"],
      ["SwayFX adds rounding, shadows and blur", "SwayFX menambah sudut membulat, bayangan, dan blur"],
      ["Flat one-colour borders, no animation", "Border satu warna, tanpa animasi"]], false],
    [["Others", "Lainnya"], ["labwc, river, MangoWC…", "labwc, river, MangoWC…"], [
      ["Every panel, Alt-Tab and the lock screen", "Semua panel, Alt-Tab, dan layar kunci"],
      ["Workspaces in the bar via ext-workspace", "Workspace di bar lewat ext-workspace"],
      ["Bind rice do <action> in your config", "Pasang rice do <aksi> di config-mu"]], false]
  ],
  palette: [
    ["Ink night", "#090B12"], ["Panel", "#10131D"], ["Tile", "#181C2A"], ["Line", "#272C3F"], ["Parchment", "#E8E4D8"],
    ["Qurio crimson", "#C72A5C"], ["Qurio glow", "#FF5C93"], ["Elgado brass", "#C9A35B"], ["MH yellow", "#EAD37C"],
    ["Moon silver", "#C3C9D6"], ["Lunagaron ice", "#7CC3E8"], ["Health", "#7CC94F"]
  ],
  faq: [
    [["Some kanji went blank after I updated the fonts.", "Beberapa kanji kosong setelah font diperbarui."],
     ["The running shell still holds the old font file. Run <code>fc-cache -f && rice restart</code>.", "Shell yang berjalan masih memegang file font lama. Jalankan <code>fc-cache -f && rice restart</code>."]],
    [["Alt-Tab stays open when I let go of Alt.", "Alt-Tab tetap terbuka saat Alt dilepas."],
     ["Add yourself to the <code>input</code> group: <code>sudo usermod -aG input $USER</code>, then log in again.", "Masukkan user-mu ke grup <code>input</code>: <code>sudo usermod -aG input $USER</code>, lalu login ulang."]],
    [["Where do my own binds go?", "Bind buatanku ditaruh di mana?"],
     ["In <code>~/.config/rise/</code> (<code>user.lua</code>, <code>niri-user.kdl</code> or <code>sway-user.conf</code>), which updates never touch.", "Di <code>~/.config/rise/</code> (<code>user.lua</code>, <code>niri-user.kdl</code>, atau <code>sway-user.conf</code>), yang tidak pernah disentuh update."]],
    [["How do I update?", "Bagaimana cara update?"],
     ["<code>rice update</code>. A timer also checks for new releases every 6 hours and asks with a notification.", "<code>rice update</code>. Timer juga mengecek rilis baru tiap 6 jam dan menawarkan lewat notifikasi."]]
  ]
};
