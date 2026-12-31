import QtQuick
import "Look.js" as Look
import "People.js" as People

// Who is playing: tap a person to go on as them. No passwords; it only keeps everyone's puzzles apart.
Page {
    id: page
    objectName: "people"
    title: "Who is playing?"
    property int at: 0
    signal chosen
    signal typeName(string id)          // "" for a new person
    readonly property var list: store.people.list
    readonly property real begin: ui.header + 84 * u
    readonly property real row: 172 * u
    readonly property int columns: width > 1700 * u ? 2 : 1
    readonly property real one: (width - 2 * ui.margin - (columns - 1) * 40 * u) / columns
    readonly property bool tight: one < 760 * u        // the score stands below the name
    readonly property int per: Math.max(1, Math.floor((height - begin - 130 * u) / row)) * columns
    readonly property int pages: Math.ceil(list.length / per)
    Component.onCompleted: at = Math.floor(list.findIndex(p => p.id === store.people.active) / per)
    onPagesChanged: at = Math.min(at, pages - 1)

    Label { u: page.u; size: 32; text: "Everyone has their own solved puzzles and stars."; x: page.ui.margin; width: page.width - 2 * x; y: page.ui.header; height: 60 * page.u }
    Repeater {
        model: page.list.slice(page.at * page.per, (page.at + 1) * page.per)
        Item {
            id: card
            required property int index
            required property var modelData
            readonly property bool me: modelData.id === page.store.people.active
            readonly property var sum: People.sum(me ? page.store.record : page.store.recordOf(modelData.id), 0)
            x: page.ui.margin + index % page.columns * (page.one + 40 * page.u); y: page.begin + Math.floor(index / page.columns) * page.row; width: page.one; height: page.row
            Btn {
                id: plate
                objectName: "person-" + card.modelData.id; u: page.u; width: parent.width - 190 * page.u; height: parent.height - 24 * page.u; primary: card.me
                onClicked: { page.store.select(card.modelData.id); page.chosen() }
                Avatar { id: face; person: card.modelData.id; width: 100 * page.u; x: 22 * page.u; y: (plate.height - 5 * page.u - height) / 2 }
                Label { u: page.u; size: 48; display: true; text: card.modelData.name; color: plate.down ? "white" : "black"; x: face.x + face.width + 28 * page.u; width: (page.tight ? plate.width - 24 * page.u : score.x - 16 * page.u) - x; height: page.tight ? 84 * page.u : plate.height - 5 * page.u }
                Row {
                    id: score
                    spacing: 12 * page.u; height: page.tight ? 56 * page.u : plate.height - 5 * page.u; y: page.tight ? 78 * page.u : 0; x: page.tight ? face.x + face.width + 28 * page.u : plate.width - width - 32 * page.u
                    Label { u: page.u; size: 32; text: card.sum.solved ? card.sum.solved + (page.one > 900 * page.u ? " solved" : "") : page.one > 900 * page.u ? "Nothing solved yet" : ""; color: plate.down ? "white" : "black"; height: parent.height; width: Math.ceil(implicitWidth) }
                    Icon { visible: card.sum.solved > 0; name: "star"; width: 44 * page.u; anchors.verticalCenter: parent.verticalCenter }
                    Label { visible: card.sum.solved > 0; u: page.u; size: 32; text: card.sum.stars; color: plate.down ? "white" : "black"; height: parent.height; width: Math.ceil(implicitWidth) }
                }
            }
            Btn { objectName: "rename-" + card.modelData.id; u: page.u; size: 30; text: "Rename"; width: 166 * page.u; height: plate.height; x: parent.width - width; onClicked: page.typeName(card.modelData.id) }
        }
    }
    Street { u: page.u; width: page.width; height: page.height; above: page.pages > 1 ? page.height : adder.y + adder.height }
    Btn { id: adder; objectName: "add"; u: page.u; icon: "plus"; text: "Add a person"; width: 340 * page.u; x: page.ui.margin; y: page.pages > 1 ? page.height - 120 * page.u : page.begin + Math.ceil(page.list.length / page.columns) * page.row + 10 * page.u; onClicked: page.typeName("") }
    Btn { objectName: "earlier"; visible: page.pages > 1; u: page.u; icon: "back"; width: 120 * page.u; x: later.x - width - 20 * page.u; y: later.y; enabled: page.at > 0; onClicked: page.at-- }
    Btn { id: later; objectName: "later"; visible: page.pages > 1; u: page.u; icon: "next"; width: 120 * page.u; x: page.width - Math.max(page.ui.margin, page.ui.corner ? page.ui.corner + 10 * page.u : 0) - width; y: page.height - 120 * page.u; enabled: page.at < page.pages - 1; onClicked: page.at++ }
}
