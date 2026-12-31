import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// The puzzles of one difficulty, a page at a time. There is no last page. None is locked.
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
        spacing: 12 * page.u; height: page.ui.header; x: page.width - page.ui.margin - width; visible: page.sum.solved > 0
        Label { objectName: "sum"; u: page.u; size: 34; text: page.sum.solved + " solved"; height: parent.height; width: Math.ceil(implicitWidth) }
        Icon { name: "star"; width: 46 * page.u; anchors.verticalCenter: parent.verticalCenter }
        Label { u: page.u; size: 34; text: page.sum.stars; height: parent.height; width: Math.ceil(implicitWidth) }
    }

    readonly property real gap: 22 * u
    readonly property int columns: Math.max(3, Math.min(8, Math.floor((width - 2 * ui.margin + gap) / (260 * u))))
    readonly property real tile: (width - 2 * ui.margin - (columns - 1) * gap) / columns
    readonly property real room: height - ui.header - 150 * u
    readonly property int rows: Math.max(2, Math.floor((room + gap) / (Math.min(tile, 250 * u) + gap)))
    readonly property real tall: Math.min(tile, (room + gap) / rows - gap)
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
            readonly property bool dark: area.pressed !== next
            objectName: "level-" + level; visible: level <= People.HIGHEST
            x: page.ui.margin + index % page.columns * (page.tile + page.gap); y: page.ui.header + Math.floor(index / page.columns) * (page.tall + page.gap); width: page.tile; height: page.tall
            Rectangle { anchors.fill: parent; radius: 30 * page.u; color: "black" }
            Rectangle { id: face; readonly property real line: Math.max(2, Math.round(5 * page.u)); x: line; y: line; width: parent.width - 2 * line; height: parent.height - 2 * line - 7 * page.u; radius: 25 * page.u; color: tile.dark ? "black" : tile.best ? Look.tier(page.tier) : "white" }
            Label { u: page.u; size: 72; display: true; text: Look.thousands(tile.level); color: tile.dark ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; x: 14 * page.u; width: parent.width - 2 * x; height: tile.best || tile.begun || tile.next ? parent.height * 0.62 : parent.height - 7 * page.u }
            Rectangle {
                visible: tile.best !== null; color: "white"; radius: height / 2; border { color: "black"; width: Math.max(1, Math.round(3 * page.u)) }
                width: stars.width + 32 * page.u; height: 60 * page.u; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.62
                Stars { id: stars; n: tile.best ? tile.best[1] : 0; size: 40 * page.u; anchors.centerIn: parent }
            }
            Label { visible: !tile.best && (tile.begun || tile.next); u: page.u; size: 30; text: tile.begun ? "Begun" : "Next"; color: tile.dark ? "white" : "black"; horizontalAlignment: Text.AlignHCenter; width: parent.width; y: parent.height * 0.58; height: 48 * page.u }
            MouseArea { id: area; objectName: "hit"; anchors { fill: parent; margins: -page.gap / 2 } onClicked: page.play(page.tier, tile.level) }
        }
    }

    readonly property real footY: height - 122 * u
    readonly property real end: width - Math.max(ui.margin, ui.corner ? ui.corner + 10 * u : 0)
    readonly property bool tight: end - ui.margin < 760 * u
    Btn { objectName: "jump"; u: page.u; text: "Go to…"; width: (page.tight ? 160 : 200) * page.u; x: page.ui.margin; y: page.footY; onClicked: page.jump() }
    Btn { objectName: "earlier"; u: page.u; icon: "back"; width: later.width; x: later.x - span.width - width; y: page.footY; enabled: page.at > 0; onClicked: page.turn(page.at - 1) }
    Label { id: span; objectName: "span"; u: page.u; size: 34; text: Look.thousands(page.at * page.per + 1) + " to " + Look.thousands((page.at + 1) * page.per); horizontalAlignment: Text.AlignHCenter; visible: !page.tight; width: page.tight ? 16 * page.u : Math.min(330 * page.u, page.end - page.ui.margin - 520 * page.u); height: later.height; x: later.x - width; y: page.footY }
    Btn { id: later; objectName: "later"; u: page.u; icon: "next"; width: (page.tight ? 120 : 140) * page.u; x: page.end - width; y: page.footY; onClicked: page.turn(page.at + 1) }
}
