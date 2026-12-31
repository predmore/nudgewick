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
    readonly property real inset: board.cell * 0.07                    // of the rug and its corners alike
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

        // Wick's home: a rug on the floor.
        Rectangle {
            visible: !!board.puzzle
            x: board.puzzle ? board.xOf(board.puzzle.home) + board.inset : 0; y: board.puzzle ? board.yOf(board.puzzle.home) + board.inset : 0
            width: 2 * board.cell - 2 * board.inset; height: width; radius: board.cell * 0.12; color: Look.ROSE; border { color: "black"; width: Math.max(1, board.cell * 0.02) }
            Rectangle { anchors { fill: parent; margins: board.cell * 0.09 } radius: board.cell * 0.08; color: "transparent"; border { color: "white"; width: board.cell * 0.045 } }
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
                awake: big ? !board.solved : index === board.hand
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
        // The corners of the rug lie over the neighbors, so home can be found while they stand on it. Wick stands over them.
        Item {
            id: corners
            visible: !!board.puzzle && !board.solved; z: 1
            // At the rug's own corners, inside Wick's outline, so no arm stands out beside Wick.
            x: (board.puzzle ? board.xOf(board.puzzle.home) : 0) + board.inset; y: (board.puzzle ? board.yOf(board.puzzle.home) : 0) + board.inset; width: 2 * board.cell - 2 * board.inset; height: width
            readonly property real arm: board.cell * 0.42
            readonly property real thick: Math.max(4, board.cell * 0.13)
            readonly property real edge: Math.max(1, board.cell * 0.026)
            Repeater {
                model: 16       // for each corner two black arms, then two pink ones a little smaller
                Rectangle {
                    required property int index
                    readonly property int corner: index % 4
                    readonly property int part: Math.floor(index / 4)
                    readonly property real inset: part > 1 ? corners.edge : 0
                    readonly property real length: corners.arm - 2 * inset
                    readonly property real breadth: corners.thick - 2 * inset
                    color: part > 1 ? Look.ROSE : "black"; radius: breadth * 0.3
                    width: part % 2 ? breadth : length; height: part % 2 ? length : breadth
                    x: corner % 2 ? parent.width - width - inset : inset; y: corner > 1 ? parent.height - height - inset : inset
                }
            }
        }
    }
    MouseArea {
        objectName: "tray"; enabled: board.playing; anchors.fill: floor
        property point from
        function cellAt(p) { return Math.max(0, Math.min(board.columns - 1, Math.floor(p.x / board.cell))) + board.columns * Math.max(0, Math.min(board.rows - 1, Math.floor(p.y / board.cell))) }
        onPressed: m => from = Qt.point(m.x, m.y)
        onReleased: m => {
            const at = cellAt(from), index = Game.blockOn(board.puzzle, board.game, at), right = (m.x - from.x) / board.cell, down = (m.y - from.y) / board.cell
            if (index >= 0) { if (Math.max(Math.abs(right), Math.abs(down)) > 0.35) board.swiped(index, right, down); else board.tapped(index) }
            else if (board.puzzle.stones & 1 << at) board.stone(); else board.opening(at)
        }
    }
}
