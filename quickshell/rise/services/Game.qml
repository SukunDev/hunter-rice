pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// rise: is a game being played right now? The focused window is truly fullscreen and isn't something people watch or work
// in fullscreen. A list of what is not a game, since games call themselves anything. Works on every compositor
// (foreign-toplevel). What it switches: Rules.gaming
Singleton {
    id: root

    readonly property var not: new RegExp("(^|[.\\-_ ])(" + [
        "chrom", "firefox", "librewolf", "zen", "brave", "vivaldi", "edge", "opera", "browser", "epiphany",             // browsers
        "mpv", "vlc", "celluloid", "totem", "haruna", "clapper", "smplayer", "plex", "jellyfin", "kodi", "stremio", "freetube", "spotify", "youtube", // video, music
        "kitty", "foot", "alacritty", "ghostty", "wezterm", "konsole", "terminal", "btop",                             // terminals
        "code", "vscode", "vscodium", "codium", "jetbrains", "zed", "sublime", "obsidian", "emacs", "vim", "studio", "godot", "unity", "blender", // work
        "libreoffice", "soffice", "onlyoffice", "wps", "evince", "okular", "zathura", "papers", "pdf", "imv", "feh", "loupe", "gimp", "krita", "inkscape", "darktable", "kdenlive", "resolve", "obs",
        "discord", "vesktop", "equibop", "telegram", "slack", "zoom", "teams", "whatsapp", "signal",                    // calls
        "remmina", "virt-manager", "virt-viewer", "thunar", "nautilus", "dolphin$", "gnome", "kde", "quickshell"
    ].join("|") + ")", "i")
    readonly property var known: /^steam_app_|gamescope|\.exe$/i // surely a game, whatever else its name contains
    function isGame(id) { return known.test(id) || !not.test(id); }

    readonly property var top: ToplevelManager.activeToplevel
    readonly property bool seen: !!top && top.fullscreen && isGame(top.appId ?? "")
    // settled: a loading screen or a glance at another window doesn't flip the whole look back and forth
    property bool on: false
    onSeenChanged: settle.restart()
    Timer { id: settle; interval: root.seen ? 1500 : 4000; onTriggered: root.on = root.seen }
}
