import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// The first screen: the street of Nudgewick at night. Its name stands in blocks against the sky, Wick waits in the house of
// the puzzle to go on with, and the five difficulties are five houses, from a hut to a crooked tower; their windows light
// up as one plays there. One tap on a house plays its next puzzle, so trying a harder or an easier one costs nothing.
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

    // ---- places
    readonly property real column: wide ? (width - 3 * ui.margin) / 2 : width - 2 * ui.margin
    readonly property real sign: Math.min(column / 9.9, 150 * u)            // one letter of the name
    readonly property real skyH: ui.header + sign * 1.12 + 18 * u
    readonly property bool tight: !wide && height < 1000 * u                // room for a sign instead of the picture
    readonly property real cardY: skyH + (tight ? 18 : 34) * u
    // The street takes what its tallest house needs; the house of the puzzle to go on with takes the rest.
    readonly property real house: column / 5 * 0.8
    readonly property real streetNeed: plank + 24 * u + house * 0.68 * 0.62 + 5 * house * 0.62 + 20 * u
    readonly property real cardH: wide ? height - cardY - ui.margin : tight ? 100 * u : Math.max(300 * u, Math.min(800 * u, streetEnd - streetNeed - 40 * u - cardY))
    readonly property real streetX: wide ? 2 * ui.margin + column : ui.margin
    readonly property real streetY: wide ? skyH + 30 * u : cardY + cardH + (tight ? 20 : 40) * u
    readonly property real plank: Math.min(124 * u, height * 0.12)          // the name sign of a house
    readonly property real streetEnd: height - Math.max(ui.margin * 0.6, ui.corner ? ui.corner + 4 - plank / 2 : 0)      // Master's sign clear of AppLoad's handle
    readonly property real signPost: ui.header - (ui.header - 84 * u) / 2 + 6 * u - 84 * u

    // ---- the sky, with who is playing, help and the way out on signs, and the name of the village standing on the horizon
    Sky { u: page.u; width: page.width; height: page.skyH; band: page.ui.header; from: who.x + who.width + 30 * page.u; to: helper.x - 10 * page.u }
    Btn {
        id: who
        objectName: "person"; u: page.u; fill: Look.SAND; post: page.signPost; height: 84 * page.u; x: page.ui.margin; y: (page.ui.header - height) / 2 - 6 * page.u
        width: Math.min(Math.max(300 * page.u, face.width + called.implicitWidth + 70 * page.u), page.width - 2 * page.ui.margin - 330 * page.u); onClicked: page.people()
        Avatar { id: face; person: page.store.people.active; width: 58 * page.u; x: 14 * page.u; y: 10 * page.u }
        Label { id: called; objectName: "name"; u: page.u; size: 36; text: page.store.name; color: who.down ? "white" : "black"; x: face.x + face.width + 16 * page.u; width: parent.width - x - 22 * page.u; height: parent.height - 5 * page.u }
    }
    Btn { id: leaver; objectName: "close"; u: page.u; text: "Close"; fill: Look.SAND; post: page.signPost; width: 170 * page.u; height: who.height; x: page.width - page.ui.margin - width; y: who.y; onClicked: page.leave() }
    Btn { id: helper; objectName: "help"; u: page.u; icon: "help"; fill: Look.SAND; post: page.signPost; width: 92 * page.u; height: who.height; x: leaver.x - width - 24 * page.u; y: who.y; onClicked: page.help() }
    Item {
        x: page.ui.margin; y: page.skyH - height; width: page.column; height: page.sign * 1.1
        Repeater {
            model: ["N", "U", "D", "G", "E", "W", "I", "C", "K"]
            Item {
                id: letter
                required property int index
                required property string modelData
                readonly property real size: page.sign * 1.1
                x: index * page.column / 9 + (page.column / 9 - size) / 2; width: size; height: size
                rotation: [-4, 3, -2, 4, -3, 2, -4, 3, -2][index]; transformOrigin: Item.Bottom
                Rectangle { anchors { fill: parent; margins: 2 * page.u } radius: parent.width * 0.16; color: "black" }
                Rectangle { x: letter.size * 0.05; y: x; width: letter.size * 0.9; height: letter.size * 0.85; radius: letter.size * 0.12; color: [Look.MINT, Look.YELLOW, Look.SKY, Look.MINT, Look.ROSE, Look.RED, Look.YELLOW, Look.SKY, Look.ORANGE][letter.index]
                    Label { u: page.u; size: letter.size * 0.62 / page.u; display: true; text: letter.modelData; color: letter.index === 5 ? "white" : "black"; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter } }
            }
        }
    }

    // ---- the house of the puzzle to go on with, Wick inside, and the sign that leads in
    Item {
        id: card
        x: page.ui.margin; y: page.cardY; width: page.column; height: page.cardH
        readonly property string offer: Engine.tier(page.offer.tier).name + " " + Look.thousands(page.offer.level)
        readonly property var size: Engine.TIERS[page.offer.tier - 1].boards[0]
        readonly property bool stacked: page.wide && width < height * 1.25
        readonly property real ground: stacked ? height - 300 * page.u : height
        Rectangle { visible: !page.tight; color: "black"; width: parent.width; height: Math.max(3, Math.round(8 * page.u)); y: card.ground - height }
        Board {
            id: picture
            objectName: "picture"; visible: !page.tight; roof: true; tier: page.offer.tier
            puzzle: page.puzzle; game: page.game; columns: puzzle ? puzzle.columns : card.size[0]; rows: puzzle ? puzzle.rows : card.size[1]
            cell: Math.floor(Math.min((card.stacked ? card.width : card.width * 0.5) / (columns + 0.61), card.ground / (rows + 1.02)))
            x: card.stacked ? (card.width - width) / 2 : (card.width * 0.5 - width) / 2; y: card.ground - height
        }
        MouseArea { objectName: "hit-picture"; enabled: picture.visible; anchors.fill: picture; onClicked: page.play(page.offer.tier, page.offer.level) }
        Btn { objectName: "continue"; visible: page.tight; u: page.u; primary: true; display: true; size: 40; text: (page.begun ? "Continue " : "Play ") + card.offer; point: 1; width: parent.width; height: parent.height; onClicked: page.play(page.offer.tier, page.offer.level) }
        Item {
            visible: !page.tight
            x: card.stacked ? 0 : card.width * 0.5 + 30 * page.u; width: card.width - x; height: card.stacked ? 280 * page.u : 300 * page.u
            y: card.stacked ? card.height - height : card.ground - height
            Label { objectName: "offer"; u: page.u; size: 88; display: true; text: card.offer; width: parent.width; height: 110 * page.u; horizontalAlignment: card.stacked ? Text.AlignHCenter : Text.AlignLeft }
            Btn {
                objectName: "continue"; u: page.u; primary: true; display: true; size: 46; text: page.begun ? "Continue" : "Play"; point: 1
                y: 130 * page.u; height: 110 * page.u; post: card.stacked ? 0 : parent.height - y - height; width: Math.min(parent.width, 460 * page.u); x: card.stacked ? (parent.width - width) / 2 : 0
                onClicked: page.play(page.offer.tier, page.offer.level)
            }
        }
    }

    // ---- the street: five houses on the ground, their names on signs in front
    Item {
        id: street
        x: page.streetX; y: page.streetY; width: page.column; height: page.streetEnd - y
        readonly property real slot: width / 5
        readonly property real plank: page.plank
        readonly property real ground: height - plank - 24 * page.u
        readonly property real house: slot * 0.8                // the widest house
        readonly property real floorH: Math.min(house * 0.62, (ground - house * 0.68 * 0.62) / 5)
        Rectangle { color: "black"; x: -page.ui.margin; width: parent.width + 2 * page.ui.margin; height: Math.max(3, Math.round(8 * page.u)); y: street.ground - height / 2 }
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
                    floors: lot.index + 1; tier: lot.modelData.id; crooked: lot.index === 4; floorH: street.floorH; dark: plate.down || near.pressed
                    width: street.house * [1, 0.92, 0.84, 0.76, 0.68][lot.index]; x: (lot.width - width) / 2; y: street.ground - height
                    lit: Math.min(2 * floors, Math.ceil(lot.sum.solved * 2 * floors / 20))     // full after twenty solved
                }
                MouseArea { id: near; objectName: "hit"; x: home.x; y: home.y; width: home.width; height: home.height; onClicked: page.pick(lot.modelData.id) }
                Btn {
                    id: plate
                    objectName: "tier-" + lot.modelData.id; u: page.u; reach: 0; fill: Look.SAND
                    x: 6 * page.u; width: lot.width - 12 * page.u; y: street.ground + 18 * page.u; height: street.plank
                    onClicked: page.pick(lot.modelData.id)
                    Label { u: page.u; size: 44; display: true; text: lot.modelData.name; color: plate.down ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; x: 8 * page.u; width: parent.width - 2 * x; y: 4 * page.u; height: lot.sum.stars ? parent.height * 0.52 : parent.height - 9 * page.u }
                    Row {
                        visible: lot.sum.stars > 0; spacing: 6 * page.u; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.5; height: parent.height * 0.36
                        Icon { name: "star"; width: parent.height * 0.9; anchors.verticalCenter: parent.verticalCenter }
                        Label { objectName: "stars-" + lot.modelData.id; u: page.u; size: 32; display: true; text: lot.sum.stars; color: plate.down ? "white" : "black"; width: Math.ceil(implicitWidth); height: parent.height }
                    }
                }
            }
        }
    }
}
