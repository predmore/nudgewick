import QtQuick

// A pair of eyes. Closed ones are the lower half of a ring; open ones look to where `lookX`, `lookY` point (-1 to 1).
Item {
    id: eyes
    property real size: 20              // of one eye
    property real gap: size * 0.75
    property bool open: false
    property real lookX: 0
    property real lookY: 0
    readonly property real line: Math.max(1.5, size * 0.17)
    width: 2 * size + gap; height: size
    Repeater {
        model: 2
        Item {
            required property int index
            x: index * (eyes.size + eyes.gap); width: eyes.size; height: eyes.size
            Item {
                visible: !eyes.open; clip: true; y: parent.height * 0.5; width: parent.width; height: parent.height / 2
                Rectangle { y: -parent.height; width: parent.width; height: width; radius: width / 2; color: "transparent"; border { color: "black"; width: eyes.line } }
            }
            Rectangle {
                visible: eyes.open; anchors.fill: parent; radius: width / 2; color: "white"; border { color: "black"; width: eyes.line * 0.8 }
                Rectangle { width: parent.width * 0.56; height: width; radius: width / 2; color: "black"; x: (parent.width - width) / 2 * (1 + eyes.lookX * 0.55); y: (parent.height - height) / 2 * (1 + eyes.lookY * 0.55) }
            }
        }
    }
}
