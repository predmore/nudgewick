.pragma library
.import "Engine.js" as Engine
// The rules of play, without any screen or file. States are plain values and are never changed in place:
//   { at: [where each block stands], undo: [step], redo: [step], hints: number of hints taken }
// The blocks are those of the puzzle, in its order. A step is [index of the block, from, to].
// As long as the same block is slid, it is one move, however often it is touched.

function fresh(puzzle) { return { at: puzzle.pieces.map(function (p) { return p.at }), undo: [], redo: [], hints: 0 } }
function pieces(puzzle, state) { return puzzle.pieces.map(function (p, i) { return { kind: p.kind, at: state.at[i] } }) }
function moves(state) { return state.undo.length }
function untouched(state) { return state.undo.length === 0 && state.redo.length === 0 && state.hints === 0 }
function wick(puzzle) { return puzzle.pieces.findIndex(function (p) { return p.kind === Engine.BIG }) }
function solved(puzzle, state) { return state.at[wick(puzzle)] === puzzle.home }
function grid(puzzle) { return Engine.board(puzzle.columns, puzzle.rows) }
function cells(puzzle, kind, at) { return grid(puzzle).cover[kind * 32 + at] }
function reach(puzzle, state, index) { return Engine.reach(grid(puzzle), pieces(puzzle, state), puzzle.stones, index) }

// The block on a cell, or -1.
function blockOn(puzzle, state, cell) {
    return puzzle.pieces.findIndex(function (p, i) { return (cells(puzzle, p.kind, state.at[i]) & 1 << cell) !== 0 })
}
// The block that was slid last, or -1.
function hand(state) { return state.undo.length ? state.undo[state.undo.length - 1][0] : -1 }

function placed(state, index, to, undo, redo) {
    var at = state.at.slice(); at[index] = to
    return { at: at, undo: undo, redo: redo, hints: state.hints }
}
function slide(state, index, to) {
    var from = state.at[index], undo = state.undo
    if (to === from) return state
    if (hand(state) === index) { from = undo[undo.length - 1][1]; undo = undo.slice(0, -1) }
    return placed(state, index, to, from === to ? undo : undo.concat([[index, from, to]]), [])
}
function undo(state) {
    if (!state.undo.length) return state
    var s = state.undo[state.undo.length - 1]
    return placed(state, s[0], s[1], state.undo.slice(0, -1), state.redo.concat([s]))
}
function redo(state) {
    if (!state.redo.length) return state
    var s = state.redo[state.redo.length - 1]
    return placed(state, s[0], s[2], state.undo.concat([s]), state.redo.slice(0, -1))
}
function hinted(state) { return { at: state.at, undo: state.undo, redo: state.redo, hints: state.hints + 1 } }

// ---- What a touch means. Each answers where the block goes, or -1.
// A tap on a block: the next place it can go to. Tapping on takes it through all of them and at last back to where it was.
function tapped(puzzle, state, index) {
    var last = state.undo[state.undo.length - 1], again = last && last[0] === index
    var start = again ? placed(state, index, last[1], [], []) : state
    var round = [start.at[index]].concat(reach(puzzle, start, index))
    return round.length < 2 ? -1 : round[(round.indexOf(state.at[index]) + 1) % round.length]
}
// A stroke over a block, in cells to the right and down: the place nearest to where the stroke ends, in its direction.
function stroked(puzzle, state, index, right, down) {
    var columns = puzzle.columns, at = state.at[index], best = -1, least = Infinity
    reach(puzzle, state, index).forEach(function (to) {
        var x = to % columns - at % columns, y = Math.floor(to / columns) - Math.floor(at / columns)
        var off = (x - right) * (x - right) + (y - down) * (y - down)
        if (x * right + y * down > 0 && off < least) { least = off; best = to }
    })
    return best
}
// A tap on an opening: { index, to } for the block that was slid last, or else the only one that can get there. null when
// none can, and { index: -1 } when there are several.
function called(puzzle, state, cell) {
    var found = []
    puzzle.pieces.forEach(function (p, i) {
        var to = reach(puzzle, state, i).filter(function (t) { return cells(puzzle, p.kind, t) & 1 << cell })
        if (to.length) found.push({ index: i, to: to[0] })
    })
    var mine = found.filter(function (f) { return f.index === hand(state) })
    return mine.length ? mine[0] : found.length > 1 ? { index: -1, to: -1 } : found[0] || null
}
// The openings the block that was slid last could go to, as bits: the dots on the floor.
function dots(puzzle, state) {
    var index = hand(state), all = 0
    if (index < 0 || solved(puzzle, state)) return 0
    var kind = puzzle.pieces[index].kind
    reach(puzzle, state, index).forEach(function (to) { all |= cells(puzzle, kind, to) })
    return all & ~cells(puzzle, kind, state.at[index])
}

// ---- Stars. Three: the fewest moves there are, without a hint. Two: at most half as many again. One: home is home.
function stars(moves, par, hints) { return moves <= par && !hints ? 3 : moves <= Math.floor(par * 1.5) ? 2 : 1 }
function twoStars(par) { return Math.floor(par * 1.5) }

// ---- A game as text, to go on later. Anything that is not a game of this puzzle gives a new one.
function text(state) { return JSON.stringify({ undo: state.undo, redo: state.redo, hints: state.hints }) }
function parse(puzzle, s) {
    var o = null
    try { o = JSON.parse(s) } catch (e) { }
    if (!o || !Array.isArray(o.undo) || !Array.isArray(o.redo)) return fresh(puzzle)
    // Played again from the start, so what is broken cannot get in.
    var state = fresh(puzzle), good = true
    o.undo.concat(o.redo.slice().reverse()).forEach(function (step) {
        if (!good || !Array.isArray(step) || !(step[0] in puzzle.pieces) || reach(puzzle, state, step[0]).indexOf(step[2]) < 0) { good = false; return }
        state = slide(state, step[0], step[2])
    })
    if (!good || state.undo.length !== o.undo.length + o.redo.length) return fresh(puzzle)
    for (var i = 0; i < o.redo.length; i++) state = undo(state)
    return { at: state.at, undo: state.undo, redo: state.redo, hints: o.hints > 0 ? Math.floor(o.hints) : 0 }
}
