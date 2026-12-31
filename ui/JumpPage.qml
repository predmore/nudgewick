import QtQuick
import "Engine.js" as Engine
import "Look.js" as Look
import "People.js" as People

// Going to a puzzle by its number, to play the one somebody else talks about.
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
    readonly property bool tight: !wide && height < 1000 * u
    readonly property real head: (wide ? 0 : tight ? 140 : 270) * u         // the number above the keys
    readonly property real pad: Math.min(wide ? width * 0.45 : width - 2 * ui.margin, 1000 * u, (height - ui.header - ui.corner - head - 30 * u) / 4 / 0.62 * 3)
    readonly property real one: pad / 3
    Item {
        x: page.wide ? page.ui.margin : (page.width - page.pad) / 2; y: page.ui.header + (page.tight ? -20 : 20) * page.u; width: page.wide ? page.width - page.pad - 3 * page.ui.margin : page.pad; height: 220 * page.u
        Label { objectName: "typed"; u: page.u; size: 150; display: true; text: page.typed ? Look.thousands(page.typed) : "–"; color: page.typed ? "black" : Look.FADED; horizontalAlignment: Text.AlignHCenter; width: parent.width; height: 180 * page.u }
        Label { visible: !page.tight; u: page.u; size: 32; text: "Everyone gets the same puzzle for the same number."; horizontalAlignment: Text.AlignHCenter; width: parent.width; y: 176 * page.u; height: 44 * page.u }
    }
    Street { u: page.u; width: page.width; height: page.height; above: page.ui.header + page.head + 4 * page.one * 0.62 }
    Repeater {
        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "erase", "0", "go"]
        Btn {
            required property int index
            required property string modelData
            objectName: "key-" + modelData; u: page.u; reach: 0; display: true; size: modelData.length > 1 ? 44 : 64
            text: modelData === "erase" ? "Erase" : modelData === "go" ? "Play" : modelData; primary: modelData === "go"; enabled: modelData.length === 1 || page.typed !== ""
            x: (page.wide ? page.width - page.ui.margin - page.pad : (page.width - page.pad) / 2) + index % 3 * page.one + 8 * page.u; width: page.one - 16 * page.u
            y: page.ui.header + page.head + Math.floor(index / 3) * page.one * 0.62; height: page.one * 0.62 - 16 * page.u
            onClicked: page.key(modelData)
        }
    }
}
