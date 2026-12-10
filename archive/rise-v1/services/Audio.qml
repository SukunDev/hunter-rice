pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// default speaker: volume 0…1 and mute, live from PipeWire
Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: !!sink?.audio
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    signal moved()

    PwObjectTracker { objects: [root.sink] }
    // only after the first real value: otherwise the OSD would flash on every shell start
    property bool armed: false
    Timer { running: root.ready; interval: 1500; onTriggered: root.armed = true }
    onVolumeChanged: if (armed) moved()
    onMutedChanged: if (armed) moved()

    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function nudge(d) { if (ready) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, volume + d)); } }
}
