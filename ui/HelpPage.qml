import QtQuick
import "Engine.js" as Engine

// How to play, in four pictures.
Page {
    id: page
    objectName: "helping"
    title: "How to play"
    readonly property int columns: ui.wide ? 2 : 1
    readonly property real one: (width - (columns + 1) * ui.margin) / columns
    readonly property real tall: (height - ui.header - 30 * u) / (4 / columns)
    readonly property var parts: [
        { title: "Bring Wick home", text: "Wick is the big red one, and wide awake. Slide the sleeping neighbors aside until Wick stands on the pink rug with the four corners.", puzzle: "4x3 6 1 B0T2S3S8S9", at: null, undo: [] },
        { title: "Tap a block to slide it", text: "It goes into the opening beside it. Tap it again and it goes on to the next place, and at last back. You can also stroke a block in the direction it should go.", puzzle: "4x3 6 1 B0T2S3S8S9", at: [0, 6, 3, 8, 9], undo: [[1, 2, 6]] },
        { title: "One block, one move", text: "However far a block slides before you touch another, it counts as one move. The dots show where the last one can still go. Stones never move.", puzzle: "4x3 6 1 B0S11S8S9T3X2", at: [0, 6, 8, 9, 3], undo: [[1, 11, 6]] },
        { title: "Three stars", text: "Every puzzle tells its fewest possible moves. Do it in that many, without a hint, for three stars. Half as many again still earns two. The same number is the same puzzle for everyone, so compare!", puzzle: "4x3 6 1 B6T0S1S8S9", at: null, undo: [] }]
    Repeater {
        model: page.parts
        Item {
            required property int index
            required property var modelData
            x: page.ui.margin + index % page.columns * (page.one + page.ui.margin); y: page.ui.header + Math.floor(index / page.columns) * page.tall; width: page.one; height: page.tall
            Board {
                id: picture
                puzzle: Engine.parse(1, 1, modelData.puzzle); game: ({ at: modelData.at || puzzle.pieces.map(p => p.at), undo: modelData.undo, redo: [], hints: 0 }); playing: modelData.undo.length > 0; enabled: false
                cell: Math.floor(Math.min(parent.width * 0.42 / 4.2, (parent.height - 50 * page.u) / 3.2)); y: (parent.height - height) / 2
            }
            Item {
                x: picture.width + 44 * page.u; width: parent.width - x; height: head.height + body.contentHeight; y: (parent.height - height) / 2
                Label { id: head; u: page.u; size: 46; display: true; text: modelData.title; width: parent.width; height: 70 * page.u }
                Label { id: body; objectName: "words"; u: page.u; size: 34; text: modelData.text; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; verticalAlignment: Text.AlignTop; lineHeight: 1.12; y: head.height; width: parent.width; height: picture.parent.height - head.height - 20 * page.u }
            }
        }
    }
}
