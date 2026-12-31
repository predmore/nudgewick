import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// The first screen: Nudgewick at night. Its name stands in blocks on a beam, Wick waits in a house on the hill with a
// signpost to go in, and below runs the street: five houses, from a hut to a crooked tower, the five difficulties. Their
// windows light up as one plays there. One tap on a house plays its next puzzle, so a harder or easier one costs nothing.
Item {
    id: page
    objectName: "home"
    property var ui
    property var store
    property var shop
    readonly property real u: ui.u
    readonly property bool wide: ui.wide
    readonly property var offer: People.offered(store.record)
    property var puzzle: null
    property var game: null
    readonly property bool begun: game !== null && !Game.untouched(game)
    signal play(int tier, int level)
    signal pick(int tier)
    signal people
    signal help
    signal leave
    Component.onCompleted: shop.want(offer.tier, offer.level, p => { game = store.game(p); puzzle = p })

    // ---- places, from the bottom up: the name signs of the street, the road, the houses on it; above, the hill
    readonly property real column: wide ? (width - 3 * ui.margin) / 2 : width - 2 * ui.margin
    // The name of the village: lying, larger and in the middle above both halves.
    readonly property real letter: wide ? Math.min((width - 2 * ui.margin) / 12, 170 * u) : Math.min(column / 10.2, 150 * u)
    readonly property real beam: ui.header + 8 * u + letter * 1.06         // the top of the beam the letters stand on
    readonly property bool tight: !wide && height < 1000 * u                // room for a sign instead of the house on the hill
    readonly property real plank: Math.min(84 * u, height * 0.09)           // the name sign of a house in the street, on a short post
    readonly property real post: 26 * u
    readonly property real low: height - Math.max(ui.margin * 0.6, ui.corner ? ui.corner + 4 - plank / 2 : 0)      // Master's sign clear of AppLoad's handle
    readonly property real road: low - plank - post - 38 * u                // where the street houses stand
    readonly property real house: column / 5 * (wide ? 0.9 : 0.8)           // the widest of them
    readonly property real floorH: Math.min(house * (wide ? 0.78 : 0.62), (road - (wide ? beam + 60 * u : beam + 300 * u) - house * 0.38) / 5)
    readonly property real crest: wide ? road + 6 * u : road - (house * 0.68 * 0.56 + 5 * floorH) - 40 * u       // the top of the hill
    readonly property real streetX: wide ? 2 * ui.margin + column : ui.margin

    Night {
        z: -10; ground: page.wide ? page.road : page.crest
        u: page.u; width: page.width; height: page.height; moon: Math.min(170 * page.u, page.wide ? page.ui.header * 1.1 : Math.min(page.ui.header * 0.92, helper.x - who.x - who.width - 60 * page.u))
        moonX: page.wide ? page.streetX + (page.column - moon) / 2 : helper.x - moon - 30 * page.u; moonY: page.wide ? page.beam + 40 * page.u : 6 * page.u
        clear: [Qt.rect(0, 0, who.x + who.width + 20 * page.u, page.ui.header), Qt.rect(0, page.ui.header, page.width, page.beam - page.ui.header + 30 * page.u),
                Qt.rect(card.x + picture.x - picture.eaves, card.y + picture.y - picture.roofH, picture.width + 2 * picture.eaves, picture.height + picture.roofH),
                Qt.rect(card.x + board.x, card.y + board.upper, board.w, 260 * page.u), Qt.rect(page.streetX, page.road - 5 * page.floorH - page.house * 0.7, page.column, page.height)]
    }

    // ---- the hill with Wick's house, and a signpost: its name above, the way in below
    readonly property real hillR: Math.max(width, height) * 1.1
    readonly property real hillX: card.x + card.houseX + picture.width / 2          // the middle of the hill
    function hillAt(x) { return wide ? crest : crest + hillR - Math.sqrt(Math.max(0, hillR * hillR - (x - hillX) * (x - hillX))) }
    Rectangle { z: -3; visible: !page.wide; x: page.hillX - page.hillR; y: page.crest; width: 2 * page.hillR; height: width; radius: page.hillR; color: Look.GREEN }
    Image {             // the way from Wick's house down to the street
        z: -1; visible: !page.wide && !page.tight; source: "icons/path.png"
        height: page.road - page.crest + 24 * page.u; width: height * 0.689; x: page.hillX - width * 0.58; y: page.crest - 20 * page.u
        sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
    }
    Item {
        id: card
        visible: !page.tight
        readonly property string offer: Engine.tier(page.offer.tier).name + " " + Look.thousands(page.offer.level)
        readonly property var size: Engine.TIERS[page.offer.tier - 1].boards[0]
        readonly property real houseX: (width * (page.wide ? 0.66 : 0.56) - picture.width) / 2
        x: page.ui.margin; y: page.beam + 40 * page.u; width: page.column; height: page.crest - y
        Board {
            id: picture
            objectName: "picture"; roof: true; tier: page.offer.tier
            puzzle: page.puzzle; game: page.game; columns: puzzle ? puzzle.columns : card.size[0]; rows: puzzle ? puzzle.rows : card.size[1]
            cell: Math.floor(Math.min(card.width * (page.wide ? 0.64 : 0.52) / (columns + 0.61), (card.height - 10 * page.u) / (rows + 1.02)))
            x: card.houseX; y: card.height - height + rim
        }
        MouseArea { objectName: "hit-picture"; anchors.fill: picture; onClicked: page.play(page.offer.tier, page.offer.level) }
        Item {
            id: board
            readonly property real w: Math.min(card.width - picture.x - picture.width - 60 * page.u, 520 * page.u)
            x: picture.x + picture.width + 50 * page.u; width: w; height: card.height
            readonly property real upper: Math.max(0, picture.y + picture.height * 0.3 - 120 * page.u)        // beside the middle of the house
            Btn {
                objectName: "offer"; u: page.u; display: true; size: 60; text: card.offer
                width: board.w; height: 116 * page.u; y: board.upper; post: 0
                onClicked: page.play(page.offer.tier, page.offer.level)
            }
            Btn {
                objectName: "continue"; u: page.u; primary: true; display: true; size: 46; text: page.begun ? "Continue" : "Play"; point: 1
                width: board.w; height: 110 * page.u; y: board.upper + 116 * page.u + 26 * page.u
                post: page.hillAt(card.x + board.x + (width - height / 2) / 2) - card.y - y - height + 16 * page.u      // its foot in the hill, where it stands
                onClicked: page.play(page.offer.tier, page.offer.level)
            }
            Rectangle {     // the post between the two signs
                color: "black"; width: Math.max(8, 22 * page.u); x: (board.w - 55 * page.u - width) / 2
                y: board.upper + 116 * page.u - 4 * page.u; height: 34 * page.u
                Rectangle { x: Math.max(2, Math.round(4 * page.u)); width: parent.width - 2 * x; height: parent.height; color: Look.SAND }
            }
        }
    }
    Btn { objectName: "continue"; visible: page.tight; u: page.u; primary: true; display: true; size: 40; text: (page.begun ? "Continue " : "Play ") + card.offer; point: 1; x: page.ui.margin; width: page.column - 30 * page.u; y: page.beam + 30 * page.u; height: 96 * page.u; onClicked: page.play(page.offer.tier, page.offer.level) }

    // ---- the top: who is playing, help and the way out on wooden signs, and the name of the village on its beam
    Btn {
        id: who
        objectName: "person"; u: page.u; height: 84 * page.u; x: page.ui.margin; y: (page.ui.header - height) / 2; hang: y
        width: Math.min(Math.max(300 * page.u, face.width + called.implicitWidth + 70 * page.u), page.width - 2 * page.ui.margin - 330 * page.u); onClicked: page.people()
        Avatar { id: face; person: page.store.people.active; width: 58 * page.u; x: 14 * page.u; y: 10 * page.u }
        Label { id: called; objectName: "name"; u: page.u; size: 36; text: page.store.name; color: who.down ? "white" : "black"; x: face.x + face.width + 16 * page.u; width: parent.width - x - 22 * page.u; height: parent.height - 5 * page.u }
    }
    Btn { id: leaver; objectName: "close"; u: page.u; text: "Close"; width: 170 * page.u; height: who.height; x: page.width - page.ui.margin - width; y: who.y; hang: y; onClicked: page.leave() }
    Btn { id: helper; objectName: "help"; u: page.u; icon: "help"; width: 92 * page.u; height: who.height; x: leaver.x - width - 24 * page.u; y: who.y; hang: y; onClicked: page.help() }
    Item {
        readonly property real span: page.letter * 1.12 * 9 - page.letter * 0.12
        x: (page.width - span) / 2; y: page.beam - height; width: span; height: page.letter
        Rectangle { x: -page.letter * 0.1; y: parent.height - 2 * page.u; width: parent.width + page.letter * 0.2; height: page.letter * 0.2; radius: height * 0.3; color: "white"
            Rectangle { anchors { fill: parent; margins: Math.max(2, Math.round(3 * page.u)) } radius: parent.radius; color: "black"
                Rectangle { anchors { fill: parent; margins: Math.max(2, Math.round(4 * page.u)) } anchors.bottomMargin: Math.max(4, 8 * page.u); radius: parent.radius * 0.6; color: Look.SAND } } }
        Repeater {
            model: ["N", "U", "D", "G", "E", "W", "I", "C", "K"]
            Item {
                id: letter
                required property int index
                required property string modelData
                readonly property real size: page.letter
                x: index * page.letter * 1.12; width: size; height: size
                rotation: [-4, 3, -2, 4, -3, 2, -4, 3, -2][index]; transformOrigin: Item.Bottom
                Rectangle { anchors { fill: parent; margins: -Math.max(2, 3 * page.u) } radius: parent.width * 0.18; color: "white" }
                Rectangle { anchors.fill: parent; radius: parent.width * 0.16; color: "black" }
                Rectangle { x: letter.size * 0.05; y: x; width: letter.size * 0.9; height: letter.size * 0.85; radius: letter.size * 0.12; color: [Look.MINT, Look.YELLOW, Look.SKY, Look.MINT, Look.ROSE, Look.RED, Look.YELLOW, Look.SKY, Look.ORANGE][letter.index]
                    Label { u: page.u; size: letter.size * 0.62 / page.u; display: true; text: letter.modelData; color: letter.index === 5 ? "white" : "black"; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter } }
            }
        }
    }

    // ---- the street: a road on the meadow, five houses on it, their names on signs in front
    // Behind the houses: the meadow, and the road along it from edge to edge.
    Meadow { z: -2; u: page.u; width: page.width; height: page.height; edge: page.road + 6 * page.u; keep: [[0, page.width]] }      // the road is its edge: no grass
    Rectangle {         // the road: black edges, sand
        z: -2; x: 0; width: page.width; y: page.road - 6 * page.u; height: 30 * page.u; color: "black"
        Rectangle { y: Math.max(2, Math.round(4 * page.u)); width: parent.width; height: parent.height - 2 * y; color: Look.SAND }
    }
    Item {
        id: street
        x: page.streetX; width: page.column; y: 0; height: page.height
        readonly property real slot: width / 5
        Repeater {
            model: Engine.TIERS
            Item {
                id: lot
                required property int index
                required property var modelData
                readonly property var sum: People.sum(page.store.record, modelData.id)
                x: index * street.slot; width: street.slot; height: street.height
                House {
                    id: home
                    objectName: "house-" + lot.modelData.id
                    floors: lot.index + 1; tier: lot.modelData.id; crooked: lot.index === 4; floorH: page.floorH; dark: plate.down
                    width: page.house * [1, 0.92, 0.84, 0.76, 0.68][lot.index]; x: (lot.width - width) / 2; y: page.road - height + 4 * page.u
                    lit: Math.min(2 * floors, Math.ceil(lot.sum.solved * 2 * floors / 20))     // full after twenty solved
                }
                MouseArea { id: near; objectName: "hit"; x: home.x; y: home.y; width: home.width; height: home.height; onClicked: page.pick(lot.modelData.id) }
                Btn {
                    id: plate
                    objectName: "tier-" + lot.modelData.id; u: page.u; reach: 0; held: near.pressed
                    x: 12 * page.u; width: lot.width - 24 * page.u; y: page.road + 38 * page.u; height: page.plank; post: page.post
                    display: true; size: 40; text: lot.modelData.name
                    onClicked: page.pick(lot.modelData.id)
                }
            }
        }
    }
}
