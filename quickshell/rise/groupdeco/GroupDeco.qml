import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components

// rise · sunbreak: ornaments over Hyprland's groupbar, which can only draw flat tabs. A click-through layer per screen
// lays the panel vocabulary on top of each group on the active workspace: brass corner hooks at the bar's four corners,
// brass diamonds in the gaps between tabs, and a "◆" at each end of every tab (cream on the chosen one, dim brass on the
// rest); with a special workspace open, only groups inside it get them. Theme.apply() gives the titles text_padding 22, so a long title stops short of those diamonds (8–15 px in).
// Geometry follows Hyprland's own layout: the bar sits barH + 5 px above the window, tabs split its width with gapsIn
// between them. Keep barH / gapsIn in step with group.groupbar in Theme.apply().
Scope {
    id: root
    readonly property int barH: 20
    readonly property int gapsIn: 4

    // lastIpcObject only moves on refreshToplevels(): refresh on Hyprland's events (twice, the second after animations
    // settle), and once a second while a group is visible — a drag-resize sends no event
    function poke() { soon.restart(); late.restart(); }
    Timer { id: soon; interval: 40; onTriggered: Hyprland.refreshToplevels() }
    Timer { id: late; interval: 420; onTriggered: Hyprland.refreshToplevels() }
    property bool any: false
    Timer { interval: 1000; repeat: true; running: root.any; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name !== "windowtitle" && e.name !== "windowtitlev2") root.poke(); }
    }
    Component.onCompleted: poke()

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property var mon: Hyprland.monitorFor(modelData)
            // a layer can't sit between windows, so while a special workspace is open over this screen the groups
            // beneath it lose their ornaments (they'd show through) and a group inside the special one gets them instead
            property string special: ""
            Connections {
                target: Hyprland
                function onRawEvent(e) {
                    if (e.name !== "activespecial") return;
                    const i = e.data.lastIndexOf(",");
                    if (e.data.slice(i + 1) === win.mon?.name) win.special = e.data.slice(0, i);
                }
            }
            Component.onCompleted: { Hyprland.refreshMonitors(); specialInit.start(); }
            Timer { id: specialInit; interval: 300; onTriggered: win.special = win.mon?.lastIpcObject?.specialWorkspace?.name ?? "" }
            // groups on this screen's active workspace: [{ x, y, w, n, act }] in screen coordinates
            readonly property var groups: {
                const ws = mon?.activeWorkspace?.id ?? -1, sp = special;
                const tops = Hyprland.toplevels.values.map(t => t.lastIpcObject)
                    .filter(o => o && !o.hidden && (sp ? o.workspace?.name === sp : o.workspace?.id === ws));
                if (tops.some(o => (o.fullscreen ?? 0) > 0)) return [];
                const seen = {}, out = [];
                for (const o of tops) {
                    const g = o.grouped ?? [];
                    if (g.length < 2 || seen[g[0]]) continue;
                    seen[g[0]] = true;
                    // the chosen tab: the member focused most recently
                    let act = 0, best = 1e9;
                    for (let i = 0; i < g.length; i++) {
                        const m = tops.find(x => x.address === g[i]);
                        if (m && m.focusHistoryID >= 0 && m.focusHistoryID < best) { best = m.focusHistoryID; act = i; }
                    }
                    out.push({ x: o.at[0] - (mon?.x ?? 0), y: o.at[1] - (mon?.y ?? 0), w: o.size[0], n: g.length, act });
                }
                return out;
            }
            onGroupsChanged: root.any = groups.length > 0
            visible: groups.length > 0
            color: "transparent"
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "rise-groupdeco"

            Repeater {
                model: win.groups
                Item {
                    id: grp
                    required property var modelData
                    readonly property real tw: (modelData.w - (modelData.n - 1) * root.gapsIn) / modelData.n
                    x: modelData.x
                    y: modelData.y - root.barH - 5
                    width: modelData.w
                    height: root.barH

                    // brass hooks at the bar's corners, just outside it
                    Filigree { size: 13; x: -7; y: -7 }
                    Filigree { size: 13; x: grp.width - 6; y: -7; rotation: 90 }
                    Filigree { size: 13; x: grp.width - 6; y: grp.height - 6; rotation: 180 }
                    Filigree { size: 13; x: -7; y: grp.height - 6; rotation: 270 }

                    Repeater {
                        model: grp.modelData.n
                        Item {
                            required property int index
                            readonly property bool chosen: index === grp.modelData.act
                            x: index * (grp.tw + root.gapsIn)
                            width: grp.tw
                            height: grp.height
                            // "◆" before the title, like a panel heading
                            Diamond {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                size: 7
                                color: parent.chosen ? Theme.fg : Theme.fade(Theme.gold, 0.7)
                            }
                            Diamond {
                                x: parent.width - 15
                                anchors.verticalCenter: parent.verticalCenter
                                size: 7
                                color: parent.chosen ? Theme.fg : Theme.fade(Theme.gold, 0.7)
                            }
                            // a brass stud in the gap to the next tab
                            Diamond {
                                visible: index < grp.modelData.n - 1
                                x: parent.width + root.gapsIn / 2 - 5
                                anchors.verticalCenter: parent.verticalCenter
                                size: 10
                                color: Theme.gold
                                border: Theme.bg
                            }
                        }
                    }
                }
            }
        }
    }
}
