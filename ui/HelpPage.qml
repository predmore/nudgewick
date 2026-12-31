import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look

// How to play: three pictures, a few words each.
Page {
    id: page
    objectName: "helping"
    title: "How to play"
    readonly property bool wide: ui.wide
    readonly property var parts: [
        { text: "Bring Wick home to the pink rug.", puzzle: "4x3 6 1 B0T2S3S8S9", at: null, undo: [] },
        { text: "Tap or swipe a block to slide it.", puzzle: "4x3 6 1 B0T2S3S8S9", at: [0, 6, 3, 8, 9], undo: [[1, 2, 6]] },
        { text: "Fewer moves, more stars.", puzzle: "", at: null, undo: [] }]
    // Below each other, the picture beside its words; or side by side, the words below.
    readonly property real one: wide ? (width - 4 * ui.margin) / 3 : width - 2 * ui.margin
    readonly property real tall: wide ? height - ui.header - ui.margin : (height - ui.header - 20 * u) / 3
    readonly property real words: wide ? Math.min(200 * u, tall * 0.3) : 0
    clear: wide ? [Qt.rect(0, ui.header + tall - words, width, words)] : [Qt.rect(ui.margin + one * 0.56, ui.header, width, height)]
    Repeater {
        model: page.parts
        Item {
            id: part
            required property int index
            required property var modelData
            readonly property real room: page.wide ? width : width * 0.56        // for the picture
            readonly property real high: page.wide ? height - page.words : height - 30 * page.u
            x: page.ui.margin + (page.wide ? index * (page.one + page.ui.margin) : 0); y: page.ui.header + (page.wide ? 0 : index * page.tall); width: page.one; height: page.tall
            Board {
                id: picture
                visible: part.modelData.puzzle !== ""; enabled: false
                puzzle: visible ? Engine.parse(1, 1, part.modelData.puzzle) : null
                game: visible ? { at: part.modelData.at || puzzle.pieces.map(p => p.at), undo: part.modelData.undo, hints: 0 } : null
                playing: part.modelData.undo.length > 0; roof: true; tier: 1
                cell: Math.floor(Math.min(part.room / 4.61, (part.high - 24 * page.u) / 4.02, 260 * page.u))
                x: (part.room - width) / 2; y: part.high - 24 * page.u - height + rim
            }
            Rectangle {         // the grass the house stands on
                visible: picture.visible; color: Look.GREEN; radius: height / 2
                x: picture.x - picture.eaves - 30 * page.u; width: picture.width + 2 * picture.eaves + 60 * page.u; y: part.high - 24 * page.u; height: 30 * page.u
            }
            Stars { visible: !picture.visible; n: 3; dark: true; size: Math.min(part.room / 3.5, part.high * 0.6, 220 * page.u); x: (part.room - width) / 2; y: (part.high - height) / 2 }
            Label {
                objectName: "words"; u: page.u; size: 56; display: true; color: "white"; text: part.modelData.text; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; lineHeight: 1.05
                x: page.wide ? 0 : part.room + 40 * page.u; width: parent.width - x; y: page.wide ? part.high : 0; height: page.wide ? page.words : part.high
                horizontalAlignment: page.wide ? Text.AlignHCenter : Text.AlignLeft; verticalAlignment: page.wide ? Text.AlignTop : Text.AlignVCenter
            }
        }
    }
}
