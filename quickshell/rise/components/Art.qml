import QtQuick
import QtQuick.Shapes
import qs

// rise: the track cover as an ink wash in a brushed circle; no cover — a swirl of ink tones
Item {
    id: root

    property string url
    property real step: 6

    layer.enabled: true
    layer.effect: Dm { step: root.step; circle: true }

    Shape {
        anchors.fill: parent
        visible: img.status !== Image.Ready
        ShapePath {
            strokeWidth: -1
            fillGradient: ConicalGradient {
                centerX: root.width / 2; centerY: root.height / 2; angle: 50
                GradientStop { position: 0; color: Theme.fg }
                GradientStop { position: 0.25; color: Theme.s3 }
                GradientStop { position: 0.5; color: Theme.grey }
                GradientStop { position: 0.75; color: Theme.bg }
                GradientStop { position: 1; color: Theme.fg }
            }
            PathRectangle { width: root.width; height: root.height }
        }
    }
    Image {
        id: img
        anchors.fill: parent
        source: root.url
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(256, 256)
        asynchronous: true
    }
}
