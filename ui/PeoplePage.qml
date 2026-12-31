import QtQuick
import "Look.js" as Look

// Who is playing: everyone has a house, their face in the window and their name on a sign hanging on its front; tap it to
// go on as them, or the brush leaning on the wall to paint a new name. The light is on at whoever plays now. An empty house
// at the end takes somebody new. No passwords; it only keeps everyone's puzzles apart.
Page {
    id: page
    objectName: "people"
    title: "Who is playing?"
    property int sight: 0               // this person of the list stays in sight when the window changes; first the one who plays
    readonly property int at: Math.floor(sight / per)
    signal chosen
    signal typeName(string id)          // "" for a new person
    readonly property var list: store.people.list
    // The houses stand on the meadow at the foot of the screen, as large as there is room for; with many people, further
    // streets of them rise above, and beyond that there are pages.
    readonly property real gap: 30 * u
    readonly property real plate: 0
    readonly property real begin: ui.header + 30 * u
    readonly property real low: height - Math.max(ui.margin * 0.6, ui.corner ? ui.corner * 0.2 : 0)
    readonly property int most: Math.max(2, Math.min(5, Math.floor((width - 2 * ui.margin + gap) / (300 * u + gap))))
    // Few people fill the screen: two houses side by side, then two by two, then three by three.
    readonly property int count: list.length + 1
    readonly property int columns: Math.min(most, ui.wide ? Math.max(2, Math.ceil(count / 2)) : count <= 4 ? 2 : count <= 9 ? 3 : most)
    readonly property real one: (width - 2 * ui.margin - (columns - 1) * gap) / columns
    readonly property real biggest: Math.min(one * 0.72, 760 * u) * 1.25 + 24 * u         // a row of houses as large as they get
    readonly property int rows: Math.max(1, Math.min(Math.ceil(count / columns), Math.floor((low - begin + gap) / (Math.min(biggest, 330 * u) + gap))))
    readonly property real tall: Math.min(biggest, (low - begin + gap) / rows - gap)
    readonly property int per: Math.max(1, rows * columns - 1)          // people on a page; the empty house ends every page
    readonly property int pages: Math.ceil(list.length / per)
    readonly property real edge: low - 24 * u                          // the meadow, where the front houses stand
    readonly property real rowsTop: low - rows * (tall + gap)
    ground: edge
    clear: [Qt.rect(0, rowsTop, width, height)].concat(far.visible ? [Qt.rect(0, far.y - far.height * 0.2, width, far.height * 1.2)] : [])
    moonSize: list.length === 1 ? Math.min(300 * u, (rowsTop - ui.header) * 0.5) : Math.min(150 * u, ui.header * 1.05, titleEnd - titleRight - 50 * u)
    moonX: list.length === 1 ? width - moonSize - 2 * ui.margin : titleEnd - moonSize - 24 * u
    moonY: list.length === 1 ? ui.header + 20 * u : 8 * u
    Component.onCompleted: sight = Math.max(0, list.findIndex(p => p.id === store.people.active))

    Meadow { u: page.u; width: page.width; height: page.height; edge: page.edge; keep: [[0, page.width]] }

    // Few people: a hill behind, with a row of far houses in the dark, so the sky above them is a place too.
    Item {
        id: far
        visible: page.list.length <= 2 && height > 120 * page.u
        width: page.width; height: Math.min(page.rowsTop - page.ui.header - 30 * page.u, page.width * 0.3); y: page.rowsTop - height + 10 * page.u
        Rectangle { x: -parent.width * 0.3; width: parent.width * 1.6; height: parent.width * 1.6; radius: width / 2; y: parent.height * 0.55; color: Look.GREEN }
        Repeater {
            model: [0.1, 0.24, 0.36, 0.62, 0.78, 0.9]
            Item {
                required property real modelData
                required property int index
                readonly property real w: far.height * [0.22, 0.17, 0.2, 0.18, 0.23, 0.16][index]
                x: modelData * far.width - w / 2; width: w; height: w * 1.1; y: far.height * 0.55 + Math.pow((modelData - 0.5) * 1.6, 2) * far.width * 0.4 - height + w * 0.06
                Image { source: "icons/gable-0057ff.png"; width: parent.w * 1.2; height: parent.w * 0.62; x: -parent.w * 0.1; sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height))) }
                Rectangle { y: parent.w * 0.56; width: parent.w; height: parent.height - y; color: Look.BLUE; border { color: "white"; width: Math.max(1, parent.w * 0.03) }
                    Rectangle { width: parent.width * 0.26; height: width; x: parent.width * 0.18; y: parent.height * 0.3; color: Look.YELLOW } }
            }
        }
    }
    Repeater {
        model: page.list.slice(page.at * page.per, (page.at + 1) * page.per).concat([{ id: "" }])
        Item {
            id: card
            required property int index
            required property var modelData
            readonly property bool empty: modelData.id === ""
            readonly property bool me: modelData.id === page.store.people.active
            readonly property real wall: Math.min(width * 0.72, 760 * page.u, (height - 24 * page.u) / 1.25)
            readonly property real line: Math.max(2, Math.round(4 * page.u), Math.round(wall * 0.012))
            readonly property int row: Math.floor(index / page.columns)
            x: page.ui.margin + index % page.columns * (page.one + page.gap); y: page.low - page.tall - (page.rows - 1 - row) * (page.tall + page.gap); width: page.one; height: page.tall

            // the house
            Item {
                id: house
                x: (card.width - card.wall) / 2 - card.width * 0.06; width: card.wall; height: card.wall * 1.25; y: card.height - 24 * page.u - height
                Image {
                    source: "icons/gable-thin-" + (card.empty ? "ffd473" : Look.person(card.modelData.id).slice(1)) + ".png"; width: card.wall * 1.2; height: card.wall * 0.62; x: -card.wall * 0.1
                    sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
                }
                Item {
                    id: front
                    y: card.wall * 0.56; width: card.wall; height: parent.height - y
                    readonly property real high: height - 2 * card.line - 6 * page.u
                    readonly property real free: high - (plate.y + plate.height - house.y - y) - 10 * page.u        // below the name
                    Rectangle { anchors.fill: parent; radius: 18 * page.u; color: "black" }
                    Rectangle { x: card.line; y: x; width: parent.width - 2 * x; height: front.high; radius: 18 * page.u - x; color: "white" }
                    Rectangle {     // the window, with its owner looking out; the light is on at whoever plays now
                        color: "black"; radius: width * 0.14
                        width: Math.min(card.wall * 0.4, front.high * 0.5, front.free - card.wall * 0.06); height: width; x: card.wall * 0.1; y: card.line + front.high - height - card.wall * 0.06
                        Rectangle { visible: card.me; anchors { fill: parent; margins: card.line } radius: parent.radius * 0.7; color: Look.YELLOW }
                        Avatar { visible: !card.empty; person: card.modelData.id; width: parent.width * 0.72; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: card.line }
                    }
                    Item {          // the door
                        clip: true; width: card.wall * 0.24; height: Math.min(front.high * 0.55, front.free); x: card.wall * 0.64; y: card.line + front.high - height
                        Rectangle { width: parent.width; height: parent.height + radius; radius: width * 0.3; color: "black"
                            Rectangle { x: card.line; y: x; width: parent.width - 2 * x; height: parent.height; radius: parent.radius - x; color: Look.SAND } }
                    }
                }
            }
            Rectangle { visible: card.row < page.rows - 1 && card.index % page.columns === 0; z: -1; x: -page.ui.margin; width: page.width; height: 16 * page.u; y: house.y + house.height - 4 * page.u; color: Look.GREEN }      // a street above the meadow
            MouseArea { id: near; objectName: "hit"; anchors.fill: house; onClicked: card.empty ? page.typeName("") : page.choose(card.modelData.id) }

            // the name, on a small sign hanging on the house front
            Btn {
                id: plate
                z: 1                // over the brush, which may reach under it in a small window
                objectName: card.empty ? "add" : "person-" + card.modelData.id; u: page.u; reach: 0; primary: card.me; held: near.pressed; display: true; size: 40
                icon: card.empty ? "plus" : ""; text: card.empty ? "New player" : card.modelData.name
                height: Math.max(64 * page.u, card.wall * 0.15); width: Math.min(card.wall * 0.92, Math.max(160 * page.u, implicitLabel.implicitWidth + 60 * page.u + (card.empty ? 56 * page.u : 0)))
                x: house.x + (card.wall - width) / 2; y: house.y + card.wall * 0.62; hang: card.wall * 0.05
                onClicked: card.empty ? page.typeName("") : page.choose(card.modelData.id)
                Label { id: implicitLabel; visible: false; u: page.u; size: 40; display: true; text: plate.text }
            }
            Item {          // a brush leaning on the wall, to paint a new name
                visible: !card.empty; objectName: "rename-" + card.modelData.id
                width: Math.max(90 * page.u, card.wall * 0.5); height: width; x: house.x + card.wall - width * 0.3; y: house.y + house.height - height * 0.95
                Icon { name: "brush"; width: parent.width; rotation: 8 }
                MouseArea { objectName: "hit"; anchors.fill: parent; onClicked: page.typeName(card.modelData.id) }
            }
        }
    }
    function choose(id) { store.select(id); chosen() }

    Btn { id: earlier; objectName: "earlier"; visible: page.pages > 1; u: page.u; point: -1; width: 130 * page.u; height: page.signH; x: later.x - width - 20 * page.u; y: later.y; hang: page.titleRight < x - 10 * page.u ? y : 0; enabled: page.at > 0; onClicked: page.sight = (page.at - 1) * page.per }
    Btn { id: later; objectName: "later"; visible: page.pages > 1; u: page.u; point: 1; width: 130 * page.u; height: page.signH; x: page.width - page.ui.margin - width; y: page.ui.header + 10 * page.u; hang: page.titleRight < earlier.x - 10 * page.u ? y : 0; enabled: page.at < page.pages - 1; onClicked: page.sight = (page.at + 1) * page.per }      // no rope across the title
}
