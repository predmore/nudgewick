import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// Playing one puzzle. Above the board what counts, below it one line that answers every touch, and the few buttons.
Page {
    id: page
    objectName: "play"
    property int tier
    property int level
    property var puzzle: null
    property var game: null
    property var hint: null             // { index, to }, until the next touch
    property bool asking: false         // whether to start over
    property bool won: false
    property string news: ""            // the answer to the last touch
    readonly property int moves: game ? Game.moves(game) : 0
    readonly property var table: { store.record; return store.table(tier, level) }
    readonly property var best: People.best(store.record, tier, level)
    signal help
    signal levels
    signal another(int level)

    title: Engine.tier(tier).name + " " + Look.thousands(level)
    titleEnd: helper.x - 20 * u

    Component.onCompleted: { store.opened(tier, level); shop.want(tier, level, begin) }
    function begin(p) {
        game = store.game(p); puzzle = p
        news = Game.moves(game) ? "Welcome back. You were " + Look.count(Game.moves(game), "move") + " in." : greeting()
        next()
    }
    function next() { const n = People.nextOpen(store.record, tier, level + 1); shop.prepare(tier, n.level) }
    function greeting() { return best ? "You have solved this one in " + best[0] + "." : "Bring Wick, the big red one, home to the pink rug." }

    // ---- touches
    function slide(index, to, why) {
        if (won) return
        shop.drop(); asking = false
        if (to < 0) { news = why; hint = null; return }
        game = Game.slide(game, index, to); hint = null; news = ""
        settle()
    }
    function settle() {
        if (!Game.solved(puzzle, game)) return store.saveGame(puzzle, game)
        const n = Game.stars(moves, puzzle.par, game.hints), record = best && !People.better([moves, n, game.hints], best) ? "" : best ? " A new best!" : ""
        store.finished(tier, level, moves, n, game.hints); store.saveGame(puzzle, null)
        won = true
        news = "Wick is home in " + Look.count(moves, "move") + (moves <= puzzle.par ? ". Nobody can do it in fewer!" : ". It can be done in " + puzzle.par + ".") + record
            + (game.hints && moves <= puzzle.par ? " Without hints it earns three stars." : "")
    }
    function tap(index) {
        if (hint && hint.index === index) return slide(index, hint.to, "")
        slide(index, Game.tapped(puzzle, game, index), "No room there. Free a space beside it first.")
    }
    function stroke(index, right, down) { slide(index, Game.stroked(puzzle, game, index, right, down), "It cannot go that way.") }
    function openingAt(cell) {
        if (hint && Game.cells(puzzle, puzzle.pieces[hint.index].kind, hint.to) & 1 << cell) return slide(hint.index, hint.to, "")
        const c = Game.called(puzzle, game, cell)
        slide(c ? c.index : -1, c ? c.to : -1, c ? "More than one block fits there. Tap the one to slide." : "No block can get there now.")
    }
    function step(back) { shop.drop(); asking = false; hint = null; game = back ? Game.undo(game) : Game.redo(game); news = ""; settle() }
    function restart() { shop.drop(); asking = false; hint = null; won = false; game = Game.fresh(puzzle); store.saveGame(puzzle, null); news = "Back at the start." }
    function forget() { game = Object.assign({}, game, { hints: 0 }); hint = null }      // for tools/preview.py
    function askHint() {
        if (hint) return slide(hint.index, hint.to, "")
        asking = false; news = "Thinking…"
        shop.run(new Engine.Solver(puzzle, Game.pieces(puzzle, game)), s => {
            if (!s.path || !s.path.length) { news = "No hint for this one."; return }
            game = Game.hinted(game); store.saveGame(puzzle, game)
            hint = s.path[0]; news = "Slide the marked block to the ring. " + (s.path.length === 1 ? "That is the last move!" : Look.count(s.path.length, "move") + " to go from here.")
        })
    }

    function press(button) {        // not in the button itself, which may be gone after the first change
        switch (button) {
        case "restart": shop.drop(); hint = null; asking = true; break
        case "cancel": asking = false; news = ""; break
        case "confirm": case "again": restart(); break
        case "hint": askHint(); break
        case "undo": step(true); break
        case "redo": step(false); break
        case "levels": levels(); break
        case "next": another(People.nextOpen(store.record, tier, level + 1).level)
        }
    }

    // ---- places: board and controls below each other, or side by side
    readonly property bool wide: ui.wide
    readonly property real side: wide ? Math.max(480 * u, width * 0.36) : 0
    readonly property rect field: wide ? Qt.rect(ui.margin, ui.header, width - side - 2 * ui.margin, height - ui.header - ui.margin * 0.7)
                                       : Qt.rect(ui.margin, ui.header + 176 * u, width - 2 * ui.margin, height - ui.header - 176 * u - 286 * u)
    readonly property real start: wide ? width - side : ui.margin
    readonly property real span: width - ui.margin - start

    Btn { id: helper; objectName: "help"; u: page.u; icon: "help"; width: 92 * page.u; x: page.width - page.ui.margin - width; y: (page.ui.header - height) / 2; onClicked: page.help() }

    Rectangle {
        id: facts
        objectName: "facts"
        x: page.start; y: page.ui.header; width: page.span; height: 150 * page.u; radius: 22 * page.u; color: "black"
        Rectangle { anchors { fill: parent; margins: Math.max(2, Math.round(4 * page.u)) } radius: 18 * page.u; color: page.won ? Look.YELLOW : "white" }
        Repeater {
            model: [{ what: "Moves", value: String(page.moves), name: "moves" }, { what: page.span < 640 * page.u ? "Fewest" : "Fewest possible", value: page.puzzle ? String(page.puzzle.par) : "", name: "par" },
                    { what: page.table.length ? "Best: " + page.table[0].name : "Best so far", value: page.table.length ? String(page.table[0].best[0]) : "–", name: "record" }]
            Item {
                required property int index
                required property var modelData
                x: index * page.span / 3; width: page.span / 3; height: parent.height
                Rectangle { visible: parent.index > 0; width: Math.max(1, Math.round(3 * page.u)); height: parent.height * 0.56; anchors.verticalCenter: parent.verticalCenter; color: "black" }
                Label { u: page.u; size: 28; text: modelData.what; horizontalAlignment: Text.AlignHCenter; x: 14 * page.u; width: parent.width - 2 * x; y: 16 * page.u; height: 36 * page.u }
                Label { objectName: modelData.name; u: page.u; size: 68; display: true; text: modelData.value; horizontalAlignment: Text.AlignHCenter; x: 14 * page.u; width: parent.width - 2 * x; y: 52 * page.u; height: 82 * page.u }
            }
        }
    }

    Board {
        id: board
        objectName: "board"
        readonly property var size: Engine.TIERS[page.tier - 1].boards[0]
        puzzle: page.puzzle; game: page.game; playing: page.puzzle !== null && !page.won; hint: page.hint
        columns: puzzle ? puzzle.columns : size[0]; rows: puzzle ? puzzle.rows : size[1]
        cell: Math.floor(Math.min(page.field.width / (columns + 0.17), page.field.height / (rows + 0.17), 330 * page.u))
        x: page.field.x + (page.field.width - width) / 2; y: page.field.y + (page.field.height - height) / 2
        onTapped: index => page.tap(index)
        onStroked: (index, right, down) => page.stroke(index, right, down)
        onOpening: cell => page.openingAt(cell)
        onStone: page.news = "That is a stone. Stones never move."
    }
    Label { visible: !page.puzzle; u: page.u; size: 40; text: "The neighbors are settling down…"; horizontalAlignment: Text.AlignHCenter; anchors.fill: board }

    Item {
        id: foot
        x: page.start; width: page.span; y: page.wide ? facts.y + facts.height + 30 * page.u : page.height - 270 * page.u; height: 260 * page.u
        readonly property real row: page.wide ? 230 * page.u : 128 * page.u
        readonly property real gap: 20 * page.u
        readonly property real end: page.ui.corner && !page.wide ? Math.max(0, page.ui.corner - page.ui.margin + 8) : 0       // before the resize handle
        readonly property int columns: page.wide ? 2 : 4
        readonly property real one: (width - end - (columns - 1) * gap) / columns

        Stars { id: stars; visible: page.won; n: page.won ? Game.stars(page.moves, page.puzzle.par, page.game.hints) : 0; size: (page.span < 800 * page.u ? 52 : 74) * page.u; y: (page.span < 800 * page.u ? 28 : 18) * page.u; x: page.wide ? (parent.width - width) / 2 : 0 }
        Label {
            objectName: "news"
            readonly property bool beside: stars.visible && !page.wide
            u: page.u; size: page.won ? 38 : 34; text: page.asking ? "Start this puzzle over?" : page.news
            x: beside ? stars.width + 34 * page.u : 0; width: parent.width - x; y: page.wide && page.won ? 100 * page.u : 8 * page.u; height: page.won && page.table.length > 1 && !page.wide ? 60 * page.u : 100 * page.u
            horizontalAlignment: beside ? Text.AlignLeft : Text.AlignHCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit
        }
        Label {     // everybody's best, once it is solved
            objectName: "table"
            visible: page.won && page.table.length > 1; u: page.u; size: 30
            text: page.table.slice(0, 5).map(p => p.name + " " + p.best[0]).join("   ·   ")
            x: page.wide ? 0 : stars.width + 34 * page.u; width: parent.width - x; y: page.wide ? 190 * page.u : 62 * page.u; height: 44 * page.u; horizontalAlignment: page.wide ? Text.AlignHCenter : Text.AlignLeft
        }

        Repeater {
            model: page.won ? [{ name: "again", icon: "restart", text: "Play again", span: 1 }, { name: "levels", icon: "", text: "All puzzles", span: 1 }, { name: "next", icon: "next", text: "Next puzzle", span: 2, primary: true }]
                 : page.asking ? [{ name: "confirm", icon: "restart", text: "Start over", span: 2 }, { name: "cancel", icon: "", text: "Keep playing", span: 2, primary: true }]
                 : [{ name: "restart", icon: "restart", text: "Start over", span: 1 }, { name: "hint", icon: "hint", text: page.hint ? "Do it" : "Hint", span: 1 }, { name: "undo", icon: "undo", text: "Undo", span: 1 }, { name: "redo", icon: "redo", text: "Redo", span: 1 }]
            Btn {
                required property int index
                required property var modelData
                readonly property int before: page.won ? index : page.asking ? index * 2 : index
                objectName: modelData.name; u: page.u; icon: modelData.icon; text: modelData.text; primary: modelData.primary === true
                x: before % foot.columns * (foot.one + foot.gap); y: foot.row + Math.floor(before / foot.columns) * (height + foot.gap); width: modelData.span * foot.one + (modelData.span - 1) * foot.gap
                enabled: page.puzzle !== null && (modelData.name === "undo" ? page.game.undo.length > 0 : modelData.name === "redo" ? page.game.redo.length > 0 : modelData.name === "restart" ? !Game.untouched(page.game) : modelData.name === "hint" ? !page.shop.busy : true)
                onClicked: page.press(modelData.name)
            }
        }
    }
}
