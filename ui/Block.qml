import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look

// One block. The neighbors are asleep; Wick, the big one, looks homeward, and closes both eyes there.
Item {
    id: block
    property real cell
    property int kind
    property color fill: Look.BLOCKS[kind]
    property bool awake: false
    property bool marked: false         // shown by a hint
    property real lookX: 0
    property real lookY: 0
    readonly property bool big: kind === Engine.BIG
    readonly property real gap: Math.max(1, Math.round(cell * 0.02))
    readonly property real line: Math.max(1.5, cell * 0.028)
    readonly property real lip: cell * 0.04
    width: Engine.WIDTH[kind] * cell; height: Engine.HEIGHT[kind] * cell

    Rectangle { id: base; x: block.gap; y: block.gap; width: parent.width - 2 * block.gap; height: parent.height - 2 * block.gap; radius: block.cell * 0.15; color: "black" }
    Rectangle {
        id: body
        x: base.x + block.line; y: base.y + block.line; width: base.width - 2 * block.line; height: base.height - 2 * block.line - block.lip
        radius: base.radius - block.line; color: block.fill
    }
    Rectangle {         // the mark of a hint: a second contour, white between
        visible: block.marked; anchors { fill: body; margins: block.cell * 0.035 }
        radius: body.radius * 0.75; color: "transparent"; border { color: "white"; width: block.cell * 0.06 }
        Rectangle { anchors { fill: parent; margins: block.cell * 0.04 } radius: parent.radius * 0.7; color: "transparent"; border { color: "black"; width: block.cell * 0.035 } }
    }
    Eyes {              // in the upper cell of a tall block, so the corners of the rug never cover them
        id: eyes
        size: block.cell * (block.big ? 0.42 : 0.17); gap: size * (block.big ? 0.5 : 0.85); open: block.awake; lookX: block.lookX; lookY: block.lookY
        anchors.horizontalCenter: body.horizontalCenter; y: body.y + (block.big ? body.height * 0.4 : block.cell * 0.44) - height / 2
    }
    Item {              // Wick's smile
        visible: block.big; clip: true; width: block.cell * 0.36; height: width * 0.36; anchors.horizontalCenter: body.horizontalCenter; y: eyes.y + eyes.height + block.cell * 0.14
        Rectangle { y: parent.height - height; width: parent.width; height: width; radius: width / 2; color: "transparent"; border { color: "black"; width: Math.max(1.5, block.cell * 0.05) } }
    }
}
