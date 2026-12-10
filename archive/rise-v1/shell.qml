import QtQuick
import Quickshell
import Quickshell.Hyprland
import "bar"
import "home"
import "launcher"
import "notif"
import "osd"
import "power"
import "settings"

// RISE — a Monster Hunter Rise shell for Hyprland + Quickshell, living beside glyph: `rice switch rise` / `rice switch glyph`.
// The Hyprland config (glyph's) is shared: its binds fire shell:<name> globals, and whichever shell is alive answers.
// Here: wallpaper + brush clock, bar, Quest Board (launcher), Camp (power), Quest Update toasts, wirebug OSD, lock (lock.qml).
ShellRoot {
    id: shell

    Launcher { id: launcher }
    Power { id: power }
    Toasts {}
    Osd {}

    Variants {
        model: Quickshell.screens
        Scope {
            id: s
            required property var modelData
            Back { screen: s.modelData }
            Bar {
                screen: s.modelData
                onSealClicked: launcher.toggle()
                onPowerClicked: power.visible ? power.close() : power.open()
            }
        }
    }

    // monitor, input, night light and hypridle come from the shared house rules (~/.config/demonshot/rules.json, settings/Rules);
    // window colours, rounding and kitty from Theme. Re-applied whenever Hyprland reloads its config (it resets to variables.lua)
    Component.onCompleted: {
        hypr();
        Rules.night();
        Rules.idle();
    }
    function hypr() {
        Rules.monitor();
        Rules.input();
        Rules.motion();
        Theme.apply();
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "configreloaded") shell.hypr(); }
    }
    Connections {
        target: Rules.store
        function onUltraChanged() { Theme.apply(); }
        function onGameChanged() { Rules.motion(); Theme.apply(); }
    }

    // region screenshot → ~/Pictures/Screenshots and the clipboard, announced as a toast
    function shot() {
        Quickshell.execDetached(["sh", "-c", 'd="$HOME/Pictures/Screenshots"; mkdir -p "$d"; f="$d/hunt-$(date +%F_%H-%M-%S).png"; '
            + 'g=$(slurp -b "#0E0D0C88" -c "#C8A15AFF" -w 2) || exit 0; sleep 0.1; grim -g "$g" "$f" && wl-copy < "$f" && '
            + 'notify-send -a "Hunter\'s Notes" -i "$f" "Snapshot taken" "Saved to ${f#$HOME/} and copied"']);
    }

    // tap Super — the Quest Board on release; any Super+<key> on the way sends interrupt and it stays shut
    property bool interrupted: false
    Shortcut {
        name: "launcher"
        description: "quest board (tap Super)"
        onReleased: {
            if (!shell.interrupted) launcher.toggle();
            shell.interrupted = false;
        }
    }
    Shortcut { name: "launcherArm"; description: "Super pressed — reset interrupt"; onPressed: shell.interrupted = false }
    Shortcut { name: "launcherInterrupt"; description: "Super+<key> — keep the board shut"; onPressed: shell.interrupted = true }
    Shortcut { name: "altar"; description: "quest board"; onPressed: launcher.toggle() }
    Shortcut { name: "power"; description: "camp (power menu)"; onPressed: power.visible ? power.close() : power.open() }
    Shortcut { name: "shot"; description: "screenshot a region"; onPressed: shell.shot() }
    Shortcut { name: "game"; description: "game mode"; onPressed: Rules.store.game = !Rules.store.game }

    component Shortcut: GlobalShortcut { appid: "shell" }
}
