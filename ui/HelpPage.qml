import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look

// How to play: one little puzzle from its start to its end in three scenes, a few words each. Upright they lie below each other, each on its own strip of
// meadow; lying, side by side on one meadow, the words above.
Page {
    id: page
    objectName: "helping"
    title: "How to play"
    readonly property bool wide: ui.wide
    readonly property var parts: [
        { text: "Tap blocks aside and bring Wick to bed.", puzzle: "4x3 2 2 B0S2S8S9S11", at: [0, 2, 8, 9, 11], undo: [] },
        { text: "Tap again to go farther, or swipe.", puzzle: "4x3 2 2 B0S2S8S9S11", at: [0, 10, 8, 9, 11], undo: [[1, 2, 10]] },
        { text: "Fewest moves, no hints: three stars.", puzzle: "4x3 2 2 B0S2S8S9S11", at: [2, 10, 8, 9, 11], undo: [], stars: true }]
    readonly property real one: wide ? (width - 4 * ui.margin) / 3 : width - 2 * ui.margin
    readonly property real words: wide ? Math.min(200 * u, height * 0.2) : 0
    readonly property real tall: wide ? Math.min(height - ui.header - ui.margin, words + one * 1.22 + grass) : (height - ui.header - 20 * u) / 3
    readonly property real begin: ui.header + (wide ? (height - ui.header - ui.margin - tall) * 0.45 : 0)       // the top of the scenes
    readonly property real grass: 34 * u
    // Stars only in the sky above each scene, never on a house, the words or the ground.
    ground: wide ? begin + tall - grass : height
    clear: wide ? [Qt.rect(0, begin, width, height)] : [0, 1, 2].map(i => Qt.rect(0, ui.header + i * tall + tall * 0.28, width, tall * 0.72)).concat([Qt.rect(ui.margin + one * 0.56, ui.header, width, height)])

    Meadow { visible: page.wide; u: page.u; width: page.width; height: page.height; edge: page.begin + page.tall - page.grass; keep: [[0, page.width]] }
    Repeater {
        model: page.parts
        Item {
            id: part
            required property int index
            required property var modelData
            readonly property real room: page.wide ? width : width * 0.56        // for the picture
            readonly property real high: height - page.grass - (page.wide ? page.words : 16 * page.u)
            x: page.ui.margin + (page.wide ? index * (page.one + page.ui.margin) : 0); y: page.begin + (page.wide ? 0 : index * page.tall); width: page.one; height: page.tall
            Rectangle {         // the ground of the scene, from edge to edge
                visible: !page.wide; color: Look.GREEN; x: -page.ui.margin; width: page.width; y: part.height - page.grass - 10 * page.u; height: part.index < page.parts.length - 1 ? page.grass : page.height
            }
            Board {
                id: picture
                enabled: false; roof: true; tier: 1
                puzzle: Engine.parse(1, 1, part.modelData.puzzle)
                game: ({ at: part.modelData.at || puzzle.pieces.map(p => p.at), undo: part.modelData.undo, hints: 0 })
                playing: part.modelData.undo.length > 0
                readonly property real lift: part.modelData.stars ? 1.15 : 0        // room for the stars above the roof
                cell: Math.floor(Math.min(part.room / 4.61, part.high / (4.02 + lift), 260 * page.u))
                x: (part.room - width) / 2; y: part.height - page.grass - (page.wide ? 0 : 10 * page.u) - height + rim
            }
            Stars {
                visible: part.modelData.stars === true; n: 3; dark: true; arc: true; size: picture.cell * 0.95
                x: picture.x + (picture.width - width) / 2; y: picture.y - picture.roofH - height - 6 * page.u
            }
            Label {
                objectName: "words"; u: page.u; size: 56; display: true; color: "white"; text: part.modelData.text; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; lineHeight: 1.05
                // lying, just above its picture
                x: page.wide ? 0 : part.room + 40 * page.u; width: parent.width - x; height: page.wide ? page.words : part.high
                y: page.wide ? picture.y - picture.roofH - (part.modelData.stars ? picture.cell * 1.15 : 0) - height - 6 * page.u : 0
                horizontalAlignment: page.wide ? Text.AlignHCenter : Text.AlignLeft; verticalAlignment: page.wide ? Text.AlignBottom : Text.AlignVCenter
            }
        }
    }
}
