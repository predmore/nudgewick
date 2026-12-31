import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// Going to a puzzle by its number, to play the one somebody else talks about. It is one big house on the meadow: the number
// is painted on its front, its lit windows are the keys, and its door leads in.
Page {
    id: page
    objectName: "jump"
    property int tier
    property string typed: ""
    signal chosen(int level)
    title: "Which " + Engine.tier(tier).name + " puzzle?"
    backText: "Cancel"
    function key(k) {
        if (k === "erase") typed = typed.slice(0, -1)
        else if (k === "go") { if (typed) chosen(Number(typed)) }
        else if (typed.length < String(People.HIGHEST).length && (typed || k !== "0")) typed += k
    }
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => { if (e.text >= "0" && e.text <= "9" && e.text.length === 1) key(e.text); else if (e.key === Qt.Key_Backspace) key("erase"); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) key("go"); else return; e.accepted = true }

    // The house: a roof 0.18 of its width, a front with the number and four rows of windows, as large as there is room.
    readonly property real edge: height - Math.max(70 * u, ui.corner ? ui.corner * 0.6 : 0)
    readonly property real wall: Math.min(width - 2 * ui.margin, (edge - ui.header - 16 * u) / 1.27)
    readonly property real roofH: wall * 0.85 / 5.61
    readonly property real line: Math.max(2, Math.round(5 * u))
    readonly property real pad: wall * 0.05
    readonly property real plate: wall * 0.2
    readonly property real one: (wall - 2 * pad) / 3                        // one window, with its share of the gaps
    readonly property real row: (wall * 1.27 - roofH - 2 * pad - plate - pad) / 4
    readonly property real houseY: edge - wall * 1.27 + roofH + 6 * u       // the top of the front
    clear: [Qt.rect((width - wall) / 2 - wall * 0.08, houseY - roofH, wall * 1.16, edge)]

    Meadow { u: page.u; width: page.width; height: page.height; edge: page.edge; keep: [[(page.width - page.wall) / 2 - 40 * page.u, (page.width + page.wall) / 2 + 40 * page.u]] }
    Image {
        source: "icons/roof-" + page.tier + "-5.png"; width: page.wall * 1.08; height: page.roofH * 1.08; x: (page.width - width) / 2; y: page.houseY - height + page.line * 2
        sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
    }
    Rectangle {         // the front: white rim, black wall line, white wall
        x: (page.width - page.wall) / 2 - 3 * page.u; y: page.houseY - 3 * page.u; width: page.wall + 6 * page.u; height: page.edge - y + 4 * page.u; radius: 26 * page.u; color: "white"
        Rectangle {
            x: 3 * page.u; y: x; width: parent.width - 2 * x; height: parent.height - y; radius: 24 * page.u; color: "black"
            Rectangle { x: page.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x; radius: 24 * page.u - x; color: "white" }
        }
    }
    Rectangle {         // the number, painted on a plate
        x: (page.width - page.wall) / 2 + page.pad; y: page.houseY + page.pad; width: page.wall - 2 * page.pad; height: page.plate
        radius: 18 * page.u; color: "black"
        Rectangle { x: page.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - 6 * page.u; radius: parent.radius - x; color: Look.SAND }
        Label { objectName: "typed"; u: page.u; size: page.plate / page.u * 0.62; display: true; text: page.typed ? Look.thousands(page.typed) : "?"; color: page.typed ? "black" : Look.FADED; horizontalAlignment: Text.AlignHCenter; x: 20 * page.u; width: parent.width - 2 * x; height: parent.height - 6 * page.u }
    }
    Repeater {
        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "erase", "0", "go"]
        Btn {
            required property int index
            required property string modelData
            readonly property bool door: modelData === "go"
            readonly property real wide: page.one - page.pad * 0.6
            objectName: "key-" + modelData; u: page.u; reach: 0; display: true; size: Math.min(modelData.length > 1 ? 50 : 80, height / page.u * 0.5)
            text: modelData === "erase" ? "Erase" : door ? "Play" : modelData; enabled: modelData.length === 1 || page.typed !== ""
            fill: modelData.length === 1 ? Look.YELLOW : modelData === "erase" ? "white" : Look.SAND
            x: (page.width - page.wall) / 2 + page.pad + index % 3 * page.one + (page.one - width) / 2; width: door ? wide * 0.8 : wide
            y: page.houseY + page.pad + page.plate + page.pad + Math.floor(index / 3) * page.row + (door ? page.row * 0.08 : page.row * 0.1); height: door ? page.edge - y + 2 * page.u : page.row * 0.8
            onClicked: page.key(modelData)
        }
    }
}
