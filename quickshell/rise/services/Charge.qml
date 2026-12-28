pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// rise: the battery's charge limit, through UPower (1.90.5+): no root, and UPower remembers it across reboots. The limits
// themselves (start–end, often 70–80 %) are the hardware's or hwdb's. Not supported — `ok` stays false and Options hides it
Singleton {
    id: root

    property bool ok: false
    property bool on: false
    property int start: 0
    property int end: 80
    property string path: ""

    function set(v) {
        if (!ok) return;
        on = v;
        put.command = ["busctl", "call", "org.freedesktop.UPower", path, "org.freedesktop.UPower.Device", "EnableChargeThreshold", "b", String(v)];
        put.running = true;
    }
    Process { id: put; onExited: get.running = true } // what UPower made of it, also when it refused
    Process {
        id: get
        running: true
        command: ["sh", "-c", 'p=$(busctl --json=short call org.freedesktop.UPower /org/freedesktop/UPower org.freedesktop.UPower EnumerateDevices | jq -r ".data[0][]" | grep -m1 /battery_BAT) || exit; echo "$p"; '
                            + 'busctl get-property org.freedesktop.UPower "$p" org.freedesktop.UPower.Device ChargeThresholdSupported ChargeThresholdEnabled ChargeStartThreshold ChargeEndThreshold']
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n"), v = l.slice(1).map(x => x.split(" ")[1]);
                if (v.length < 4) return;
                root.path = l[0];
                root.on = v[1] === "true";
                root.start = +v[2];
                root.end = +v[3] || 80;
                root.ok = v[0] === "true";
            }
        }
    }
}
