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

    Btn { id: saver; objectName: "save"; u: page.u; text: "Done"; display: true; primary: true; width: 180 * page.u; height: page.signH; x: page.width - page.ui.margin - width; y: page.signY; hang: y; onClicked: page.save() }
    Label { objectName: "problem"; u: page.u; size: 34; color: Look.YELLOW; text: page.problem; horizontalAlignment: Text.AlignHCenter; x: page.ui.margin; width: page.width - 2 * x; y: page.ui.header; height: 60 * page.u }

    // The person's own house on the meadow: a roof in their color, their face in the lit window, the name on its plate.
    Meadow { u: page.u; width: page.width; height: page.height; edge: field.y + field.height; keep: [[field.x - 60 * page.u, field.x + field.width + 60 * page.u]] }
    Item {
        id: field
        readonly property string person: page.who || "p" + page.store.people.next
        readonly property real pitch: page.cramped ? 0 : 0.56     // the roof, as on every person's house; none where there is no room
        readonly property real roofH: width * pitch
        readonly property real room: page.height - y - page.keysH - 30 * page.u      // above the keys
        readonly property real front: Math.min(width * 0.42, Math.max(width * 0.3, room - roofH))       // taller where there is room, the window and plate in its middle
        readonly property real line: Math.max(2, Math.round(5 * page.u), pitch > 0 ? Math.round(width * 0.012) : 0)
        // As large as the room above the keys allows: the keys need about four rows of their own size.
        width: Math.min((page.width - 2 * page.ui.margin) / 1.2, (page.height - field.y - page.keysH - 30 * page.u) / (pitch + 0.3)); x: (page.width - width) / 2; y: page.ui.header + (page.cramped ? 0 : 60 * page.u); height: roofH + front
        Image {
            visible: field.pitch > 0; source: "icons/gable-thin-" + Look.person(field.person).slice(1) + ".png"; width: field.width * 1.2; height: field.width * 0.62; x: -field.width * 0.1; y: 0      // in its true proportions
            sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
        }
        Rectangle {
            y: field.roofH - 3 * page.u; width: parent.width; height: field.front + 3 * page.u; radius: 34 * page.u; color: "white"
            Rectangle { x: 3 * page.u; y: x; width: parent.width - 2 * x; height: parent.height - x; radius: 32 * page.u; color: "black"
                Rectangle { x: field.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x; radius: 32 * page.u - x; color: "white" } }
        }
        Rectangle {     // the window, lit, with the owner looking out
            id: pane
            x: field.width * 0.04; y: field.roofH + (field.front - width) / 2; width: field.width * 0.22; height: width; radius: width * 0.14; color: "black"
            Rectangle { anchors { fill: parent; margins: field.line } radius: parent.radius * 0.7; color: Look.YELLOW }
            Avatar { id: face; person: field.person; width: parent.width * 0.72; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: field.line }
        }
        Rectangle {     // the plate the name is painted on
            x: pane.x + pane.width + field.width * 0.03; y: field.roofH + (field.front - height) / 2; width: field.width - x - field.width * 0.04; height: field.width * 0.18; radius: 30 * page.u; color: "black"
            Rectangle { x: field.line; y: x; width: parent.width - 2 * x; height: parent.height - 2 * x - 7 * page.u; radius: parent.radius - x; color: Look.SAND }
            Icon { name: "brush"; width: Math.min(parent.height * 0.62, 90 * page.u); x: parent.width - width - 16 * page.u; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -4 * page.u } }
            Label {
                objectName: "typed"; u: page.u; size: page.roomy ? 92 : 60; display: true; text: page.typed || "Name"; color: page.typed ? "black" : Look.FADED
                x: field.line + 26 * page.u; width: parent.width - x - Math.min(parent.height * 0.62, 90 * page.u) - 30 * page.u; height: parent.height - 7 * page.u
                Rectangle { x: page.typed ? Math.min(parent.contentWidth + 6 * page.u, parent.width) : -10 * page.u; width: Math.max(2, 5 * page.u); height: parent.height * 0.6; anchors.verticalCenter: parent.verticalCenter; color: "black" }     // a still cursor
            }
        }
    }
    ground: field.y + field.height
    clear: [Qt.rect(field.x - field.width * 0.12, field.y, field.width * 1.24, field.height), Qt.rect(0, ui.header, width, 60 * u)]

    // Keys: rows as on a typewriter where ten fit beside each other, else the alphabet in fewer, wider columns.
    readonly property bool roomy: width >= 1100 * u && height >= 1300 * u
    readonly property real body: Math.max(field.y + field.height + 30 * u, height - ui.margin * 0.6 - rows * tall)      // the keys lie on the meadow, at its foot
    // The room the keys take: four rows as on a typewriter where ten fit across, else six rows of the alphabet.
    readonly property real keysH: ((width - 2 * ui.margin) / 10 >= least ? 4 * Math.min((width - 2 * ui.margin) / 10 * 1.15, 190 * u) : 5 * least) + ui.margin * 0.6 + 10 * u
    readonly property bool cramped: height < 1000 * u                 // a small window: no roof, keys a little narrower
    readonly property real least: Math.max(cramped ? 48 : 56, 96 * u)
    readonly property real span: Math.min(width - 2 * ui.margin, (height - field.y - field.height - 30 * u) * 2.2)
    readonly property bool typewriter: span / 10 >= least
    readonly property var letters: more ? (typewriter ? ["1234567890", "ÄÖÜÅÆØÉÈÊ", "ÀÁÂÇÍÑÓÚ", "ßŁŞ&.'-"] : ["1234567890ÄÖÜÅÆØÉÈÀÇÑÓÚß&.'-"])
                                        : (typewriter ? ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"] : ["ABCDEFGHIJKLMNOPQRSTUVWXYZ"])
    readonly property int columns: typewriter ? 10 : Math.max(4, Math.floor((width - 2 * ui.margin) / least))
    readonly property real pitch: typewriter ? span / 10 : (width - 2 * ui.margin) / columns
    readonly property int rows: (typewriter ? letters.length : Math.ceil(letters[0].length / columns)) + 1
    readonly property real tall: Math.min(pitch * (typewriter ? 1.15 : 1), 190 * u, (height - field.y - field.height - 30 * u - ui.margin * 0.6) / rows)
    readonly property var keys: {
        const out = []
        letters.forEach((row, r) => Array.from(row).forEach((c, i) => out.push(typewriter ? { c: c, x: (width - row.length * pitch) / 2 + i * pitch, y: r, n: out.length } : { c: c, x: ui.margin + i % columns * pitch, y: Math.floor(i / columns), n: out.length })))
        return out
    }
    Repeater {
        model: page.keys
        Btn {
            required property var modelData
            readonly property string c: page.capital || modelData.c === "ß" ? modelData.c : modelData.c.toLowerCase()
            // toy blocks in the colors of the village's name
            objectName: "key-" + modelData.c; u: page.u; size: 48; display: true; text: c; reach: 0; fill: [Look.MINT, Look.YELLOW, Look.SKY, Look.ORANGE, Look.RED][modelData.n % 5]; light: modelData.n % 5 === 4
            x: modelData.x + 5 * page.u; y: page.body + modelData.y * page.tall + 5 * page.u; width: page.pitch - 10 * page.u; height: page.tall - 10 * page.u
            onClicked: page.key(c)
        }
    }
    Row {
        x: page.typewriter ? (page.width - page.span) / 2 + 5 * page.u : page.ui.margin + 5 * page.u; y: page.body + (page.rows - 1) * page.tall + 5 * page.u; spacing: 10 * page.u
        readonly property bool low: page.ui.corner > 0 && y + page.tall > page.height - page.ui.corner      // beside the resize handle
        readonly property real room: Math.min(page.typewriter ? page.span - 10 * page.u : page.width, page.width - x - Math.max(page.ui.margin + 5 * page.u, low ? page.ui.corner : 0)) - 3 * spacing
        Btn { objectName: "key-shift"; u: page.u; text: "Shift"; fill: page.capital ? "white" : Look.SAND; reach: 0; width: parent.room * 0.2; height: page.tall - 10 * page.u; onClicked: page.capital = !page.capital }
        Btn { objectName: "key-more"; u: page.u; fill: Look.SAND; text: page.more ? "abc" : "1 é"; reach: 0; width: parent.room * 0.2; height: page.tall - 10 * page.u; onClicked: page.more = !page.more }
        Btn { objectName: "key-space"; u: page.u; fill: Look.SAND; text: "Space"; reach: 0; width: parent.room * 0.34; height: page.tall - 10 * page.u; onClicked: page.key(" ") }
        Btn { objectName: "key-erase"; u: page.u; fill: Look.SAND; text: "Erase"; enabled: page.typed !== ""; reach: 0; width: parent.room * 0.26; height: page.tall - 10 * page.u; onClicked: page.erase() }
    }
}
