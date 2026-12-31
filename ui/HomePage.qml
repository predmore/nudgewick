import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// The first screen: the name of the village in blocks, the puzzle to go on with, and the five difficulties.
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
    signal levels(int tier)
    signal people
    signal help
    signal leave
    Component.onCompleted: shop.want(offer.tier, offer.level, p => { game = store.game(p); puzzle = p })

    // ---- the top: who is playing, and the way out
    Btn {
        id: who
        objectName: "person"; u: page.u; x: page.ui.margin; y: (page.ui.header - height) / 2; width: Math.min(560 * page.u, page.width - 2 * page.ui.margin - 330 * page.u); onClicked: page.people()
        Avatar { id: face; person: page.store.people.active; width: 62 * page.u; x: 14 * page.u; y: 12 * page.u }
        Label { objectName: "name"; u: page.u; size: 36; text: page.store.name; color: who.down ? "white" : "black"; x: face.x + face.width + 18 * page.u; width: (swap.visible ? swap.x - 12 * page.u : parent.width - 20 * page.u) - x; height: parent.height - 5 * page.u }
        Label { id: swap; visible: who.width > 400 * page.u; u: page.u; size: 28; text: "Switch"; color: who.down ? "white" : "black"; width: Math.ceil(implicitWidth); x: parent.width - width - 24 * page.u; height: parent.height - 5 * page.u }
    }
    Btn { id: leaver; objectName: "close"; u: page.u; text: "Close"; width: 180 * page.u; x: page.width - page.ui.margin - width; y: who.y; onClicked: page.leave() }
    Btn { objectName: "help"; u: page.u; icon: "help"; width: 92 * page.u; x: leaver.x - width - 24 * page.u; y: who.y; onClicked: page.help() }

    // ---- places
    readonly property real begin: ui.header + 10 * u
    readonly property real column: wide ? (width - 3 * ui.margin) / 2 : width - 2 * ui.margin
    readonly property real sign: Math.min(column / 9.9, 190 * u)            // one letter of the name
    readonly property bool tight: !wide && height < 1000 * u                // room for a button instead of the picture
    readonly property real hero: wide ? height - begin - sign - 70 * u - ui.margin : tight ? 108 * u : Math.min(760 * u, height * 0.345)
    readonly property real listX: wide ? 2 * ui.margin + column : ui.margin
    readonly property real listY: wide ? begin : begin + sign + (tight ? 30 : 50) * u + hero + (tight ? 24 : 50) * u
    readonly property real row: Math.min((wide ? 230 : 182) * u, (height - listY - Math.max(ui.margin * 0.7, ui.corner && !wide ? ui.corner * 0.2 : 0)) / 5)

    // ---- the name
    Item {
        x: page.ui.margin; y: page.begin; width: page.column; height: page.sign * 1.12
        Repeater {
            model: ["N", "U", "D", "G", "E", "W", "I", "C", "K"]
            Item {
                id: letter
                required property int index
                required property string modelData
                readonly property real size: page.sign * 1.1
                x: index * page.column / 9 + (page.column / 9 - size) / 2; y: [0, 0.07, 0.02, 0.09, 0, 0.04, 0.1, 0.01, 0.06][index] * page.sign; width: size; height: size
                Rectangle { anchors { fill: parent; margins: 2 * page.u } radius: parent.width * 0.16; color: "black" }
                Rectangle { x: letter.size * 0.05; y: x; width: letter.size * 0.9; height: letter.size * 0.85; radius: letter.size * 0.12; color: [Look.MINT, Look.YELLOW, Look.SKY, Look.MINT, Look.ROSE, Look.RED, Look.YELLOW, Look.SKY, Look.ORANGE][letter.index]
                    Label { u: page.u; size: letter.size * 0.62 / page.u; display: true; text: letter.modelData; color: letter.index === 5 ? "white" : "black"; anchors.fill: parent; horizontalAlignment: Text.AlignHCenter } }
            }
        }
    }

    // ---- the puzzle to go on with
    Item {
        id: card
        x: page.ui.margin; y: page.begin + page.sign * 1.12 + (page.tight ? 22 : 44) * page.u; width: page.column; height: page.hero
        readonly property var size: Engine.TIERS[page.offer.tier - 1].boards[0]
        readonly property bool stacked: page.wide && width < height * 1.25
        Board {
            id: picture
            objectName: "picture"; visible: !page.tight
            puzzle: page.puzzle; game: page.game; columns: puzzle ? puzzle.columns : card.size[0]; rows: puzzle ? puzzle.rows : card.size[1]
            cell: Math.floor(Math.min((card.stacked ? card.width : card.width * 0.5) / (columns + 0.17), (card.stacked ? card.height - 340 * page.u : card.height) / (rows + 0.17)))
            x: card.stacked ? (card.width - width) / 2 : (card.width * 0.5 - width) / 2; y: card.stacked ? 0 : (card.height - height) / 2
        }
        MouseArea { objectName: "hit-picture"; enabled: picture.visible; anchors.fill: picture; onClicked: page.play(page.offer.tier, page.offer.level) }
        Btn { objectName: "continue"; visible: page.tight; u: page.u; primary: true; display: true; size: 40; text: (page.begun ? "Continue " : "Play ") + words.offer; icon: "next"; width: parent.width; height: parent.height; onClicked: page.play(page.offer.tier, page.offer.level) }
        Item {
            id: words
            visible: !page.tight
            readonly property string offer: Engine.tier(page.offer.tier).name + " " + Look.thousands(page.offer.level)
            x: card.stacked ? 0 : card.width * 0.5 + 30 * page.u; width: card.width - x; height: 320 * page.u
            y: card.stacked ? card.height - height : (card.height - height) / 2
            Label { u: page.u; size: 32; text: page.begun ? "Go on with" : People.sum(page.store.record, 0).solved ? "Up next" : "Start here"; width: parent.width; height: 44 * page.u; horizontalAlignment: card.stacked ? Text.AlignHCenter : Text.AlignLeft }
            Label { objectName: "offer"; u: page.u; size: 80; display: true; text: words.offer; y: 44 * page.u; width: parent.width; height: 96 * page.u; horizontalAlignment: card.stacked ? Text.AlignHCenter : Text.AlignLeft }
            Label { u: page.u; size: 32; text: !page.puzzle ? "" : page.begun ? Look.count(Game.moves(page.game), "move") + " so far" : "Can be done in " + page.puzzle.par + " moves"; y: 142 * page.u; width: parent.width; height: 44 * page.u; horizontalAlignment: card.stacked ? Text.AlignHCenter : Text.AlignLeft }
            Btn { objectName: "continue"; u: page.u; primary: true; display: true; size: 40; text: page.begun ? "Continue" : "Play"; icon: "next"; y: 212 * page.u; height: 108 * page.u; width: Math.min(parent.width, 440 * page.u); x: card.stacked ? (parent.width - width) / 2 : 0; onClicked: page.play(page.offer.tier, page.offer.level) }
        }
    }

    // ---- the difficulties
    Repeater {
        model: Engine.TIERS
        Btn {
            id: line
            required property int index
            required property var modelData
            readonly property var done: People.sum(page.store.record, modelData.id)
            objectName: "tier-" + modelData.id; u: page.u; reach: 0
            x: page.listX; y: page.listY + index * page.row; width: page.column; height: page.row - (page.tight ? 12 : 22) * page.u
            onClicked: page.levels(modelData.id)
            Rectangle { x: 26 * page.u; width: height; height: Math.min(74 * page.u, line.height * 0.62); anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -3 * page.u } radius: 16 * page.u; color: Look.tier(line.modelData.id); border { color: "black"; width: Math.max(2, Math.round(4 * page.u)) }
                Eyes { size: 20 * page.u; anchors.centerIn: parent } }
            Label { u: page.u; size: 48; display: true; text: line.modelData.name; color: line.down ? "white" : "black"; x: 130 * page.u; width: parent.width * 0.3; height: parent.height - 5 * page.u }
            Label { u: page.u; size: 30; text: line.modelData.moves[0][0] + " to " + line.modelData.moves[1][1] + " moves"; color: line.down ? "white" : "black"; x: 130 * page.u + parent.width * 0.3; width: parent.width * 0.25; height: parent.height - 5 * page.u }
            Row {
                visible: line.done.solved > 0; spacing: 10 * page.u; height: parent.height - 5 * page.u; x: parent.width - width - 74 * page.u
                Label { objectName: "solved"; u: page.u; size: 32; text: line.done.solved + " solved"; color: line.down ? "white" : "black"; height: parent.height; width: Math.ceil(implicitWidth) }
                Item { width: 8 * page.u; height: 1 }
                Icon { name: "star"; width: 40 * page.u; anchors.verticalCenter: parent.verticalCenter }
                Label { u: page.u; size: 32; text: line.done.stars; color: line.down ? "white" : "black"; height: parent.height; width: Math.ceil(implicitWidth) }
            }
            Icon { name: "next"; white: line.down; width: 34 * page.u; x: parent.width - width - 24 * page.u; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -3 * page.u } }
        }
    }
}
