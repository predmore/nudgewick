import QtQuick
import "Look.js" as Look

// A button: a small block with a black lip below, like the blocks of the game. Black while pressed. The finger's target
// is larger than the face: `reach` on each side.
Item {
    id: b
    property real u: 1
    property string text: ""
    property string icon: ""
    property real size: 34
    property color fill: "white"
    property bool primary: false        // the one thing to do here: black
    property bool display: false
    property real reach: 8 * u
    readonly property bool down: area.pressed !== (primary && enabled)
    readonly property real line: Math.max(2, Math.round(4 * u))
    signal clicked

    height: 92 * u

    Rectangle { objectName: "face"; anchors.fill: parent; radius: 22 * b.u; color: b.enabled ? "black" : "white" }
    Rectangle {     // what cannot be tapped has no lip and no contour
        visible: b.enabled
        x: b.line; y: b.line; width: parent.width - 2 * b.line; height: parent.height - 2 * b.line - (b.down ? 0 : 5 * b.u)
        radius: 22 * b.u - b.line; color: b.down ? "black" : b.fill
    }
    Item {
        id: inner
        readonly property bool picture: b.icon !== "" && b.enabled && (b.text === "" || b.width > label.implicitWidth + 74 * b.u)      // words first
        readonly property real drawn: picture ? 38 * b.u : 0
        readonly property real gap: picture && b.text ? 12 * b.u : 0
        readonly property real room: parent.width - (b.width < 160 * b.u ? 10 : 24) * b.u - drawn - gap
        width: drawn + gap + label.width; height: parent.height - 5 * b.u; anchors.horizontalCenter: parent.horizontalCenter
        Icon { visible: inner.picture; name: b.icon; white: b.down; width: inner.drawn; anchors.verticalCenter: parent.verticalCenter }
        Label {
            id: label
            u: b.u; size: b.size; display: b.display; text: b.text; color: !b.enabled ? Look.FADED : b.down ? "white" : "black"
            x: inner.drawn + inner.gap; width: Math.max(0, Math.min(inner.room, Math.ceil(implicitWidth))); height: parent.height
        }
    }
    MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -b.reach } onClicked: b.clicked() }
}
