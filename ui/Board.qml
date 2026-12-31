import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look

// The house with the blocks inside, for playing and as a small picture. It only shows and tells what was touched: Game.js has
// the rules. A block is an item of its own, so a move redraws where it was and where it is, and nothing else. With `roof`, a
// roof of blocks stands above the walls, outside the item: `roofH` high, `eaves` wider on each side.
Item {
    id: board
    property var puzzle                 // null: an empty tray of the size `columns` x `rows`
    property var game: null
    property int columns: puzzle ? puzzle.columns : 4
    property int rows: puzzle ? puzzle.rows : 5
    property real cell: 100
    property bool playing: false
    property var hint: null             // { index, to }: shown on the block and on the floor
    property bool roof: false
    property int tier: 1                // the color of the roof
    property bool cheer: false          // a perfect win: the neighbors wake up and smile
    readonly property real inset: board.cell * 0.07                    // of the bed and its posts alike
    readonly property real roofH: roof ? Math.round(cell * 0.85) : 0
    readonly property real eaves: roof ? Math.round(cell * 0.22) : 0
    property int cross: -1              // the block that could not move, until the next touch
    readonly property int hand: playing && game ? Game.hand(game) : -1      // the block slid last
    readonly property real rim: Math.max(3, Math.round(cell * 0.085))
    readonly property bool solved: puzzle && game ? Game.solved(puzzle, game) : false
    readonly property int openings: playing && puzzle && !hint ? Game.dots(puzzle, game) : 0
    readonly property int target: hint ? Game.cells(puzzle, puzzle.pieces[hint.index].kind, hint.to) & ~Game.cells(puzzle, puzzle.pieces[hint.index].kind, game.at[hint.index]) : 0
    signal tapped(int index)
    signal swiped(int index, real right, real down)
    signal opening(int cell)
    signal stone

    width: columns * cell + 2 * rim; height: rows * cell + 2 * rim
    function xOf(at) { return at % columns * cell }
    function yOf(at) { return Math.floor(at / columns) * cell }

    Image {             // the roof, a picture from tools/icons.py for this difficulty and width
        visible: board.roof; source: board.roof ? "icons/roof-" + board.tier + "-" + (board.columns > 4 ? 5 : 4) + ".png" : ""
        x: -board.eaves; y: -board.roofH + board.cell * 0.08 + board.rim * 0.3; width: board.width + 2 * board.eaves; height: board.roofH
        sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
        Rectangle {     // the attic window: dark while Wick is out, lit once Wick is home
            readonly property real d: board.cell * 0.36
            width: d; height: d; radius: d / 2; x: (parent.width - d) / 2; y: parent.height * 0.58 - d / 2; color: "white"
            Rectangle {
                anchors { fill: parent; margins: Math.max(2, board.cell * 0.02) } radius: width / 2; color: "black"
                Rectangle {
                    visible: board.solved; anchors { fill: parent; margins: board.cell * 0.035 } radius: width / 2; color: Look.YELLOW
                    Rectangle { width: Math.max(2, board.cell * 0.03); height: parent.height; anchors.horizontalCenter: parent.horizontalCenter; color: "black" }
                    Rectangle { height: Math.max(2, board.cell * 0.03); width: parent.width; anchors.verticalCenter: parent.verticalCenter; color: "black" }
                }
            }
        }
    }
    Rectangle {         // a white rim, so the walls stand out against the night
        readonly property real out: Math.max(2, Math.round(board.rim * 0.35))
        x: -out; y: -out; width: parent.width + 2 * out; height: parent.height + 2 * out; radius: board.cell * 0.15 + board.rim * 0.8 + out; color: "white"
    }
    Rectangle { anchors.fill: parent; radius: board.cell * 0.15 + board.rim * 0.8; color: "black" }
    Rectangle { x: board.rim; y: board.rim; width: parent.width - 2 * x; height: parent.height - 2 * y; radius: board.cell * 0.15; color: "white" }
    Item {
        id: floor
        x: board.rim; y: board.rim; width: board.columns * board.cell; height: board.rows * board.cell

        // Wick's home: a pink bed, a white pillow at its head, the blanket with its white seam turned down.
        Item {
            id: bed
            visible: !!board.puzzle
            readonly property real line: Math.max(2, board.cell * 0.025)
            x: board.puzzle ? board.xOf(board.puzzle.home) + board.inset : 0; y: board.puzzle ? board.yOf(board.puzzle.home) + board.inset : 0
            width: 2 * board.cell - 2 * board.inset; height: width
            Rectangle {
                anchors.fill: parent; radius: board.cell * 0.14; color: "black"
                Rectangle { anchors { fill: parent; margins: bed.line } radius: parent.radius - bed.line; color: Look.ROSE }
            }
            Rectangle {         // the pillow
                x: board.cell * 0.2; y: board.cell * 0.13; width: parent.width - 2 * x; height: board.cell * 0.36; radius: board.cell * 0.12; color: "black"
                Rectangle { anchors { fill: parent; margins: bed.line } radius: parent.radius - bed.line; color: "white" }
            }
            Item {              // the blanket's hem: black, white, black
                y: board.cell * 0.62; x: bed.line; width: parent.width - 2 * x; height: board.cell * 0.18
                Rectangle { width: parent.width; height: bed.line; color: "black" }
                Rectangle { y: bed.line; width: parent.width; height: parent.height - 2 * bed.line; color: "white" }
                Rectangle { y: parent.height - bed.line; width: parent.width; height: bed.line; color: "black" }
            }
        }
        // Stones never move, and have no face.
        Repeater {
            model: board.puzzle ? board.columns * board.rows : 0
            Item {
                required property int index
                visible: (board.puzzle.stones & 1 << index) !== 0
                x: board.xOf(index); y: board.yOf(index); width: board.cell; height: board.cell
                Rectangle {
                    anchors { fill: parent; margins: board.cell * 0.02 } radius: board.cell * 0.3; color: "black"
                    Rectangle { x: parent.width * 0.2; y: parent.height * 0.18; width: parent.width * 0.26; height: parent.width * 0.09; radius: height / 2; color: "white"; rotation: -18 }
                }
            }
        }
        Repeater {
            model: board.puzzle ? board.puzzle.pieces : []
            Block {
                required property int index
                required property var modelData
                readonly property int at: board.game ? board.game.at[index] : modelData.at
                objectName: "block-" + index; z: big ? 2 : 0
                kind: modelData.kind; cell: board.cell; x: board.xOf(at); y: board.yOf(at)
                marked: !!board.hint && board.hint.index === index
                awake: big ? !board.solved : board.hint ? index === board.hint.index : index === board.hand      // a hint wakes the block it means
                cross: index === board.cross
                tucked: big && board.solved
                glad: !big && board.cheer
                lookX: big ? Math.sign(board.puzzle.home % board.columns - at % board.columns) : 0
                lookY: big ? Math.sign(Math.floor(board.puzzle.home / board.columns) - Math.floor(at / board.columns)) : 0
            }
        }
        // Where the block slid last could go on to, or back; and where a hint leads.
        Repeater {
            model: board.playing && board.puzzle ? board.columns * board.rows : 0
            Rectangle {         // a dot; where a hint leads, a ring of the lantern's yellow between black lines
                required property int index
                readonly property bool aim: (board.target & 1 << index) !== 0
                z: 3; visible: aim || (board.openings & 1 << index) !== 0
                width: board.cell * (aim ? 0.4 : 0.13); height: width; radius: width / 2; color: "black"
                x: board.xOf(index) + (board.cell - width) / 2; y: board.yOf(index) + (board.cell - height) / 2
                Rectangle { visible: parent.aim; anchors.centerIn: parent; width: parent.width * 0.82; height: width; radius: width / 2; color: Look.YELLOW
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.62; height: width; radius: width / 2; color: "black"
                        Rectangle { anchors.centerIn: parent; width: parent.width * 0.7; height: width; radius: width / 2; color: "white" } } }
            }
        }
        // The bed's frame and its four posts stand above the neighbors, so home can be found while they lie on it. The frame runs on the lines between the cells, beside every face and between the eyes of a wide one.
        Repeater {
            model: board.puzzle && !board.solved ? 4 : 0
            Rectangle {
                required property int index
                readonly property real d: board.cell * 0.09
                readonly property bool lying: index < 2
                z: 1; color: "black"
                readonly property real out: board.inset + d / 2             // from the bed's edge
                width: lying ? 2 * board.cell + d : d; height: lying ? d : 2 * board.cell + d
                x: bed.x - out + (index === 3 ? 2 * board.cell : 0); y: bed.y - out + (index === 1 ? 2 * board.cell : 0)
                Rectangle { anchors { fill: parent; margins: bed.line } color: Look.ROSE }
            }
        }
        Repeater {
            model: board.puzzle && !board.solved ? 4 : 0
            Rectangle {
                required property int index
                readonly property real d: board.cell * 0.22
                // Over Wick too, who may stand half on the bed, but not in the middle of the face.
                readonly property int wick: board.game ? board.game.at[Game.wick(board.puzzle)] : 0
                readonly property bool nose: wick % board.columns + 1 === board.puzzle.home % board.columns + (index % 2 ? 2 : 0) && Math.floor(wick / board.columns) + 1 === Math.floor(board.puzzle.home / board.columns) + (index > 1 ? 2 : 0)
                z: nose ? 1 : 3; width: d; height: d; radius: d / 2; color: "black"
                readonly property real out: board.inset + board.cell * 0.045        // as far out as the frame
                x: bed.x - out + (index % 2 ? bed.width + 2 * out - d : 0); y: bed.y - out + (index > 1 ? bed.height + 2 * out - d : 0)
                Rectangle { anchors { fill: parent; margins: bed.line } radius: width / 2; color: Look.ROSE
                    Rectangle { width: parent.width * 0.34; height: width; radius: width / 2; x: parent.width * 0.18; y: x; color: "white" } }
            }
        }
    }
    MouseArea {
        objectName: "tray"; enabled: board.playing; anchors.fill: floor
        property point from
        function cellAt(p) { return Math.max(0, Math.min(board.columns - 1, Math.floor(p.x / board.cell))) + board.columns * Math.max(0, Math.min(board.rows - 1, Math.floor(p.y / board.cell))) }
        onPressed: m => from = Qt.point(m.x, m.y)
        // A touch that moves more than a little, an eighth of a cell, is a swipe in its main direction; a trembling tap
        // stays a tap. A swipe that leads nowhere is answered by the blocked face, never by a tap.
        onReleased: m => {
            const at = cellAt(from), index = Game.blockOn(board.puzzle, board.game, at), right = (m.x - from.x) / board.cell, down = (m.y - from.y) / board.cell
            const moved = Math.hypot(m.x - from.x, m.y - from.y) > Math.max(14, board.cell * 0.13)
            if (index >= 0) { if (!moved) board.tapped(index); else if (Math.abs(right) > Math.abs(down)) board.swiped(index, right, 0); else board.swiped(index, 0, down) }
            else if (board.puzzle.stones & 1 << at) board.stone(); else board.opening(at)
        }
    }
}
