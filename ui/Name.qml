import QtQuick
import "Look.js" as Look

// The name of the village, in blocks lying on a beam, at the top of the first screen. While the app starts it stands there
// alone on the night, at the same place (main.qml), so that a tap on the icon is answered at once.
Item {
    id: name
    property var ui
    property real room                  // the width of the screen
    readonly property real u: ui.u
    readonly property real letter: ui.wide ? Math.min((room - 2 * ui.margin) / 12, 170 * u) : Math.min((room - 2 * ui.margin) / 10.2, 150 * u)
    readonly property real beam: ui.header + 8 * u + letter * 1.06        // the top of the beam the letters stand on
    readonly property real span: letter * 1.12 * 9 - letter * 0.12
    x: (room - span) / 2; y: beam - height; width: span; height: letter

    Rectangle { x: -name.letter * 0.1; y: parent.height - 2 * name.u; width: parent.width + name.letter * 0.2; height: name.letter * 0.2; radius: height * 0.3; color: "white"
        Rectangle { anchors { fill: parent; margins: Math.max(2, Math.round(3 * name.u)) } radius: parent.radius; color: "black"
            Rectangle { anchors { fill: parent; margins: Math.max(2, Math.round(4 * name.u)) } anchors.bottomMargin: Math.max(4, 8 * name.u); radius: parent.radius * 0.6; color: Look.SAND } } }
    Repeater {
        model: ["N", "U", "D", "G", "E", "W", "I", "C", "K"]
        Item {
            id: letter
            required property int index
            required property string modelData
            readonly property real size: name.letter
            x: index * name.letter * 1.12; width: size; height: size
            rotation: [-4, 3, -2, 4, -3, 2, -4, 3, -2][index]; transformOrigin: Item.Bottom
            Rectangle { anchors { fill: parent; margins: -Math.max(2, 3 * name.u) } radius: parent.width * 0.18; color: "white" }
            Rectangle { anchors.fill: parent; radius: parent.width * 0.16; color: "black" }
            Rectangle { x: letter.size * 0.05; y: x; width: letter.size * 0.9; height: letter.size * 0.85; radius: letter.size * 0.12; color: [Look.MINT, Look.YELLOW, Look.SKY, Look.MINT, Look.ROSE, Look.RED, Look.YELLOW, Look.SKY, Look.ORANGE][letter.index]
                Label { u: name.u; size: letter.size * 0.62 / name.u; display: true; text: letter.modelData; color: letter.index === 5 ? "white" : "black"; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter } }
        }
    }
}
