import QtQuick
import "Look.js" as Look
import "People.js" as People

// Who is playing: everyone has a house, their face in the window and their name on a plate; tap it to go on as them. The
// light is on at whoever plays now. An empty house at the end takes somebody new. No passwords; it only keeps everyone's
// puzzles apart.
Page {
    id: page
    objectName: "people"
    title: "Who is playing?"
    property int at: 0
    signal chosen
    signal typeName(string id)          // "" for a new person
    readonly property var list: store.people.list
    readonly property real gap: 30 * u
    readonly property real plate: 104 * u
    readonly property int columns: Math.max(2, Math.min(5, Math.floor((width - 2 * ui.margin + gap) / (400 * u))))
    readonly property real one: (width - 2 * ui.margin - (columns - 1) * gap) / columns
    readonly property real begin: ui.header + 30 * u
    readonly property real foot: height - Math.max(ui.margin * 0.7, ui.corner ? ui.corner * 0.2 : 0) - (pages > 1 ? 120 * u : 0)
    readonly property real wanted: one * 0.72 * 1.25 + plate + 24 * u           // a house of full width, and its plate
    readonly property int rows: Math.max(1, Math.floor((height - begin - ui.margin + gap) / (wanted + gap)))
    readonly property real tall: Math.min(wanted, (foot - begin + gap) / rows - gap)
    readonly property int per: Math.max(1, rows * columns - 1)          // people on a page; the empty house ends every page
    readonly property int pages: Math.ceil(list.length / per)
    Component.onCompleted: at = Math.floor(list.findIndex(p => p.id === store.people.active) / per)
    onPagesChanged: at = Math.min(at, pages - 1)

    Repeater {
        model: page.list.slice(page.at * page.per, (page.at + 1) * page.per).concat([{ id: "" }])
        Item {
            id: card
            required property int index
            required property var modelData
            readonly property bool empty: modelData.id === ""
            readonly property bool me: modelData.id === page.store.people.active
            readonly property int stars: empty ? 0 : People.sum(me ? page.store.record : page.store.recordOf(modelData.id), 0).stars
            readonly property real wall: Math.min(width * 0.72, (height - page.plate - 24 * page.u) / 1.25)
            readonly property real line: Math.max(2, Math.round(4 * page.u))
            x: page.ui.margin + index % page.columns * (page.one + page.gap); y: page.begin + Math.floor(index / page.columns) * (page.tall + page.gap); width: page.one; height: page.tall

            // the house
            Item {
                id: house
                x: (card.width - card.wall) / 2; width: card.wall; height: card.wall * 1.25; y: card.height - page.plate - 24 * page.u - height
                Image {
                    source: "icons/gable-" + (card.empty ? "ffd473" : Look.person(card.modelData.id).slice(1)) + ".png"; width: card.wall * 1.2; height: card.wall * 0.62; x: -card.wall * 0.1
                    sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
                }
                Item {
                    id: front
                    y: card.wall * 0.56; width: card.wall; height: parent.height - y
                    readonly property real high: height - 2 * card.line - 6 * page.u
                    Rectangle { anchors.fill: parent; radius: 18 * page.u; color: "black" }
                    Rectangle { x: card.line; y: x; width: parent.width - 2 * x; height: front.high; radius: 18 * page.u - x; color: "white" }
                    Rectangle {     // the window, with its owner looking out; the light is on at whoever plays now
                        color: "black"; radius: width * 0.14
                        width: Math.min(card.wall * 0.46, front.high * 0.78); height: width; x: card.wall * 0.1; y: card.line + (front.high - height) / 2
                        Rectangle { visible: card.me; anchors { fill: parent; margins: card.line } radius: parent.radius * 0.7; color: Look.YELLOW }
                        Avatar { visible: !card.empty; person: card.modelData.id; width: parent.width * 0.72; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: card.line }
                    }
                    Rectangle {     // the door
                        color: "black"; radius: width * 0.3
                        width: card.wall * 0.24; height: front.high * 0.62; x: card.wall * 0.66; y: card.line + front.high - height + radius * 0.4
                        Rectangle { x: card.line; y: x; width: parent.width - 2 * x; height: parent.height - y - parent.radius; radius: parent.radius - x; color: Look.SAND }
                    }
                }
            }
            Rectangle { x: -page.gap / 2 - 1; width: card.width + page.gap + 2; height: Math.max(2, Math.round(6 * page.u)); y: house.y + house.height - height / 2; color: "black" }       // the street
            MouseArea { id: near; objectName: "hit"; anchors.fill: house; onClicked: card.empty ? page.typeName("") : page.choose(card.modelData.id) }

            // the name plate, and a brush to paint a new name on it
            Btn {
                id: plate
                objectName: card.empty ? "add" : "person-" + card.modelData.id; u: page.u; reach: 0; fill: Look.SAND; primary: card.me
                icon: card.empty ? "plus" : ""; text: card.empty ? "New player" : ""
                width: card.empty ? card.width : card.width - rename.width - 14 * page.u; height: page.plate; y: card.height - height
                onClicked: card.empty ? page.typeName("") : page.choose(card.modelData.id)
                Label { visible: !card.empty; u: page.u; size: 40; display: true; text: card.modelData.name || ""; color: plate.down ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; x: 12 * page.u; width: parent.width - 2 * x; y: 4 * page.u; height: card.stars ? parent.height * 0.54 : parent.height - 9 * page.u }
                Row {
                    visible: card.stars > 0; spacing: 6 * page.u; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.52; height: parent.height * 0.34
                    Icon { name: "star"; width: parent.height * 0.9; anchors.verticalCenter: parent.verticalCenter }
                    Label { objectName: "stars"; u: page.u; size: 30; display: true; text: card.stars; color: plate.down ? "white" : "black"; width: Math.ceil(implicitWidth); height: parent.height }
                }
            }
            Btn { id: rename; visible: !card.empty; objectName: "rename-" + card.modelData.id; u: page.u; icon: "brush"; fill: Look.SAND; reach: 0; width: Math.min(110 * page.u, card.width * 0.3); height: page.plate; x: card.width - width; y: plate.y; onClicked: page.typeName(card.modelData.id) }
        }
    }
    function choose(id) { store.select(id); chosen() }

    Btn { objectName: "earlier"; visible: page.pages > 1; u: page.u; icon: "back"; fill: Look.SAND; point: -1; width: 140 * page.u; x: later.x - width - 20 * page.u; y: later.y; enabled: page.at > 0; onClicked: page.at-- }
    Btn { id: later; objectName: "later"; visible: page.pages > 1; u: page.u; icon: "next"; fill: Look.SAND; point: 1; width: 140 * page.u; x: page.width - Math.max(page.ui.margin, page.ui.corner ? page.ui.corner + 10 * page.u : 0) - width; y: page.height - 110 * page.u; enabled: page.at < page.pages - 1; onClicked: page.at++ }
}
