import QtQuick
import "Look.js" as Look

// The ground the village stands on: a green meadow from `edge` down, tufts of grass along its edge. Only to look at.
Item {
    id: meadow
    property real u: 1
    property real edge: 0
    property var keep: []               // [from, to] across, where things stand: no grass there
    Rectangle { y: meadow.edge; width: meadow.width; height: meadow.height - y; color: Look.GREEN }
    Repeater {
        model: [0.03, 0.19, 0.37, 0.52, 0.71, 0.88]
        Icon {
            required property real modelData
            name: "tuft"; width: 84 * meadow.u; x: modelData * meadow.width; y: meadow.edge - width * 0.9
            visible: !meadow.keep.some(k => x + width > k[0] && x < k[1])
        }
    }
}
