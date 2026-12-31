import QtQuick
import "Look.js" as Look
import "People.js" as People

// Painting a name on a person's plate, with wooden keys of its own: the tablet's keyboard is not there for AppLoad apps. A
// connected keyboard works too.
Page {
    id: page
    objectName: "name"
    property string who: ""             // "" for a new person
    property string typed: ""
    property bool capital: true
    property bool more: false           // accents and digits instead of letters
    property string problem: ""
    signal done
    title: who ? "Rename" : "New player"
    titleEnd: saver.x - 16 * u
    backText: "Cancel"
    Component.onCompleted: { if (who) { typed = People.person(store.people, who).name; capital = false } forceActiveFocus() }

    function key(c) {
        problem = ""
        if (typed.length + c.length > People.LONGEST) { problem = "That is the longest name."; return }
        if (c === " " && (typed === "" || typed.endsWith(" "))) return
        typed += c; capital = c === " " || c === "-"
    }
    function erase() { problem = ""; typed = Array.from(typed).slice(0, -1).join(""); capital = typed === "" }
    function save() {
        problem = People.problem(store.people, typed, who)
        if (problem) return
        if (who) store.rename(who, typed); else store.add(typed)
        done()
    }
    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Backspace) erase()
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) save()
        else if (e.key === Qt.Key_Escape) back()
        else if (e.text && e.text >= " " && e.text !== "\u007f" && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier))) key(e.text)
        else return
        e.accepted = true
    }

    Street { u: page.u; width: page.width; height: page.height; above: page.body + page.rows * page.tall }
    Btn { id: saver; objectName: "save"; u: page.u; text: "Save"; display: true; fill: Look.SAND; post: page.signPost; width: 180 * page.u; height: page.signH; x: page.width - page.ui.margin - width; y: page.signY; onClicked: page.save() }
    Item {
        id: field
        x: page.ui.margin; y: page.ui.header + (page.roomy ? 60 : 6) * page.u; width: page.width - 2 * x; height: (page.roomy ? 180 : 116) * page.u
        Avatar { id: face; person: page.who || "p" + page.store.people.next; width: parent.height - 20 * page.u; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {     // the plate
            readonly property real line: Math.max(2, Math.round(5 * page.u))
            x: face.width + 20 * page.u; width: parent.width - x; height: parent.height; radius: 20 * page.u; color: "black"
            Rectangle { x: parent.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - 7 * page.u; radius: 20 * page.u - x; color: Look.SAND }
            Icon { name: "brush"; width: Math.min(parent.height * 0.62, 90 * page.u); x: parent.width - width - 16 * page.u; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -4 * page.u } }
        }
        Label {
            objectName: "typed"; u: page.u; size: page.roomy ? 92 : 60; display: true; text: page.typed || "Name"; color: page.typed ? "black" : Look.FADED; x: face.width + 46 * page.u; width: parent.width - x - Math.min(parent.height * 0.62, 90 * page.u) - 40 * page.u; height: parent.height - 7 * page.u
            Rectangle { x: page.typed ? Math.min(parent.contentWidth + 6 * page.u, parent.width) : -10 * page.u; width: Math.max(2, 5 * page.u); height: parent.height * 0.6; anchors.verticalCenter: parent.verticalCenter; color: "black" }     // a still cursor
        }
    }
    Label { objectName: "problem"; u: page.u; size: 34; text: page.problem; x: page.ui.margin; width: page.width - 2 * x; y: field.y + field.height; height: 76 * page.u }

    // Keys: rows as on a typewriter where ten fit beside each other, else the alphabet in fewer, wider columns.
    readonly property bool roomy: width >= 1100 * u && height >= 1300 * u
    readonly property real body: field.y + field.height + 80 * u
    readonly property real least: Math.max(56, 96 * u)
    readonly property real span: Math.min(width - 2 * ui.margin, (height - body) * 2.2)
    readonly property bool typewriter: span / 10 >= least
    readonly property var letters: more ? (typewriter ? ["1234567890", "ÄÖÜÅÆØÉÈÊ", "ÀÁÂÇÍÑÓÚ", "ßŁŞ&.'-"] : ["1234567890ÄÖÜÅÆØÉÈÀÇÑÓÚß&.'-"])
                                        : (typewriter ? ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"] : ["ABCDEFGHIJKLMNOPQRSTUVWXYZ"])
    readonly property int columns: typewriter ? 10 : Math.max(4, Math.floor((width - 2 * ui.margin) / least))
    readonly property real pitch: typewriter ? span / 10 : (width - 2 * ui.margin) / columns
    readonly property int rows: (typewriter ? letters.length : Math.ceil(letters[0].length / columns)) + 1
    readonly property real tall: Math.min(pitch * 0.92, 140 * u, (height - body - ui.margin * 0.6) / rows)
    readonly property var keys: {
        const out = []
        letters.forEach((row, r) => Array.from(row).forEach((c, i) => out.push(typewriter ? { c: c, x: (width - row.length * pitch) / 2 + i * pitch, y: r } : { c: c, x: ui.margin + i % columns * pitch, y: Math.floor(i / columns) })))
        return out
    }
    Repeater {
        model: page.keys
        Btn {
            required property var modelData
            readonly property string c: page.capital || modelData.c === "ß" ? modelData.c : modelData.c.toLowerCase()
            objectName: "key-" + modelData.c; u: page.u; size: 48; text: c; reach: 0; fill: Look.SAND
            x: modelData.x + 5 * page.u; y: page.body + modelData.y * page.tall + 5 * page.u; width: page.pitch - 10 * page.u; height: page.tall - 10 * page.u
            onClicked: page.key(c)
        }
    }
    Row {
        x: page.typewriter ? (page.width - page.span) / 2 + 5 * page.u : page.ui.margin + 5 * page.u; y: page.body + (page.rows - 1) * page.tall + 5 * page.u; spacing: 10 * page.u
        readonly property bool low: page.ui.corner > 0 && y + page.tall > page.height - page.ui.corner      // beside the resize handle
        readonly property real room: Math.min(page.typewriter ? page.span - 10 * page.u : page.width, page.width - x - Math.max(page.ui.margin + 5 * page.u, low ? page.ui.corner : 0)) - 3 * spacing
        Btn { objectName: "key-shift"; u: page.u; text: "Shift"; primary: page.capital; reach: 0; width: parent.room * 0.2; height: page.tall - 10 * page.u; onClicked: page.capital = !page.capital }
        Btn { objectName: "key-more"; u: page.u; fill: Look.SAND; text: page.more ? "abc" : "1 é"; reach: 0; width: parent.room * 0.2; height: page.tall - 10 * page.u; onClicked: page.more = !page.more }
        Btn { objectName: "key-space"; u: page.u; fill: Look.SAND; text: "Space"; reach: 0; width: parent.room * 0.34; height: page.tall - 10 * page.u; onClicked: page.key(" ") }
        Btn { objectName: "key-erase"; u: page.u; fill: Look.SAND; text: "Erase"; enabled: page.typed !== ""; reach: 0; width: parent.room * 0.26; height: page.tall - 10 * page.u; onClicked: page.erase() }
    }
}
