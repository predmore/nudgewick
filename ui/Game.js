.pragma library
.import "Engine.js" as Engine
// The rules of play, without any screen or file. States are plain values and are never changed in place:
//   { at: [where each block stands], undo: [step], hints: number of hints taken, before: the game before Start over }
// `before` is only there until something moves. Hints taken since count for it too. A hint that was taken and not followed
// yet is there as `hint`: { index, to }.
// The blocks are those of the puzzle, in its order. A step is [index of the block, from, to].
// As long as the same block is slid, it is one move, however often it is touched.

function fresh(puzzle) { return { at: puzzle.pieces.map(function (p) { return p.at }), undo: [], hints: 0 } }
function pieces(puzzle, state) { return puzzle.pieces.map(function (p, i) { return { kind: p.kind, at: state.at[i] } }) }
function moves(state) { return state.undo.length }
function untouched(state) { return state.undo.length === 0 && state.hints === 0 }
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

function placed(state, index, to, undo) {
    var at = state.at.slice(); at[index] = to
    return { at: at, undo: undo, hints: state.hints }
}
function slide(state, index, to) {
    var from = state.at[index], undo = state.undo
    if (to === from) return state
    if (hand(state) === index) { from = undo[undo.length - 1][1]; undo = undo.slice(0, -1) }
    return placed(state, index, to, from === to ? undo : undo.concat([[index, from, to]]))
}
// Back to the start. Undo brings the game before back, as long as nothing has moved.
function again(puzzle, state) {
    var s = fresh(puzzle), before = state.undo.length || !state.before ? copy(state) : back(state)
    if (!untouched(before)) s.before = before
    return s
}
// Without the game before; with the hint that is not followed yet.
function copy(state) {
    var s = { at: state.at, undo: state.undo, hints: state.hints }
    if (state.hint) s.hint = state.hint
    return s
}
function back(state) { var s = copy(state.before); s.hints += state.hints; return s }
function undo(state) {
    if (!state.undo.length) return state.before ? back(state) : state
    var s = state.undo[state.undo.length - 1]
    return placed(state, s[0], s[1], state.undo.slice(0, -1))
}
function hinted(state, hint) {
    var s = { at: state.at, undo: state.undo, hints: state.hints + 1 }
    if (hint) s.hint = { index: hint.index, to: hint.to }
    if (state.before) s.before = state.before
    return s
}

// ---- What a touch means. Each answers where the block goes, or -1.
// A tap on a block: the next place it can go to. Tapping on takes it through all of them and at last back to where it was.
function tapped(puzzle, state, index) {
    var last = state.undo[state.undo.length - 1], again = last && last[0] === index
    var start = again ? placed(state, index, last[1], []) : state
    var round = [start.at[index]].concat(reach(puzzle, start, index))
    return round.length < 2 ? -1 : round[(round.indexOf(state.at[index]) + 1) % round.length]
}
// A swipe over a block, in cells to the right and down: as far as it goes in the swipe's main direction. How long the swipe
// is does not matter, as nothing on the panel follows the finger. Only Wick stops on the way, at the bed.
function stroked(puzzle, state, index, right, down) {
    var way = Math.abs(right) > Math.abs(down) ? (right > 0 ? 0 : 1) : down > 0 ? 2 : 3       // as in Engine.board
    var b = grid(puzzle), kind = puzzle.pieces[index].kind, at = state.at[index], best = -1
    var others = Engine.occupied(b, pieces(puzzle, state), puzzle.stones) & ~b.cover[kind * 32 + at]
    for (var to = at; ;) {
        to = b.step[(kind * 32 + to) * 4 + way]
        if (to < 0 || b.cover[kind * 32 + to] & others) return best
        best = to
        if (kind === Engine.BIG && to === puzzle.home) return best
    }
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

// Whether one more tap sends the block that was slid last on, farther away from where it stood, and not back or aside.
function further(puzzle, state) {
    var last = state.undo[state.undo.length - 1]
    if (!last) return false
    var c = puzzle.columns, next = tapped(puzzle, state, last[0])
    function across(cell) { return cell % c - last[1] % c }
    function down(cell) { return Math.floor(cell / c) - Math.floor(last[1] / c) }
    var x = across(last[2]), y = down(last[2]), x2 = across(next), y2 = down(next)
    return x * y === 0 && x2 * y2 === 0 && x2 * x + y2 * y > x * x + y * y          // on in the same line
}

// ---- What the stars count. Two slides of a block are one move where a single slide would have done, with everything in
// between just as it was: who slides a block too far and later puts it right, or not far enough and later sends it on, has
// not played worse. There and back again is not that, and counts; Undo takes it back for nothing. What is left is still a
// way home, so it is never shorter than the shortest.
function counted(puzzle, state) {
    var steps = state.undo.slice(), start = fresh(puzzle).at, before
    do {
        before = steps.length
        var at = start.slice()
        for (var i = 0; i < steps.length; i++) {
            while (steps.length > puzzle.par && joined(puzzle, at, steps, i)) { }
            at[steps[i][0]] = steps[i][2]
        }
    } while (steps.length < before)         // one that is joined can make room for another
    return steps.length
}
// Makes one of step i and the next one of the same block, if that can be: at the time of the first, or else of the second.
// `at` is where the blocks stand before step i. A step that was joined also has the places it came by, so that none is
// joined that came back to where it began.
function joined(puzzle, at, steps, i) {
    var index = steps[i][0], from = steps[i][1], next = i + 1
    while (next < steps.length && steps[next][0] !== index) next++
    if (next === steps.length) return false
    var to = steps[next][2], by = (steps[i][3] || []).concat(steps[i][2], steps[next][3] || [])
    if (to === from || by.indexOf(from) >= 0) return false
    var one = [[index, from, to, by]], between = steps.slice(i + 1, next)
    var way = [one.concat(between), between.concat(one)].find(function (w) { return possible(puzzle, at, w) })
    if (!way) return false
    steps.splice.apply(steps, [i, next - i + 1].concat(way))
    return true
}
function possible(puzzle, at, steps) {
    var state = { at: at.slice() }
    return steps.every(function (s) {
        if (reach(puzzle, state, s[0]).indexOf(s[2]) < 0) return false
        state.at[s[0]] = s[2]
        return true
    })
}

// ---- Stars, for moves as counted above. Three: the fewest moves there are, without a hint. Two: at most half as many
// again. One: home is home.
function stars(moves, par, hints) { return moves <= par && !hints ? 3 : moves <= Math.floor(par * 1.5) ? 2 : 1 }
function twoStars(par) { return Math.floor(par * 1.5) }

// ---- A game as text, to go on later. Anything that is not a game of this puzzle gives a new one.
function text(state) {
    var before = state.before
    return JSON.stringify({ undo: state.undo, hints: state.hints, hint: state.hint, before: before ? { undo: before.undo, hints: before.hints, hint: before.hint } : undefined })
}
function parse(puzzle, s) {
    var o = null
    try { o = JSON.parse(s) } catch (e) { }
    var state = restored(puzzle, o), before = o && o.before && !state.undo.length ? restored(puzzle, o.before) : null
    if (before && !untouched(before)) state.before = before
    return state
}
function restored(puzzle, o) {
    var state = replayed(puzzle, o), hint = state.hints ? o.hint : null
    if (hint && hint.index in puzzle.pieces && reach(puzzle, state, hint.index).indexOf(hint.to) >= 0) state.hint = { index: hint.index, to: hint.to }
    return state
}
function replayed(puzzle, o) {
    if (!o || !Array.isArray(o.undo)) return fresh(puzzle)
    // Played again from the start, so what is broken cannot get in.
    var state = fresh(puzzle), good = true
    o.undo.forEach(function (step) {
        if (!good || !Array.isArray(step) || !(step[0] in puzzle.pieces) || reach(puzzle, state, step[0]).indexOf(step[2]) < 0) { good = false; return }
        state = slide(state, step[0], step[2])
    })
    if (!good || state.undo.length !== o.undo.length) return fresh(puzzle)
    return { at: state.at, undo: state.undo, hints: o.hints > 0 ? Math.floor(o.hints) : 0 }
}
