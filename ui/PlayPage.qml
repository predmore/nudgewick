import QtQuick
import "Engine.js" as Engine
import "Game.js" as Game
import "Look.js" as Look
import "People.js" as People

// Playing one puzzle, at night: the board is a house standing on the meadow, and the things to use stand in front of it or
// beside it. Words only while somebody learns: the blocks answer every touch with their faces, and a hint is a marked block
// and a ring. Once Wick is home: stars in the sky and a cheer.
Page {
    id: page
    objectName: "play"
    property int tier
    property int level
    property var puzzle: null
    property var game: null
    readonly property var hint: game && game.hint || null       // { index, to }, until the next move: it has been paid for
    property var kept: null             // the won game, when coming back from Help
    property int cross: -1              // the block that could not move, until the next touch
    property bool won: false
    readonly property int moves: game ? Game.moves(game) : 0
    readonly property int counted: won ? Game.counted(puzzle, game) : 0        // the moves that count for the stars
    readonly property int stars: won ? Game.stars(counted, puzzle.par, game.hints) : 0
    property bool tried: false          // a block was sent on, so nobody needs to be told
    readonly property bool further: game !== null && Game.further(puzzle, game)       // one more tap sends the block in hand farther
    readonly property bool learning: !won && People.sum(store.record, 0).solved === 0       // the first puzzle of all
    signal help
    signal levels
    signal another(int level)
    signal harder
    signal easier

    title: Engine.tier(tier).name + " " + Look.thousands(level)
    titleEnd: grid.x - 20 * u

    Component.onCompleted: { store.opened(tier, level); shop.want(tier, level, begin) }
    function begin(p) { game = kept || store.game(p); puzzle = p; won = kept !== null; next() }
    function next() { const n = People.nextOpen(store.record, tier, level + 1); shop.prepare(tier, n.level) }

    // ---- touches
    function slide(index, to) {
        if (won) return
        shop.drop()
        if (to < 0) { cross = index; return }
        if (further && index === Game.hand(game) && to === Game.tapped(puzzle, game, index)) tried = true
        game = Game.slide(game, index, to); cross = -1
        settle()
    }
    function settle() {
        if (!Game.solved(puzzle, game)) return store.saveGame(puzzle, game)
        won = true
        store.finished(puzzle, counted, stars, game.hints)
        const to = tier + (stars === 1 ? -1 : 1)         // where the sign beside Next leads, see `keys`
        if (to >= 1 && to <= Engine.TIERS.length) shop.prepare(to, People.ahead(store.record, store.games, to).level)
        next()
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
    function undo() {
        shop.drop(); cross = -1
        game = Game.undo(game); settle()
    }
    // Start over at once; Undo brings the game before back. A won game is not kept: it is done.
    function restart() { shop.drop(); cross = -1; game = won ? Game.fresh(puzzle) : Game.again(puzzle, game); won = false; store.saveGame(puzzle, game) }
    function walk(steps) {          // for tools/preview.py: `steps` moves along a shortest way home, all of it with 0, no hint taken
        shop.run(new Engine.Solver(puzzle, Game.pieces(puzzle, game)), s => (s.path || []).slice(0, steps || s.path.length).forEach(m => slide(m.index, m.to)))
    }
    function askHint() {
        if (hint) return slide(hint.index, hint.to)
        cross = -1
        shop.run(new Engine.Solver(puzzle, Game.pieces(puzzle, game)), s => {
            if (!s.path || !s.path.length) return
            game = Game.hinted(game, s.path[0]); store.saveGame(puzzle, game)
        })
    }

    function press(button) {        // not in the button itself, which may be gone after the first change
        switch (button) {
        case "restart": case "again": restart(); break
        case "hint": askHint(); break
        case "undo": undo(); break
        case "levels": levels(); break
        case "harder": harder(); break
        case "easier": easier(); break
        case "next": another(People.nextOpen(store.record, tier, level + 1).level)
        }
    }

    // ---- places. Upright, the meadow is deep and the things stand in it, below the house. Lying, the house stands on
    // the left and the things on the right, under a large moon, both on a narrow strip of meadow.
    readonly property bool wide: ui.wide
    readonly property real gap: 22 * u
    readonly property real end: ui.corner ? Math.max(0, ui.corner - ui.margin + 8) : 0      // before AppLoad's resize handle
    readonly property real low: height - Math.max(ui.margin * 0.5, 14 * u)                  // the foot of the things
    readonly property real tall: puzzle ? puzzle.rows : Engine.TIERS[tier - 1].boards[0][1]
    // Upright, the size of the things follows from the width alone; lying, from the column beside the house. Kept apart, so
    // that turning the window does not tie the two together.
    readonly property real upright: Math.min(220 * u, (width - 2 * ui.margin - end - 2 * gap) / 3.2, height * 0.1)
    readonly property real thing: wide ? Math.min(260 * u, (side - ui.margin - end - 2 * gap) / 3) : upright
    readonly property real thingH: thing + 36 * u
    readonly property real meadowTop: wide ? low - 56 * u - 24 * u : low - upright - 36 * u - 30 * u
    readonly property real thingY: wide ? meadowTop + 20 * u - thing : low - thingH
    readonly property real side: wide ? Math.max(3 * 120 * u + 2 * gap + ui.margin + end, width - Math.min(330 * u, (meadowTop - ui.header - 14 * u) / (tall + 1.02)) * ((puzzle ? puzzle.columns : 4) + 0.61) - 2.5 * ui.margin) : 0
    readonly property real start: wide ? width - side : ui.margin                            // where things and words begin
    readonly property real span: width - ui.margin - start - (wide ? end : 0)
    readonly property real teachH: (wide ? 190 : 84) * u
    readonly property real above: wide ? ui.header + moonSize + 20 * u : ui.header + 10 * u          // where words and the cheer begin
    // Upright, the house where it stands while playing, and the sky left above its roof.
    readonly property rect playField: Qt.rect(ui.margin, above + (learning ? teachH : 0), width - 2 * ui.margin, meadowTop - above - (learning ? teachH : 0))
    readonly property real playCell: Math.floor(Math.min(playField.width / ((puzzle ? puzzle.columns : 4) + 0.61), playField.height / (tall + 1.02), 330 * u))
    readonly property real skyRoom: playField.height - playCell * (tall + 1.02)
    readonly property bool keepSize: skyRoom >= 260 * u                      // the cheer fits in the sky: the house keeps its size
    // The cheer of a won puzzle: stars, and the word below them.
    readonly property real star: Math.min(190 * u, span / 3.6, height * 0.09, keepSize && !wide ? (skyRoom - 40 * u) * 0.55 / 1.18 : 1e9)
    readonly property real wordH: Math.min(112 * u, height * 0.075, keepSize && !wide ? (skyRoom - 40 * u) * 0.4 : 1e9)
    readonly property real cheerH: star * 1.18 + 16 * u + wordH
    readonly property rect field: wide ? Qt.rect(ui.margin, ui.header + 14 * u, width - side - 1.5 * ui.margin, meadowTop - ui.header - 14 * u)
                                 : won && !keepSize ? Qt.rect(ui.margin, above + cheerH + 16 * u, width - 2 * ui.margin, meadowTop - above - cheerH - 16 * u) : playField
    moonSize: wide ? Math.min(220 * u, span * 0.42, (thingY - ui.header) * 0.36) : Math.min(150 * u, ui.header * 1.05, titleEnd - titleRight - 50 * u)
    festive: stars === 3
    ground: meadowTop
    moonX: wide ? start + (span - moonSize) / 2 : titleEnd - moonSize - 24 * u
    moonY: wide ? ui.header + 6 * u : 8 * u
    clear: [Qt.rect(board.x - board.eaves, board.y - board.roofH, board.width + 2 * board.eaves, board.height + board.roofH), Qt.rect(start, thingY, span, low - thingY)]
           .concat(teach.visible ? [Qt.rect(teach.x, teach.y, teach.width, teach.height)] : []).concat(won ? [Qt.rect(cheer.x, cheer.y, cheer.width, cheer.height)] : [])

    // The things of the moment, with their places: a thing is a picture with its word, a sign a plank on a post.
    readonly property var keys: {
        const base = thingY + thing                 // where things stand
        const at = (o, x) => Object.assign({ x: x, y: thingY }, o)
        const sign = (o, x, w, y) => Object.assign({ sign: true, x: x, y: y, w: w, h: 84 * u, post: base - y - 84 * u }, o)
        const restart = { name: "restart", icon: "broom", text: "Start over" }, undo = { name: "undo", icon: "steps", text: "Undo" }, hint = { name: "hint", icon: "lantern", text: "Hint" }
        // After one star the way leads down to an easier difficulty, after two or three up to a harder one; a sign shows the
        // roof of where it leads. Where there is none, only onward.
        const down = stars === 1, to = tier + (down ? -1 : 1)
        const other = to >= 1 && to <= Engine.TIERS.length ? { name: down ? "easier" : "harder", icon: "gable-" + Look.tier(to).slice(1), text: down ? "Easier" : "Harder", point: down ? -1 : 1 } : null
        const onward = { name: "next", text: "Next", primary: true, display: true, point: 1 }
        const again = { name: "again", icon: "broom", text: "Again" }
        const room = span - (wide ? 0 : end), slot = (room - 2 * gap) / 3
        const one = i => start + i * (slot + gap)                          // the left of the slot i of three
        if (won && !wide) {
            const w = (room - slot - 2 * gap) / 2, alone = Math.min(room - slot - gap, 440 * u)
            return [at(again, one(0))].concat(other ? [sign(other, one(0) + slot + gap, w, thingY + 20 * u), sign(onward, one(0) + slot + 2 * gap + w, w, thingY + 20 * u)]
                                                    : [sign(onward, start + room - alone, alone, thingY + 20 * u)])
        }
        if (won) {      // lying: one post with two signs, onward above, the other way below
            const w = Math.min(room - slot - gap, 460 * u), top = thingY - 84 * u - 4 * u
            return [at(again, one(0)), sign(onward, one(1), w, top)].concat(other ? [sign(other, one(1), w, top + 84 * u + 24 * u)] : [])     // the lower in front of the post
        }
        // Hint is never where a resting right hand lies; Start over is, and it asks first.
        const order = wide ? [hint, undo, restart] : [restart, hint, undo]
        return order.map((o, i) => at(o, one(i)))
    }

    Btn { id: helper; objectName: "help"; u: page.u; icon: "help"; width: 92 * page.u; height: page.signH; x: page.width - page.ui.margin - width; y: page.signY; hang: y; onClicked: page.help() }
    Btn { id: grid; objectName: "levels"; u: page.u; icon: "street"; width: 104 * page.u; height: page.signH; x: helper.x - width - 20 * page.u; y: helper.y; hang: y; onClicked: page.press("levels") }

    Meadow { u: page.u; width: page.width; height: page.height; edge: page.meadowTop; keep: [[board.x - board.eaves, board.x + board.width + board.eaves]].concat(page.wide ? [[page.start, page.width]] : []) }
    Board {
        id: board
        objectName: "board"
        readonly property var size: Engine.TIERS[page.tier - 1].boards[0]
        puzzle: page.puzzle; game: page.game; playing: page.puzzle !== null && !page.won; hint: page.hint; cross: page.cross
        roof: true; tier: page.tier; cheer: page.stars === 3
        columns: puzzle ? puzzle.columns : size[0]; rows: puzzle ? puzzle.rows : size[1]
        cell: Math.floor(Math.min(page.field.width / (columns + 0.61), page.field.height / (rows + 1.02), 330 * page.u))
        x: page.field.x + (page.field.width - width) / 2; y: page.meadowTop - height + rim
        onTapped: index => page.tap(index)
        onSwiped: (index, right, down) => page.swipe(index, right, down)
        onOpening: cell => page.openingAt(cell)
        onStone: page.slide(-1, -1)
    }
    Label { visible: !page.puzzle; u: page.u; size: 40; text: "The neighbors are settling down…"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; anchors.fill: board; anchors.margins: board.rim * 3 }

    // Words for the first puzzle only: what to do, then what for.
    Label {
        id: teach
        objectName: "teach"
        visible: page.learning && page.puzzle !== null; u: page.u; size: 42; display: true; color: "white"
        text: page.moves === 0 ? "Tap blocks aside and bring Wick to the pink bed" : page.further && !page.tried && !page.hint && page.cross < 0 ? "Tap it again to go farther" : "Bring Wick to the pink bed"
        x: page.start; width: page.span - (page.wide ? 0 : page.end); y: page.above; height: page.teachH
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: page.wide ? Text.AlignTop : Text.AlignVCenter
        wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; lineHeight: 1.1
    }

    Item {
        id: cheer
        objectName: "cheer"
        visible: page.won
        x: page.wide ? page.start : page.ui.margin; width: page.wide ? page.span : page.width - 2 * x; height: page.cheerH
        y: page.above + (page.keepSize && !page.wide ? Math.max(0, (page.skyRoom - page.cheerH) / 2) : 0)      // in the sky over the roof
        Stars { objectName: "stars"; n: page.stars; dark: true; arc: true; size: page.star; spacing: page.star * 0.1; anchors.horizontalCenter: parent.horizontalCenter }
        // A perfect one is said in the stars' yellow, the others in white on the night.
        Label {
            id: word
            objectName: "headline"; u: page.u; size: page.wordH / page.u * 0.9; display: true; color: page.stars === 3 ? Look.YELLOW : "white"
            text: ["", "Wick is home!", "Well done!", "Perfect!"][page.stars]
            x: 30 * page.u; width: parent.width - 2 * x; y: page.star * 1.18 + 14 * page.u; height: page.wordH; horizontalAlignment: Text.AlignHCenter
        }
    }

    Repeater {
        model: page.keys
        Item {
            id: key
            required property var modelData
            readonly property bool usable: page.puzzle !== null && (modelData.name === "undo" ? page.game.undo.length > 0 || !!page.game.before : modelData.name === "restart" ? !Game.untouched(page.game) : modelData.name === "hint" ? !page.shop.busy : true)
            Thing {
                visible: !key.modelData.sign && (key.usable || key.modelData.name === "hint"); objectName: key.modelData.sign ? "" : key.modelData.name; u: page.u; picture: page.thing; room: (page.span - (page.wide ? 0 : page.end) - 2 * page.gap) / 3; enabled: key.usable
                icon: key.modelData.icon || ""; text: key.modelData.text; x: key.modelData.x + (page.span - (page.wide ? 0 : page.end) - 2 * page.gap) / 6 - width / 2; y: key.modelData.y
                onClicked: page.press(key.modelData.name)
            }
            Btn {
                visible: !!key.modelData.sign; objectName: key.modelData.sign ? key.modelData.name : ""; u: page.u; size: 40; enabled: key.usable
                icon: key.modelData.icon || ""; text: key.modelData.text; primary: key.modelData.primary === true; display: key.modelData.display === true; point: key.modelData.point || 0; post: key.modelData.post || 0
                x: key.modelData.x; y: key.modelData.y; width: key.modelData.w || 0; height: key.modelData.h || 0
                onClicked: page.press(key.modelData.name)
            }
        }
    }
}
