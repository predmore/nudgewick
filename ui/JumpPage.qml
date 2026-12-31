import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// Going to a puzzle by its number, to play the one somebody else talks about. It is one house on the meadow: the number is
// painted in its gable, its lit windows are the keys, and its door leads in. Upright it has four floors of three windows;
// lying, two floors of six under a wide roof.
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

    readonly property bool wide: ui.wide
    readonly property int across: wide ? 6 : 3
    readonly property int floors: 12 / across
    readonly property real edge: height - Math.max(70 * u, ui.corner ? ui.corner * 0.6 : 0)
    readonly property real roofK: wide ? 0.164 : 0.56                       // the roof's height, to the width of the house
    readonly property real eavesK: wide ? 1.08 : 1.2                        // the roof's width
    readonly property real keyK: 0.62 / across                              // a window, about as wide as high
    readonly property real floorK: keyK * 1.34
    readonly property real room: width - 2 * ui.margin - (ui.corner ? ui.corner : 0)      // clear of AppLoad's resize handle in a window
    readonly property real wall: Math.min(room / eavesK, (edge - ui.header - 20 * u) / (roofK + floors * floorK + 0.05))
    readonly property real one: wall * keyK
    readonly property real floorH: wall * floorK
    readonly property real frontY: edge - floors * floorH - wall * 0.05     // the top of the front
    readonly property real line: Math.max(2, Math.round(5 * u), Math.round(wall * (wide ? 0.008 : 0.012)))
    readonly property real wallX: ui.margin + (room - wall) / 2
    ground: edge
    clear: [Qt.rect(wallX - wall * (eavesK - 1) / 2, frontY - wall * roofK, wall * eavesK, height)]

    Meadow { u: page.u; width: page.width; height: page.height; edge: page.edge; keep: [[page.wallX - 60 * page.u, page.wallX + page.wall + 60 * page.u]] }
    Image {             // the roof, with the number painted in it
        source: "icons/" + (page.wide ? "roof-" + page.tier + "-5" : "gable-thin-" + Look.tier(page.tier).slice(1)) + ".png"
        width: page.wall * page.eavesK; height: page.wide ? page.wall * page.eavesK * 0.85 / 5.61 : page.wall * 0.62
        x: page.wallX + (page.wall - width) / 2; y: page.frontY - (page.wide ? height - page.line : page.wall * 0.575)
        sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
        Label {
            objectName: "typed"; u: page.u; display: true; text: page.typed ? Look.thousands(page.typed) : "?"; color: page.typed ? "black" : Look.FADED
            size: (page.wide ? parent.height * 0.5 : page.wall * 0.2) / page.u; horizontalAlignment: Text.AlignHCenter
            width: parent.width * (page.wide ? 0.4 : 0.44); x: (parent.width - width) / 2
            y: page.wide ? parent.height * 0.38 : parent.height * 0.48; height: page.wide ? parent.height * 0.55 : parent.height * 0.36
        }
    }
    Rectangle {         // the front: white rim, black wall line, white wall; a line between the floors
        x: page.wallX - 3 * page.u; y: page.frontY - 3 * page.u; width: page.wall + 6 * page.u; height: page.edge - y + 4 * page.u; radius: 20 * page.u; color: "white"
        Rectangle {
            x: 3 * page.u; y: x; width: parent.width - 2 * x; height: parent.height - y; radius: 18 * page.u; color: "black"
            Rectangle { x: page.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x; radius: 18 * page.u - x; color: "white" }
        }
        Repeater {
            model: page.floors - 1
            Rectangle { required property int index; x: 3 * page.u + page.line; width: parent.width - 2 * x; height: page.line; y: 3 * page.u + page.wall * 0.05 + (index + 1) * page.floorH - height / 2; color: "black" }
        }
    }
    Repeater {          // the windows' sills
        model: 11
        Rectangle {
            required property int index
            readonly property int at: index < 11 ? index : 0
            x: page.wallX + (index % page.across + 0.5) * page.wall / page.across - width / 2; width: page.one + 24 * page.u; height: Math.max(6, 16 * page.u); radius: height / 3
            y: page.frontY + page.wall * 0.05 + Math.floor(index / page.across) * page.floorH + page.one + page.floorH * 0.12 - 2 * page.u; color: "black"
            Rectangle { x: Math.min(page.line * 0.8, parent.height * 0.28); y: x; width: parent.width - 2 * x; height: parent.height - 2 * x; radius: parent.radius - x; color: Look.SAND }
        }
    }
    Repeater {
        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "erase", "0", "go"].map((k, i) => page.wide && i >= 9 ? (i === 9 ? "0" : i === 10 ? "erase" : "go") : k)
        Btn {
            required property int index
            required property string modelData
            readonly property bool door: modelData === "go"
            objectName: "key-" + modelData; u: page.u; reach: 0; display: true; size: Math.min(modelData.length > 1 ? 44 : 80, page.one / page.u * (modelData.length > 1 ? 0.28 : 0.5))
            text: modelData === "erase" ? "Erase" : door ? "Play" : modelData; enabled: modelData.length === 1 || page.typed !== ""
            fill: modelData.length === 1 ? Look.YELLOW : modelData === "erase" ? "white" : Look.SAND; arch: door
            x: page.wallX + (index % page.across + 0.5) * page.wall / page.across - width / 2; width: page.one
            y: page.frontY + page.wall * 0.05 + Math.floor(index / page.across) * page.floorH + page.floorH * 0.12
            height: door ? page.edge - y + 2 * page.u : page.one
            onClicked: page.key(modelData)
            Rectangle {     // the door's knob
                visible: parent.door; width: Math.max(6, 16 * page.u); height: width; radius: width / 2; color: "black"
                x: parent.width * 0.76; y: parent.height * 0.62
            }
        }
    }
}
