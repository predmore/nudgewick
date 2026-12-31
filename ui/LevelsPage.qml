import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// The puzzles of one difficulty, a street of houses with their numbers, a page at a time. There is no last page and none is
// locked. Where one is solved the light is on and its stars sit on the roof; one that is begun has its door open; at the
// next one Wick waits at the door.
Page {
    id: page
    objectName: "levels"
    property var view                   // { tier, page }: the page stays when coming back; -1 is the one with the next puzzle
    readonly property int tier: view.tier
    readonly property int next: People.nextOpen(store.record, tier, 1).level
    property int at: 0
    signal play(int tier, int level)
    signal jump

    title: Engine.tier(tier).name
    titleEnd: total.x - 20 * u
    Component.onCompleted: turn(view.page >= 0 ? view.page : Math.floor((store.record.last.tier === tier ? People.offered(store.record).level - 1 : next - 1) / per))
    function turn(n) { at = Math.max(0, Math.min(n, Math.floor((People.HIGHEST - 1) / per))); view.page = at }

    readonly property var sum: People.sum(store.record, tier)
    Row {
        id: total
        spacing: 12 * page.u; height: page.ui.header; x: page.width - page.ui.margin - width; visible: page.sum.stars > 0
        Icon { name: "star"; width: 60 * page.u; anchors.verticalCenter: parent.verticalCenter }
        Label { objectName: "sum"; u: page.u; size: 52; display: true; color: "white"; text: page.sum.stars; height: parent.height; width: Math.ceil(implicitWidth) }
    }

    readonly property real gap: 22 * u
    readonly property int columns: Math.max(3, Math.min(8, Math.floor((width - 2 * ui.margin + gap) / (260 * u))))
    readonly property real tile: (width - 2 * ui.margin - (columns - 1) * gap) / columns
    readonly property real room: footY - ui.header - 30 * u - 40 * u
    readonly property int rows: Math.max(2, Math.floor((room + gap) / (Math.min(tile, 270 * u) + gap)))
    readonly property real tall: Math.min(tile * 1.05, (room + gap) / rows - gap)
    readonly property int per: columns * rows

    Repeater {
        model: page.per
        Item {
            id: tile
            required property int index
            readonly property int level: page.at * page.per + index + 1
            readonly property var best: People.best(page.store.record, page.tier, level)
            readonly property bool begun: People.key(page.tier, level) in page.store.games
            readonly property bool next: level === page.next
            readonly property real wall: Math.min(width * 0.86, height / 1.12)          // the width of the house
            readonly property real line: Math.max(2, Math.round(4 * page.u))
            objectName: "level-" + level; visible: level <= People.HIGHEST
            x: page.ui.margin + index % page.columns * (page.tile + page.gap); y: page.ui.header + 30 * page.u + Math.floor(index / page.columns) * (page.tall + page.gap); width: page.tile; height: page.tall
            Rectangle { x: -page.gap / 2 - 1; width: parent.width + page.gap + 2; height: 16 * page.u; y: parent.height - 4 * page.u; color: Look.GREEN }      // the grass they stand on
            Image {
                source: "icons/gable-" + Look.tier(page.tier).slice(1) + ".png"; width: tile.wall * 1.2; height: tile.wall * 0.62; x: (tile.width - width) / 2
                sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
            }
            Stars { visible: tile.best !== null; n: tile.best ? tile.best[1] : 0; size: tile.wall * 0.2; spacing: size * 0.02; anchors.horizontalCenter: parent.horizontalCenter; y: tile.wall * 0.38 - size / 2 }
            Item {
                id: front
                x: (tile.width - tile.wall) / 2; y: tile.wall * 0.56; width: tile.wall; height: tile.height - y
                readonly property real high: height - 2 * tile.line - 6 * page.u
                Rectangle { anchors.fill: parent; radius: 18 * page.u; color: "black" }
                Rectangle { x: tile.line; y: x; width: parent.width - 2 * x; height: front.high; radius: 18 * page.u - x; color: area.pressed ? "black" : "white" }
                Label { u: page.u; size: 64; display: true; text: Look.thousands(tile.level); color: area.pressed ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; x: 10 * page.u; width: parent.width - 2 * x; y: tile.line; height: front.high * 0.55 }
                Repeater {
                    model: 2
                    Rectangle {     // windows: the light is on where it is solved
                        required property int index
                        width: tile.wall * 0.17; height: width; radius: width * 0.2; color: "black"
                        x: index ? tile.wall * 0.88 - width : tile.wall * 0.12; y: tile.line + front.high * 0.78 - height / 2
                        Rectangle { visible: tile.best !== null; anchors { fill: parent; margins: tile.line * 0.8 } radius: parent.radius * 0.5; color: Look.YELLOW }
                    }
                }
                Item {              // the door: open where it is begun
                    clip: true; width: tile.wall * 0.22; height: front.high * 0.42; x: (tile.wall - width) / 2; y: tile.line + front.high - height
                    Rectangle { width: parent.width; height: parent.height + radius; radius: width * 0.3; color: "black"
                        Rectangle { visible: !tile.begun; x: tile.line; y: x; width: parent.width - 2 * x; height: parent.height; radius: parent.radius - x; color: Look.SAND } }
                }
                Rectangle {         // Wick, waiting at the door of the next one
                    visible: tile.next; color: "black"; radius: width * 0.2
                    width: tile.wall * 0.34; height: width; x: (tile.wall - width) / 2; y: tile.line + front.high - height + tile.line
                    Rectangle { x: tile.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - tile.line; radius: parent.radius - x; color: Look.RED }
                    Eyes { size: parent.width * 0.26; gap: size * 0.4; open: true; lookY: 0.4; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.22 }
                }
            }
            MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -page.gap / 2 } onClicked: page.play(page.tier, tile.level) }
        }
    }

    // At the foot, signs in the meadow: to a number, and along the street to earlier and later houses.
    readonly property real edge: height - Math.max(52 * u, ui.corner ? ui.corner * 0.5 : 0)
    readonly property real footY: edge - 84 * u - 26 * u
    readonly property real post: edge - footY - 84 * u + 30 * u
    readonly property real end: width - Math.max(ui.margin, ui.corner ? ui.corner + 10 * u : 0)
    readonly property bool tight: end - ui.margin < 760 * u
    Meadow { u: page.u; width: page.width; height: page.height; edge: page.edge }
    Btn { objectName: "jump"; u: page.u; text: "Go to"; display: true; width: (page.tight ? 170 : 210) * page.u; height: 84 * page.u; post: page.post; x: page.ui.margin; y: page.footY; onClicked: page.jump() }
    Btn { objectName: "earlier"; u: page.u; icon: "back"; point: -1; width: later.width; height: 84 * page.u; post: page.post; x: later.x - span.width - width; y: page.footY; enabled: page.at > 0; onClicked: page.turn(page.at - 1) }
    Label { id: span; objectName: "span"; u: page.u; size: 34; display: true; color: "white"; text: Look.thousands(page.at * page.per + 1) + " to " + Look.thousands((page.at + 1) * page.per); horizontalAlignment: Text.AlignHCenter; visible: !page.tight; width: page.tight ? 16 * page.u : Math.min(330 * page.u, page.end - page.ui.margin - 520 * page.u); height: later.height; x: later.x - width; y: page.footY }
    Btn { id: later; objectName: "later"; u: page.u; icon: "next"; point: 1; width: (page.tight ? 130 : 150) * page.u; height: 84 * page.u; post: page.post; x: page.end - width; y: page.footY; onClicked: page.turn(page.at + 1) }
    clear: [Qt.rect(span.x, span.y, span.width, span.height), Qt.rect(total.x - 20 * u, 0, total.width + 40 * u, ui.header)].concat(Array.from({ length: rows }, (_, r) => Qt.rect(0, ui.header + 30 * u + r * (tall + gap), width, tall)))
}
