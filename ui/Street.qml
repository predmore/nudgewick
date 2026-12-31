import QtQuick
import "Engine.js" as Engine

// The neighbors at the foot of a screen that has room for them. Only to look at.
Item {
    id: street
    property real u: 1
    property real above: 0              // where the screen's own things end
    readonly property real cell: Math.min(190 * u, width / 8.4)
    visible: height - above > cell * 3.4
    Rectangle { width: parent.width; height: Math.max(2, Math.round(5 * street.u)); y: parent.height - 70 * street.u; color: "black" }
    Repeater {
        // [kind, place from the left in blocks, floor]
        model: [[Engine.TALL, 0, 0], [Engine.SINGLE, 1, 0], [Engine.WIDE, 2, 0], [Engine.SINGLE, 3, 1], [Engine.SINGLE, 4, 0], [Engine.BIG, 5, 0], [Engine.TALL, 7, 0]]
        Block {
            required property var modelData
            kind: modelData[0]; cell: street.cell; awake: big; lookY: -1; lookX: -1
            x: (street.width - 8 * cell) / 2 + modelData[1] * cell; y: street.height - 70 * street.u - height - modelData[2] * cell
        }
    }
}
