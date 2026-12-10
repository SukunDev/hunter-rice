pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// network at a glance, from nmcli: wired / wifi (ssid, signal) / offline. Polled — cheap, and works without extra modules
Singleton {
    id: root
    property string kind: "none"  // ethernet | wifi | none
    property string ssid: ""
    property int signal: 0

    readonly property string icon: kind === "ethernet" ? "󰈀"
        : kind === "wifi" ? ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(signal / 20))]
        : "󰤮"

    Process {
        id: proc
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE dev | grep -m1 ':connected$' | cut -d: -f1; nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi 2>/dev/null | grep -m1 '^yes'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [type, wifi] = text.trim().split("\n");
                root.kind = type === "ethernet" ? "ethernet" : type === "wifi" ? "wifi" : "none";
                const p = (wifi ?? "").split(":");
                root.signal = parseInt(p[1]) || 0;
                root.ssid = p.slice(2).join(":");
            }
        }
    }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 8000; onTriggered: proc.running = true }
}
