import QtQuick
import "Look.js" as Look

// Everything one can tap is a thing of the village with a black lip below, like the blocks of the game: a plain block, a
// signpost that points (`point`, on a `post`), or a thing with its picture above a short word (`stack`). Black while
// pressed. The finger's target is larger than the face: `reach` on each side.
Item {
    id: b
    property real u: 1
    property string text: ""
    property string icon: ""
    property bool trailing: false       // the picture after the words, as an arrow that leads on
    property real size: 34
    property color fill: "white"
    property bool primary: false        // the one thing to do here: black
    property bool display: false
    property real reach: 8 * u
    property int point: 0               // a signpost: -1 points left, 1 right
    property real post: 0               // the post of a signpost, below it
    property bool stack: false          // the picture above the word
    readonly property bool down: area.pressed !== (primary && enabled)
    readonly property real line: Math.max(2, Math.round(4 * u))
    readonly property real lip: down ? 0 : 5 * u
    readonly property real tip: point ? height / 2 : 0
    readonly property real body: width - tip            // the plank without its point
    readonly property real start: point < 0 ? tip : 0
    readonly property real round: (point ? 14 : 22) * u
    readonly property color ink: !enabled ? Look.FADED : down ? "white" : "black"
    signal clicked

    height: 92 * u

    Rectangle {         // a post, into the ground
        visible: b.post > 0; color: "black"; z: -1
        width: Math.max(8, 22 * b.u); x: b.start + b.body / 2 - width / 2; y: b.height - b.line; height: b.post + b.line
        Rectangle { x: b.line; width: parent.width - 2 * b.line; height: parent.height - b.line; color: Look.SAND }
    }
    Rectangle { objectName: "face"; x: b.start; width: b.body; height: parent.height; radius: b.round; color: b.enabled ? "black" : "white" }
    Rectangle {         // the point of a signpost: a square on its corner, half outside the plank
        visible: b.point !== 0; color: b.enabled ? "black" : "white"; radius: 6 * b.u; rotation: 45
        width: b.height / Math.SQRT2; height: width; x: (b.point < 0 ? b.start : b.start + b.body) - width / 2; y: (b.height - height) / 2
    }
    Item {              // what cannot be tapped has no lip and no contour
        visible: b.enabled
        readonly property real high: b.height - 2 * b.line - b.lip
        Rectangle { x: b.start + b.line; y: b.line; width: b.body - 2 * b.line; height: parent.high; radius: b.round - b.line; color: b.down ? "black" : b.fill }
        Rectangle {
            visible: b.point !== 0; color: b.down ? "black" : b.fill; radius: 4 * b.u; rotation: 45
            width: parent.high / Math.SQRT2; height: width; x: (b.point < 0 ? b.start : b.start + b.body) - width / 2; y: b.line + (parent.high - height) / 2
        }
    }
    Item {
        id: inner
        visible: !b.stack
        readonly property bool picture: b.icon !== "" && b.enabled && (b.text === "" || b.body > label.implicitWidth + 74 * b.u)      // words first
        readonly property real drawn: !picture ? 0 : b.text ? 38 * b.u : Math.min(b.height * 0.52, b.body * 0.6)      // a picture alone is larger
        readonly property real gap: picture && b.text ? 12 * b.u : 0
        readonly property real room: b.body - (b.body < 160 * b.u ? 10 : 24) * b.u - drawn - gap
        width: drawn + gap + label.width; height: parent.height - 5 * b.u; x: b.start + (b.body - width) / 2
        Icon { visible: inner.picture; name: b.icon; white: b.down; width: inner.drawn; x: b.trailing ? label.width + inner.gap : 0; anchors.verticalCenter: parent.verticalCenter }
        Label {
            id: label
            u: b.u; size: b.size; display: b.display; text: b.text; color: b.ink
            x: b.trailing ? 0 : inner.drawn + inner.gap; width: Math.max(0, Math.min(inner.room, Math.ceil(implicitWidth))); height: parent.height
        }
    }
    Item {              // a thing: its picture, and its name below
        visible: b.stack
        x: b.start; width: b.body; height: b.height - 5 * b.u
        readonly property real word: b.text ? Math.min(b.size * 1.25 * b.u, height * 0.32) : 0
        Icon { name: b.stack ? b.icon : ""; white: b.down; width: Math.min(parent.height - parent.word - 14 * b.u, parent.width - 20 * b.u); anchors.horizontalCenter: parent.horizontalCenter; y: (parent.height - parent.word - height) / 2 + 2 * b.u; off: !b.enabled }
        Label { u: b.u; size: b.size; display: b.display; text: b.text; color: b.ink; horizontalAlignment: Text.AlignHCenter; x: 8 * b.u; width: parent.width - 2 * x; y: parent.height - parent.word - 8 * b.u; height: parent.word }
    }
    MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -b.reach } onClicked: b.clicked() }
}
