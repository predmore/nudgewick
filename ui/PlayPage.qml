import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// Playing one puzzle. The board takes the room; below it only big buttons. Words only while somebody learns: the blocks
// answer every touch with their faces, and a hint is a marked block and a ring. Once Wick is home: stars and a cheer.
Page {
    id: page
    objectName: "play"
    property int tier
    property int level
    property var puzzle: null
    property var game: null
    property var hint: null             // { index, to }, until the next move
    property int cross: -1              // the block that could not move, until the next touch
    property bool asking: false         // whether to start over
    property bool won: false
    readonly property int moves: game ? Game.moves(game) : 0
    readonly property int stars: won ? Game.stars(moves, puzzle.par, game.hints) : 0
    readonly property bool learning: !won && People.sum(store.record, 0).solved === 0       // the first puzzle of all
    signal help
    signal levels
    signal another(int level)
    signal harder

    title: Engine.tier(tier).name + " " + Look.thousands(level)
    titleEnd: grid.x - 20 * u

    Component.onCompleted: { store.opened(tier, level); shop.want(tier, level, begin) }
    function begin(p) { game = store.game(p); puzzle = p; next() }
    function next() { const n = People.nextOpen(store.record, tier, level + 1); shop.prepare(tier, n.level) }

    // ---- touches
    function slide(index, to) {
        if (won) return
        shop.drop(); asking = false
        if (to < 0) { cross = index; return }       // a hint stays until the next move: it has been paid for
        game = Game.slide(game, index, to); hint = null; cross = -1
        settle()
    }
    function settle() {
        if (!Game.solved(puzzle, game)) return store.saveGame(puzzle, game)
        store.finished(tier, level, moves, Game.stars(moves, puzzle.par, game.hints), game.hints); store.saveGame(puzzle, null)
        won = true
    }
    function tap(index) {
        if (hint && hint.index === index) return slide(index, hint.to)
        slide(index, Game.tapped(puzzle, game, index))
    }
    function swipe(index, right, down) { slide(index, Game.stroked(puzzle, game, index, right, down)) }
    function openingAt(cell) {
        if (hint && Game.cells(puzzle, puzzle.pieces[hint.index].kind, hint.to) & 1 << cell) return slide(hint.index, hint.to)
        const c = Game.called(puzzle, game, cell)        // none, or several: nothing happens
        if (c && c.index >= 0) slide(c.index, c.to); else slide(-1, -1)
    }
    function undo() { shop.drop(); asking = false; hint = null; cross = -1; game = Game.undo(game); settle() }
    function restart() { shop.drop(); asking = false; hint = null; cross = -1; won = false; game = Game.fresh(puzzle); store.saveGame(puzzle, null) }
    function forget() { game = Object.assign({}, game, { hints: 0 }); hint = null }      // for tools/preview.py
    function askHint() {
        if (hint) return slide(hint.index, hint.to)
        asking = false; cross = -1
        shop.run(new Engine.Solver(puzzle, Game.pieces(puzzle, game)), s => {
            if (!s.path || !s.path.length) return
            game = Game.hinted(game); store.saveGame(puzzle, game)
            hint = s.path[0]
        })
    }

    function press(button) {        // not in the button itself, which may be gone after the first change
        switch (button) {
        case "restart": shop.drop(); cross = -1; asking = true; break
        case "cancel": asking = false; break
        case "confirm": case "again": restart(); break
        case "hint": askHint(); break
        case "undo": undo(); break
        case "levels": levels(); break
        case "harder": harder(); break
        case "next": another(People.nextOpen(store.record, tier, level + 1).level)
        }
    }

    // ---- places: the house with the things below it, or beside it. Things stand on the ground; signs on posts.
    readonly property bool wide: ui.wide
    readonly property real bar: (wide ? 150 : 176) * u                // a thing: its picture and its word
    readonly property real gap: 22 * u
    readonly property real side: wide ? Math.max(420 * u, width * 0.3) : 0
    readonly property real start: wide ? width - side : ui.margin                     // where things and words begin
    readonly property real span: width - ui.margin - start
    readonly property real ground: height - Math.max(ui.margin * 0.7, wide ? ui.corner : 0)
    readonly property real end: ui.corner && !wide ? Math.max(0, ui.corner - ui.margin + 8) : 0       // before AppLoad's resize handle
    readonly property real footY: ground - bar
    readonly property real one: Math.min(wide ? span : (span - end - 2 * gap) / 3, 270 * u)       // the width of a thing
    // The cheer of a won puzzle, in the night sky: stars, and the word below them. Lying, it has a night of its own over
    // the column of things, and the house keeps its size.
    readonly property real star: Math.min(130 * u, span / 3.4, height * 0.085)
    readonly property real wordH: Math.min(112 * u, height * 0.075)
    readonly property real cheerH: star + 16 * u + wordH
    readonly property real teachH: (wide ? 190 : 84) * u
    skyHeight: ui.header + (won && !wide ? cheerH + 16 * u : 0)
    Rectangle { visible: page.won && page.wide; color: "black"; x: page.start - page.ui.margin * 0.5; width: page.width - x; y: page.ui.header - 1; height: page.cheerH + 30 * page.u }
    readonly property rect field: wide ? Qt.rect(ui.margin, skyHeight + 14 * u, width - side - 1.5 * ui.margin, ground - skyHeight - 14 * u)
                                       : Qt.rect(ui.margin, skyHeight + 14 * u, width - 2 * ui.margin, footY - 40 * u - (learning ? teachH : 0) - skyHeight - 14 * u)

    // The things of the moment, with their places: a row below the house, or a column beside it.
    readonly property var keys: {
        const sign = (o, x, w) => Object.assign({ x: x, y: wide ? o.y : footY, w: w, h: bar * 0.62, post: bar * 0.38 }, o)
        const thing = (o, x, y) => Object.assign({ x: x, y: y, w: one, h: bar, stack: true }, o)
        const restart = { name: "restart", icon: "broom", text: "Start over" }, undo = { name: "undo", icon: "steps", text: "Undo" }, hint = { name: "hint", icon: "lantern", text: "Hint" }
        // The answer that keeps the game lies where "Start over" was, so a second tap does no harm.
        const keep = { name: "cancel", text: "Keep playing", primary: true, display: true }, sweep = { name: "confirm", icon: "broom", text: "Start over" }
        const harder = { name: "harder", icon: "hill", text: "Harder", fill: Look.SAND, point: 1 }, onward = { name: "next", text: "Next", primary: true, display: true, point: 1 }
        const again = { name: "again", icon: "broom", text: "Again" }
        const last = tier >= Engine.TIERS.length
        if (!wide) {
            const right = start + span - end - one, middle = start + (span - end - one) / 2
            if (won) {
                const room = span - end - one - gap, w = last ? room : (room - gap) * 0.45
                // Where a sign is too narrow for its word, the hill says it alone.
                const up = Object.assign({}, harder, w < 220 * u ? { text: "" } : {})
                return [thing(again, start, footY)].concat(last ? [] : [sign(up, start + one + gap, w)]).concat([sign(onward, start + span - end - (last ? room : room - w - gap), last ? room : room - w - gap)])
            }
            if (asking) { const half = (span - end - gap) / 2; return [Object.assign(thing(keep, start, footY), { w: half }), Object.assign(thing(sweep, start + half + gap, footY), { w: half })] }
            return [thing(restart, start, footY), thing(undo, middle, footY), thing(hint, right, footY)]
        }
        const x = start + (span - one) / 2
        if (won) {      // below the night of the cheer: onward first, then up the hill, and again at the foot
            const top = ui.header + cheerH + 30 * u + gap, step = Math.min(bar + gap, (footY - top) / (last ? 1 : 2))
            return [sign(Object.assign({ y: top }, onward), start, span)].concat(last ? [] : [sign(Object.assign({ y: top + step }, harder), start, span)]).concat([thing(again, x, footY)])
        }
        if (asking) return [thing(sweep, x, footY - bar - 2 * gap), thing(keep, x, footY)]
        return [thing(undo, x, footY - 2 * bar - 3 * gap), thing(hint, x, footY - bar - 2 * gap), thing(restart, x, footY)]
    }

    Btn { id: helper; objectName: "help"; u: page.u; icon: "help"; fill: Look.SAND; post: page.signPost; width: 92 * page.u; height: page.signH; x: page.width - page.ui.margin - width; y: page.signY; onClicked: page.help() }
    Btn { id: grid; objectName: "levels"; u: page.u; icon: "grid"; fill: Look.SAND; post: page.signPost; width: 92 * page.u; height: page.signH; x: helper.x - width - 20 * page.u; y: helper.y; onClicked: page.press("levels") }

    Rectangle {         // the street the house stands on
        color: "black"; height: Math.max(3, Math.round(8 * page.u)); width: page.wide ? page.start - page.ui.margin * 0.5 : page.width
        y: board.y + board.height - height
    }
    Board {
        id: board
        objectName: "board"
        readonly property var size: Engine.TIERS[page.tier - 1].boards[0]
        puzzle: page.puzzle; game: page.game; playing: page.puzzle !== null && !page.won; hint: page.hint; cross: page.cross
        roof: true; tier: page.tier
        columns: puzzle ? puzzle.columns : size[0]; rows: puzzle ? puzzle.rows : size[1]
        cell: Math.floor(Math.min(page.field.width / (columns + 0.61), page.field.height / (rows + 1.02), 330 * page.u))
        x: page.field.x + (page.field.width - width) / 2; y: page.field.y + roofH + (page.field.height - height - roofH) / 2
        onTapped: index => page.tap(index)
        onSwiped: (index, right, down) => page.swipe(index, right, down)
        onOpening: cell => page.openingAt(cell)
        onStone: page.slide(-1, -1)
    }
    Label { visible: !page.puzzle; u: page.u; size: 40; text: "The neighbors are settling down…"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; anchors.fill: board; anchors.margins: board.rim * 3 }

    // Words for the first puzzle only: what to do, then what for.
    Label {
        objectName: "teach"
        visible: page.learning && page.puzzle !== null; u: page.u; size: 42; display: true
        text: page.moves === 0 ? "Tap a block to slide it" : "Bring Wick to the pink rug"
        x: page.start; width: page.span - (page.wide ? 0 : page.end); y: page.wide ? page.skyHeight + 20 * page.u : page.footY - 30 * page.u - height; height: page.teachH
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: page.wide ? Text.AlignTop : Text.AlignVCenter
        wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; lineHeight: 1.1
    }

    Item {
        id: cheer
        objectName: "cheer"
        visible: page.won
        x: page.wide ? page.start : page.ui.margin; width: page.wide ? page.span : page.width - 2 * x; y: page.ui.header + (page.wide ? 14 * page.u : 0); height: page.cheerH
        Stars { objectName: "stars"; n: page.stars; dark: true; size: page.star; spacing: page.star * 0.1; anchors.horizontalCenter: parent.horizontalCenter }
        // A perfect one is said on yellow, like a sticker; the others in white on the night.
        Rectangle {
            visible: page.stars === 3
            width: Math.min(parent.width, word.contentWidth + 70 * page.u); height: page.wordH * 1.04; y: word.y + (word.height - height) / 2; anchors.horizontalCenter: parent.horizontalCenter
            radius: 26 * page.u; color: Look.YELLOW
        }
        Label {
            id: word
            objectName: "headline"; u: page.u; size: page.wordH / page.u * 0.8; display: true; color: page.stars === 3 ? "black" : "white"
            text: ["", "Wick is home!", "Well done!", "Perfect!"][page.stars]
            x: 30 * page.u; width: parent.width - 2 * x; y: page.star + 14 * page.u; height: page.wordH; horizontalAlignment: Text.AlignHCenter
        }
    }

    Repeater {
        model: page.keys
        Btn {
            required property var modelData
            objectName: modelData.name; u: page.u; size: modelData.stack ? 34 : 44; icon: modelData.icon || ""; text: modelData.text; primary: modelData.primary === true
            display: modelData.display === true; fill: modelData.fill || "white"; point: modelData.point || 0; post: modelData.post || 0; stack: modelData.stack === true && !modelData.primary
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            enabled: page.puzzle !== null && (modelData.name === "undo" ? page.game.undo.length > 0 : modelData.name === "restart" ? !Game.untouched(page.game) : modelData.name === "hint" ? !page.shop.busy : true)
            onClicked: page.press(modelData.name)
        }
    }
}
