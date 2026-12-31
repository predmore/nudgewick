import QtQuick
import "Look.js" as Look

// A thing of the village that does something: a broom, a lantern, a path back. It stands on the ground with its word on a
// small wooden plank in front; the plank goes black while pressed. One that cannot be used now is drawn in gray lines, its
// plank flat.
Item {
    id: thing
    property real u: 1
    property string icon
    property string text
    property real picture: 140 * u      // the size of the drawing
    property real room: 1000 * u        // the most it may be wide
    readonly property bool down: area.pressed && enabled
    readonly property real line: Math.max(2, Math.round(4 * u))
    readonly property real plankH: 62 * u
    signal clicked
    width: Math.min(room, Math.max(picture, words.implicitWidth + 44 * u)); height: picture + plankH * 0.62

    Icon { name: thing.icon; off: !thing.enabled; width: thing.picture; anchors.horizontalCenter: parent.horizontalCenter }
    Rectangle {         // the plank: a white rim, the black of contour and lip, the wood
        x: plank.x - 3 * thing.u; y: plank.y - 3 * thing.u; width: plank.width + 6 * thing.u; height: plank.height + 6 * thing.u; radius: plank.radius + 3 * thing.u; color: "white"
    }
    Rectangle {
        id: plank
        objectName: "face"
        width: Math.min(thing.width, words.implicitWidth + 40 * thing.u); height: thing.plankH; x: (thing.width - width) / 2; y: thing.height - height
        radius: 14 * thing.u; color: "black"
        Rectangle { x: thing.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - (thing.down || !thing.enabled ? 0 : 5 * thing.u); radius: parent.radius - x; color: thing.down ? "black" : Look.SAND }
        Label { id: words; u: thing.u; size: 36; display: true; text: thing.text; color: !thing.enabled ? Look.FADED : thing.down ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; x: 14 * thing.u; width: parent.width - 2 * x; height: parent.height - 5 * thing.u }
    }
    MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -8 * thing.u } onClicked: thing.clicked() }
}
