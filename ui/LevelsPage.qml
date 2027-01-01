import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// The puzzles of one difficulty, a street of houses with their numbers, a page at a time. There is no last page and none is
// locked. Where one is solved the light is on and its stars sit on the roof; one that is begun has its door open; at the
// next one Wick waits at the door. Signs in the meadow lead along the street and to a number.
Page {
    id: page
    objectName: "levels"
    property var view                   // { tier, level }: a level that is in sight, also when coming back; 0 for the next puzzle
    readonly property int tier: view.tier
    readonly property int next: People.nextOpen(store.record, tier, 1).level
    property int sight: 1               // this level stays in sight when the window changes and a page holds more or fewer
    readonly property int at: Math.floor((sight - 1) / per)
    signal play(int tier, int level)
    signal jump

    title: Engine.tier(tier).name
    Component.onCompleted: { look(view.level || (store.record.last.tier === tier ? People.offered(store.record, store.games).level : next)); shop.prepare(tier, next) }
    function look(level) { sight = Math.max(1, Math.min(level, People.HIGHEST)); view.level = sight }
    function turn(n) { look(n * per + 1) }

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
            Rectangle { visible: tile.index % page.columns === 0; x: -page.ui.margin; width: page.width; height: 16 * page.u; y: parent.height - 4 * page.u; color: Look.GREEN }      // the grass they stand on
            // The house: its number painted in the gable; on its front the stars it has earned, two windows, lit where it is
            // solved, and the door between them, open where it is begun. At the next one Wick waits in front of the door.
            Image {
                source: "icons/gable-" + Look.tier(page.tier).slice(1) + ".png"; width: tile.wall * 1.2; height: tile.wall * 0.62; x: (tile.width - width) / 2
                sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
                Label {
                    u: page.u; size: tile.wall * 0.2 / page.u; display: true; text: Look.thousands(tile.level); color: area.pressed ? "white" : "black"; horizontalAlignment: Text.AlignHCenter
                    width: parent.width * 0.46; x: (parent.width - width) / 2; y: parent.height * 0.46; height: parent.height * 0.42
                }
            }
            Item {
                id: front
                x: (tile.width - tile.wall) / 2; y: tile.wall * 0.56; width: tile.wall; height: tile.height - y
                readonly property real high: height - 2 * tile.line - 6 * page.u
                Rectangle { anchors.fill: parent; radius: 18 * page.u; color: "black" }
                Rectangle { x: tile.line; y: x; width: parent.width - 2 * x; height: front.high; radius: 18 * page.u - x; color: area.pressed ? "black" : "white" }
                Stars { visible: tile.best !== null; n: tile.best ? tile.best[1] : 0; size: Math.min(tile.wall * 0.2, front.high * 0.34); spacing: size * 0.04; anchors.horizontalCenter: parent.horizontalCenter; y: tile.line + front.high * 0.06 }
                Repeater {
                    model: 2
                    Rectangle {     // a window, with its cross
                        required property int index
                        width: Math.min(tile.wall * 0.2, front.high * 0.36); height: width; radius: width * 0.16; color: "black"
                        x: index ? tile.wall * 0.88 - width : tile.wall * 0.12; y: tile.line + front.high * 0.94 - height
                        Rectangle {
                            anchors { fill: parent; margins: tile.line * 0.8 } radius: parent.radius * 0.5; color: tile.best ? Look.YELLOW : "black"
                            Rectangle { visible: tile.best !== null; width: tile.line * 0.8; height: parent.height; anchors.horizontalCenter: parent.horizontalCenter; color: "black" }
                            Rectangle { visible: tile.best !== null; height: tile.line * 0.8; width: parent.width; anchors.verticalCenter: parent.verticalCenter; color: "black" }
                        }
                    }
                }
                Item {              // the door, with its knob; open where it is begun
                    clip: true; width: tile.wall * 0.24; height: front.high * 0.6; x: (tile.wall - width) / 2; y: tile.line + front.high - height
                    Rectangle { width: parent.width; height: parent.height + radius; radius: width * 0.3; color: "black"
                        Rectangle { visible: !tile.begun; x: tile.line; y: x; width: parent.width - 2 * x; height: parent.height; radius: parent.radius - x; color: Look.SAND
                            Rectangle { width: Math.max(3, tile.line * 1.4); height: width; radius: width / 2; color: "black"; x: parent.width * 0.68; y: (parent.height - parent.radius) * 0.5 } } }
                }
            }
            Rectangle {             // Wick, waiting in front of the door of the next one
                visible: tile.next; color: "black"; radius: width * 0.2
                width: tile.wall * 0.42; height: width; x: (tile.width - width) / 2; y: tile.height - height + tile.line
                Rectangle { x: tile.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - tile.line; radius: parent.radius - x; color: Look.RED }
                Eyes { size: parent.width * 0.24; gap: size * 0.45; open: true; lookY: 0.4; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.24 }
                Item { clip: true; width: parent.width * 0.3; height: width * 0.36; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.56
                    Rectangle { y: parent.height - height; width: parent.width; height: width; radius: width / 2; color: "transparent"; border { color: "black"; width: Math.max(1.5, tile.line) } } }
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
    ground: edge
    Meadow { u: page.u; width: page.width; height: page.height; edge: page.edge }
    Btn { objectName: "jump"; u: page.u; text: "Find"; display: true; width: (page.tight ? 170 : 210) * page.u; height: 84 * page.u; post: page.post; x: page.ui.margin; y: page.footY; onClicked: page.jump() }
    Btn { objectName: "earlier"; u: page.u; point: -1; width: later.width; height: 84 * page.u; post: page.post; x: later.x - width - 30 * page.u; y: page.footY; visible: page.at > 0; onClicked: page.turn(page.at - 1) }
    Btn { id: later; objectName: "later"; visible: (page.at + 1) * page.per < People.HIGHEST; u: page.u; point: 1; width: (page.tight ? 130 : 150) * page.u; height: 84 * page.u; post: page.post; x: page.end - width; y: page.footY; onClicked: page.turn(page.at + 1) }
    clear: [].concat(Array.from({ length: rows }, (_, r) => Qt.rect(0, ui.header + 30 * u + r * (tall + gap), width, tall)))
}
