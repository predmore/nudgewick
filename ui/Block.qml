import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look

// One block. The neighbors sleep, and wake up only when touched: the one slid last keeps its eyes open, so the dots on the
// floor are plainly its own, and one that cannot move pulls a flat mouth. Wick, the big one, is awake and looks homeward;
// at home Wick falls asleep under the bed's pink blanket.
Item {
    id: block
    property real cell
    property int kind
    property color fill: Look.BLOCKS[kind]
    property bool awake: false
    property bool cross: false          // it cannot go there: eyes open, mouth flat
    property bool tucked: false         // Wick at home
    property bool marked: false         // shown by a hint
    property bool glad: false           // a neighbor woken by a perfect win: eyes open, a smile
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
    Rectangle {         // the mark of a hint: a frame in the lantern's yellow, between black lines
        visible: block.marked; anchors { fill: body; margins: block.cell * 0.035 }
        radius: body.radius * 0.75; color: "transparent"; border { color: "black"; width: block.cell * 0.03 }
        Rectangle { anchors { fill: parent; margins: block.cell * 0.025 } radius: parent.radius * 0.85; color: "transparent"; border { color: Look.YELLOW; width: block.cell * 0.06 }
            Rectangle { anchors { fill: parent; margins: block.cell * 0.055 } radius: parent.radius * 0.8; color: "transparent"; border { color: "black"; width: block.cell * 0.03 } } }
    }
    Eyes {              // in the upper cell of a tall block, so the bed's posts never cover them
        id: eyes
        // A neighbor's open eyes are a little larger than its closed ones, and look down a little: awake, not staring.
        readonly property bool woken: !block.big && open
        size: block.cell * (block.big ? 0.42 : woken ? 0.21 : 0.17); gap: size * (block.big ? 0.5 : woken ? 0.6 : 0.85); open: (block.awake || block.cross || block.glad) && !block.tucked
        lookX: block.lookX; lookY: woken ? 0.45 : block.lookY
        anchors.horizontalCenter: body.horizontalCenter; y: body.y + (block.big ? body.height * (block.tucked ? 0.3 : 0.4) : block.cell * 0.44) - height / 2      // asleep, a little higher: room for a smile above the blanket
    }
    Item {              // Wick's smile, small and sleepy at home; and a woken neighbor's
        visible: (block.big || block.glad) && !block.cross; clip: true
        width: block.cell * (block.tucked ? 0.22 : block.big ? 0.36 : 0.24); height: width * 0.36; anchors.horizontalCenter: body.horizontalCenter
        y: eyes.y + eyes.height + block.cell * (block.tucked ? 0.035 : block.big ? 0.14 : 0.06)
        Rectangle { y: parent.height - height; width: parent.width; height: width; radius: width / 2; color: "transparent"; border { color: "black"; width: Math.max(1.5, block.cell * 0.05) } }
    }
    Rectangle {         // a flat mouth
        visible: block.cross; color: "black"
        width: block.cell * (block.big ? 0.4 : 0.3); height: Math.max(2, block.cell * (block.big ? 0.06 : 0.05)); radius: height / 2
        anchors.horizontalCenter: body.horizontalCenter; y: eyes.y + eyes.height + block.cell * (block.big ? 0.2 : 0.1)
    }
    Repeater {          // a blocked block's brows, slanted down to the middle
        model: block.cross ? 2 : 0
        Rectangle {
            required property int index
            color: "black"; width: block.cell * (block.big ? 0.32 : 0.17); height: Math.max(2, block.cell * (block.big ? 0.055 : 0.04)); radius: height / 2
            rotation: index ? -20 : 20
            x: eyes.x + (index ? eyes.size + eyes.gap : 0) + (eyes.size - width) / 2 + (index ? -1 : 1) * eyes.size * 0.1; y: eyes.y - block.cell * (block.big ? 0.12 : 0.075)
        }
    }
    Item {              // the blanket over the lower part of the body: the bed's pink, its white seam turned down as a hem
        visible: block.tucked; clip: true
        x: body.x; y: body.y + body.height * 0.58; width: body.width; height: body.y + body.height - y
        Rectangle { y: body.y - parent.y; width: parent.width; height: body.height; radius: body.radius; color: Look.ROSE }
        Rectangle { width: parent.width; height: block.line; color: "black" }
        Rectangle { y: block.line; width: parent.width; height: block.cell * 0.16; color: "white" }
        Rectangle { y: block.line + block.cell * 0.16; width: parent.width; height: block.line; color: "black" }
    }
}
