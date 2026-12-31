import QtQuick
import "Look.js" as Look

// Everything one can tap is a thing of the village with a black lip below, like the blocks of the game: a wooden plank, a
// signpost that points (`point`, on a `post` into the ground), a sign that hangs on ropes (`hang`), or a key. A white rim keeps it seen against the night. Black
// while pressed; flat, with gray words, while it cannot be used. The finger's target is larger than the face: `reach`.
Item {
    id: b
    property real u: 1
    property string text: ""
    property string icon: ""
    property bool trailing: false       // the picture after the words, as an arrow that leads on
    property real size: 34
    property color fill: Look.SAND
    property bool primary: false        // the one thing to do here: lit yellow
    property bool display: false
    property real reach: 8 * u
    property int point: 0               // a signpost: -1 points left, 1 right
    property real post: 0               // the post of a signpost, below it
    property real hang: 0               // a sign that hangs on two ropes this long, from the top edge
    property bool held: false
    property bool arch: false           // a door: round above, square at the floor
    property bool light: false          // white words, on a dark face           // pressed through something else, as a house through its name sign
    readonly property bool down: (area.pressed || held) && enabled
    readonly property real line: Math.max(2, Math.round(4 * u))
    readonly property real rim: Math.max(2, Math.round(3 * u))
    readonly property real lip: down || !enabled ? 0 : 5 * u
    readonly property real tip: point ? height / 2 : 0
    readonly property real body: width - tip            // the plank without its point
    readonly property real start: point < 0 ? tip : 0
    readonly property real round: (point ? 14 : 22) * u
    readonly property color face: down ? "black" : primary ? Look.YELLOW : fill
    readonly property color ink: !enabled ? Look.FADED : down || light ? "white" : "black"
    signal clicked

    height: 92 * u

    Repeater {          // the ropes of a hanging sign
        model: b.hang > 0 ? [0.2, 0.8] : []
        Rectangle { required property real modelData; color: Look.SAND; width: Math.max(3, 6 * b.u); x: b.start + b.body * modelData - width / 2; y: -b.hang; height: b.hang + b.line }
    }
    // From back to front: the white rim, the black of contour and lip, the face. A post and a point are drawn the same way;
    // the point is a square on its corner without rounding, and the plank is square where it joins, so no notch shows.
    Repeater {
        model: [["white", b.rim], ["black", 0]]
        Item {
            required property var modelData
            readonly property real out: modelData[1]
            Rectangle {
                visible: b.post > 0; color: parent.modelData[0]
                width: Math.max(8, 22 * b.u) + 2 * parent.out; x: b.start + (b.body - width) / 2; y: b.height - b.line; height: b.post + b.line + parent.out
            }
            Rectangle { objectName: parent.out ? "" : "face"; x: b.start - parent.out; y: -parent.out; width: b.body + 2 * parent.out; height: b.height + 2 * parent.out; radius: b.round + parent.out; color: parent.modelData[0] }
            Rectangle {
                visible: b.point !== 0; color: parent.modelData[0]
                x: b.point < 0 ? b.start : b.start + b.body - b.round; width: b.round; y: -parent.out; height: b.height + 2 * parent.out      // up to the edge, where the point begins
            }
            Rectangle {
                visible: b.arch; color: parent.modelData[0]
                x: b.start - parent.out; width: b.body + 2 * parent.out; y: b.height - b.round; height: b.round + parent.out
            }
            Rectangle {     // the point: a square on its corner, half outside the plank
                visible: b.point !== 0; color: parent.modelData[0]; rotation: 45; antialiasing: true
                width: (b.height + 2 * parent.out) / Math.SQRT2; height: width; x: (b.point < 0 ? b.start : b.start + b.body) - width / 2; y: (b.height - height) / 2
            }
        }
    }
    Rectangle { visible: b.post > 0; width: Math.max(8, 22 * b.u) - 2 * b.line; x: b.start + (b.body - width) / 2; y: b.height; height: b.post - b.line; color: Look.SAND }
    Item {
        readonly property real high: b.height - 2 * b.line - b.lip
        Rectangle { x: b.start + b.line; y: b.line; width: b.body - 2 * b.line; height: parent.high; radius: b.round - b.line; color: b.face }
        Rectangle { visible: b.point !== 0; color: b.face; x: b.point < 0 ? b.start : b.start + b.body - b.round; width: b.round; y: b.line; height: parent.high }
        Rectangle { visible: b.arch; color: b.face; x: b.start + b.line; width: b.body - 2 * b.line; y: b.line + parent.high - b.round; height: b.round }
        Rectangle {
            visible: b.point !== 0; color: b.face; rotation: 45; antialiasing: true
            width: parent.high / Math.SQRT2; height: width; x: (b.point < 0 ? b.start : b.start + b.body) - width / 2; y: b.line + (parent.high - height) / 2
        }
    }
    Item {
        id: inner
        readonly property bool picture: b.icon !== "" && b.enabled && (b.text === "" || b.body > label.implicitWidth + 74 * b.u)      // words first
        readonly property real drawn: !picture ? 0 : b.icon.startsWith("gable") ? 76 * b.u : b.text ? 38 * b.u : Math.min(b.height * 0.66, b.body * 0.66)      // a picture alone is larger
        readonly property real gap: picture && b.text ? 12 * b.u : 0
        readonly property real room: b.body - (b.body < 160 * b.u ? 10 : 24) * b.u - drawn - gap
        width: drawn + gap + label.width; height: parent.height - 5 * b.u; x: b.start + (b.body - width) / 2
        Icon { visible: inner.picture; name: b.icon; white: b.down && !b.icon.startsWith("gable"); width: inner.drawn; x: b.trailing ? label.width + inner.gap : 0; anchors.verticalCenter: parent.verticalCenter }
        Label {
            id: label
            u: b.u; size: b.size; display: b.display; text: b.text; color: b.ink
            x: b.trailing ? 0 : inner.drawn + inner.gap; width: Math.max(0, Math.min(inner.room, Math.ceil(implicitWidth))); height: parent.height
        }
    }
    MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -b.reach } onClicked: b.clicked() }
}
