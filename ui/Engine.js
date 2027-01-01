.pragma library
// Makes the puzzles, and solves them. No screen and no file is touched here.
//
// A puzzle is never stored in the app: it is computed from its difficulty and its number, with whole numbers only, so
// "Hard 12" is the same puzzle on every tablet, for ever. Changing anything that affects the result changes everybody's
// puzzles; tests/engine.test.mjs holds the first ones of each difficulty to their fingerprints.
//
// How a puzzle is made:
//   1. Fill a board at random: the big square, a few stones that never move, a few openings, and blocks everywhere else.
//   2. Walk through every position that can be reached from there. Too many or too few: start over with 1.
//   3. Pick a home for the big square, and count from all solved positions backwards how many moves each position needs.
//   4. Start from a position that needs as many moves as this difficulty asks for. None: start over with 1.
// So every puzzle can be solved, and its smallest number of moves is known exactly.
//
// A move is one block sliding as far as it likes, around corners too, before another block is touched.

// Counts the ways puzzles have been made in released versions, so that kept ones of another way are not used.
var EDITION = 1

// ---- Blocks. A block stands at its upper left cell; cells are counted row by row from 0.
var SINGLE = 0, TALL = 1, WIDE = 2, BIG = 3, TALL3 = 4, WIDE3 = 5
var KINDS = 6
var WIDTH = [1, 1, 2, 2, 1, 3]
var HEIGHT = [1, 2, 1, 2, 3, 1]

// ---- The difficulties. Their `id` is part of the seed: never change it.
//   boards    [columns, rows, openings, stones], one is picked for each puzzle: the first two levels have the first one,
//             every three levels another one joins, and after five the first one is left behind. So
//             every difficulty looks like itself from its first puzzle on
//   moves     the smallest number of moves asked for, [from, to], at the first level and at level `ramp` and later
//   positions how many positions must be within reach, [from, to]: few make a puzzle that solves itself
//   wide      how many positions may wait for their neighbors at a time. Where one move leads to ever more others, the big
//             square gets home soon; a long way home is a narrow one. Giving up on wide boards early finds one ten times faster
//   long      how many blocks of three cells there may be
//   strides   how often the big square must move itself, at least
//   trip      how many cells home is away, at least, across and down
//   sample    how many boards that would do are looked at, to take the one that is most fun
//   trip      how many cells home is away at least, across and down
var TIERS = [
    { id: 1, name: "Easy",   ramp: 12, boards: [[4, 4, 3, 0], [4, 5, 3, 2], [5, 4, 3, 2], [5, 5, 3, 4]], moves: [[4, 4], [8, 12]], positions: [20, 1500], wide: 200, long: 0, strides: 2, sample: 5, trip: 2 },
    { id: 2, name: "Medium", ramp: 25, boards: [[4, 5, 3, 2], [4, 5, 2, 1], [5, 4, 2, 1], [5, 5, 2, 2]], moves: [[9, 11], [17, 22]], positions: [60, 2500], wide: 160, long: 1, strides: 3, sample: 3, trip: 3 },
    { id: 3, name: "Hard",   ramp: 30, boards: [[5, 4, 2, 1], [4, 6, 2, 2], [5, 5, 2, 2], [4, 5, 2, 1]], moves: [[22, 26], [32, 40]], positions: [150, 2500], wide: 100, long: 1, strides: 4, sample: 2, trip: 2 },
    { id: 4, name: "Expert", ramp: 30, boards: [[5, 5, 2, 2], [4, 6, 2, 1], [5, 4, 2, 1], [5, 6, 2, 3], [5, 5, 2, 2]], moves: [[38, 44], [48, 58]], positions: [250, 3000], wide: 90, long: 1, strides: 5, sample: 2, trip: 2 },
    { id: 5, name: "Master", ramp: 30, boards: [[4, 6, 2, 1], [5, 5, 2, 1], [5, 5, 2, 2], [4, 6, 2, 2], [4, 6, 2, 1]], moves: [[55, 60], [64, 84]], positions: [400, 4000], wide: 100, long: 1, strides: 6, sample: 2, trip: 2 }
]
function tier(id) { return TIERS[id - 1] }
// The range of moves for a level: it rises evenly up to the level `ramp`.
function range(t, level) {
    var k = Math.min(level - 1, t.ramp - 1), n = t.ramp - 1
    function between(a, b) { return a + Math.floor((b - a) * k / n) }
    return [between(t.moves[0][0], t.moves[1][0]), between(t.moves[0][1], t.moves[1][1])]
}

// ---- Chance that is the same everywhere: 32-bit whole numbers, no fractions. (Mulberry32, seeded through a mixer.)
function mix(h) {
    h = Math.imul(h ^ h >>> 16, 0x85ebca6b); h = Math.imul(h ^ h >>> 13, 0xc2b2ae35)
    return h ^ h >>> 16
}
function dice(tierId, level) {
    var state = mix(mix(Math.imul(tierId, 0x9e3779b1) ^ 0x4e554447) + level | 0)
    // A whole number from 0 to n - 1.
    return function (n) {
        state = state + 0x6d2b79f5 | 0
        var t = Math.imul(state ^ state >>> 15, 1 | state)
        t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
        return ((t ^ t >>> 14) >>> 0) % n
    }
}

// ---- The board, as bits: cell c is bit c, so a board has 30 cells at most.
//   cover[kind * 32 + cell]         the cells a block covers, 0 where it does not fit
//   step[(kind * 32 + cell) * 4 + d] where a block stands one cell further: right, left, down, up; -1 off the board
//   ways[kind * 4 + d]              the cells from which a block can go one cell further that way, as bits
//   fit[kind]                       the cells where a block fits on the board, as bits
//   shape[kind * 4 + i]             the other cells a block covers, as counted from its own cell; 0 where it has fewer
var boards = {}
function board(columns, rows) {
    var name = columns + "x" + rows
    if (boards[name]) return boards[name]
    var cover = new Int32Array(KINDS * 32), step = new Int32Array(KINDS * 32 * 4).fill(-1)
    var ways = new Int32Array(KINDS * 4), fit = new Int32Array(KINDS), shape = new Int32Array(KINDS * 4)
    for (var k = 0; k < KINDS; k++) for (var n = 0, j = 0; j < HEIGHT[k]; j++) for (var i = 0; i < WIDTH[k]; i++) if (i || j) shape[k * 4 + n++] = j * columns + i
    for (k = 0; k < KINDS; k++) for (var c = 0; c < columns * rows; c++) {
        var x = c % columns, y = (c - x) / columns
        if (x + WIDTH[k] > columns || y + HEIGHT[k] > rows) continue
        var bits = 0
        for (var j = 0; j < HEIGHT[k]; j++) for (var i = 0; i < WIDTH[k]; i++) bits |= 1 << c + j * columns + i
        cover[k * 32 + c] = bits; fit[k] |= 1 << c
        var at = (k * 32 + c) * 4
        if (x + WIDTH[k] < columns) step[at] = c + 1
        if (x > 0) step[at + 1] = c - 1
        if (y + HEIGHT[k] < rows) step[at + 2] = c + columns
        if (y > 0) step[at + 3] = c - columns
        for (var d = 0; d < 4; d++) if (step[at + d] >= 0) ways[k * 4 + d] |= 1 << c
    }
    return boards[name] = { columns: columns, rows: rows, cells: columns * rows, cover: cover, step: step, ways: ways, fit: fit, shape: shape }
}
function occupied(b, pieces, stones) { return pieces.reduce(function (all, p) { return all | b.cover[p.kind * 32 + p.at] }, stones) }

// Everywhere a block can slide to while the others stay, nearest first; one that can go on goes on straight ahead.
function reach(b, pieces, stones, index) {
    var p = pieces[index], others = occupied(b, pieces, stones) & ~b.cover[p.kind * 32 + p.at]
    var out = [], seen = 1 << p.at, queue = [[p.at, 0]]
    while (queue.length) {
        var from = queue.shift()
        for (var i = 0; i < 4; i++) {
            var d = i === 0 ? from[1] : i <= from[1] ? i - 1 : i, to = b.step[(p.kind * 32 + from[0]) * 4 + d]
            if (to < 0 || seen & 1 << to || b.cover[p.kind * 32 + to] & others) continue
            seen |= 1 << to; out.push(to); queue.push([to, d])
        }
    }
    return out
}

// ---- The walk: every position that can be reached from the first one, in order of the moves it takes.
// A position is six numbers, one for each kind of block, with a bit for each cell where such a block stands. Blocks of the
// same kind are alike, so two positions that look alike are one.
function Walk(b, most, wide) {
    this.board = b
    this.most = most                    // how many positions there may be,
    this.wide = wide || most            // and how many of them waiting for their neighbors at a time
    this.positions = new Int32Array((most + 1) * KINDS)
    this.count = 0
    this.next = 0                       // the first position whose neighbors are not known yet
    this.size = 1024; while (this.size < most * 2) this.size *= 2
    this.table = new Int32Array(this.size)      // hash table: number of the position + 1
    this.hashes = new Int32Array(most + 1)      // of each position: its hash, which tells most others apart at once,
    this.slots = new Int32Array(most + 1)       // and its place in the table, to empty it for the next board
    this.from = new Int32Array(most + 1)        // the position it was first reached from
    this.links = new Int32Array(4096)   // the neighbors of all positions, one after the other; it grows
    this.linked = 0                     // how many of them there are
    this.first = new Int32Array(most + 2)       // where those of a position begin
    this.found = new Int32Array(32)     // in advance(): the places one block can get to
}
// The hash of a position is the sum of one number for each kind of block, so that a move changes only one of them: it is
// found in a few steps while the walk goes on. It only finds places in the table; the walk does not depend on it.
var SPREAD = [0x9e3779b1, 0x85ebca6b, 0xc2b2ae35, 0x27d4eb2f, 0x165667b1, 0x61c88647]
function spread(bits, kind) { var h = Math.imul(bits, SPREAD[kind]); return h ^ h >>> 15 }
function slotOf(h, mask) { h = Math.imul(h ^ h >>> 16, 0x7feb352d); return (h ^ h >>> 15) & mask }
Walk.prototype.start = function (pieces, stones) {
    var look = new Int32Array(KINDS)
    for (var i = 0; i < pieces.length; i++) look[pieces[i].kind] |= 1 << pieces[i].at
    this.reset(look, stones)
}
// From the position `look`, six numbers as below.
Walk.prototype.reset = function (look, stones) {
    var table = this.table, slots = this.slots, mask = this.size - 1, h = 0, k
    for (var i = 0; i < this.count; i++) table[slots[i]] = 0
    this.stones = stones; this.count = 1; this.next = 0; this.linked = 0; this.first[0] = 0
    for (k = 0; k < KINDS; k++) { this.positions[k] = look[k]; h = h + spread(look[k], k) | 0 }
    this.hashes[0] = h; this.slots[0] = slotOf(h, mask); this.from[0] = -1; table[this.slots[0]] = 1
}
// Finds the neighbors of the next position, and of up to `steps` in all. False when there are too many positions. This is
// where the time goes, so it is written for an engine without a compiler: few calls, few names looked up, few reads from arrays.
Walk.prototype.advance = function (steps) {
    var clz = Math.clz32, imul = Math.imul, b = this.board, ways = b.ways, fit = b.fit, shape = b.shape, columns = b.columns
    var all = this.positions, table = this.table, hashes = this.hashes, slots = this.slots, reached = this.from, found = this.found
    var links = this.links, linked = this.linked, mask = this.size - 1, count = this.count, most = this.most, from = this.next
    var first = this.first, wide = this.wide, stones = this.stones
    for (steps = steps || 1; steps > 0 && from < count; steps--) {
        var o = from * KINDS, k, bits, cell, h = hashes[from]
        var p0 = all[o], p1 = all[o + 1], p2 = all[o + 2], p3 = all[o + 3], p4 = all[o + 4], p5 = all[o + 5]
        // All cells that are taken: each kind's bits, moved by the cells that its blocks cover beside their own.
        var taken = stones | p0 | p1 | p1 << columns | p2 | p2 << 1 | p3 | p3 << 1 | p3 << columns | p3 << columns + 1
                    | p4 | p4 << columns | p4 << 2 * columns | p5 | p5 << 1 | p5 << 2
        for (k = 0; k < KINDS; k++) {
            var alike = all[o + k]
            if (alike === 0) continue
            var mul = SPREAD[k], t = imul(alike, mul), without = h - (t ^ t >>> 15) | 0      // the hash without this kind
            var right = ways[k * 4], left = ways[k * 4 + 1], down = ways[k * 4 + 2], up = ways[k * 4 + 3], fits = fit[k]
            var s1 = shape[k * 4], s2 = shape[k * 4 + 1], s3 = shape[k * 4 + 2]
            bits = alike
            while (bits !== 0) {
                cell = 31 - clz(bits); bits ^= 1 << cell
                var own = 1 << cell, others = taken & ~(own | own << s1 | own << s2 | own << s3), rest = alike ^ own
                // Slide this block to all places it can reach: `free` holds those it fits in and has not been to, `open`
                // those not looked at yet, and `found` gets them in the order they are found.
                var free = fits & ~(others | others >>> s1 | others >>> s2 | others >>> s3) & ~own, open = own, n = 0, at, to
                while (open !== 0) {
                    at = 31 - clz(open); open ^= 1 << at
                    if ((right >> at & 1) !== 0 && (free >> (to = at + 1) & 1) !== 0) { free ^= 1 << to; open |= 1 << to; found[n++] = to }
                    if ((left >> at & 1) !== 0 && (free >> (to = at - 1) & 1) !== 0) { free ^= 1 << to; open |= 1 << to; found[n++] = to }
                    if ((down >> at & 1) !== 0 && (free >> (to = at + columns) & 1) !== 0) { free ^= 1 << to; open |= 1 << to; found[n++] = to }
                    if ((up >> at & 1) !== 0 && (free >> (to = at - columns) & 1) !== 0) { free ^= 1 << to; open |= 1 << to; found[n++] = to }
                }
                for (var f = 0; f < n; f++) {
                    var now = rest | 1 << found[f], e, q, number = -1
                    t = imul(now, mul)
                    var hash = without + (t ^ t >>> 15) | 0
                    t = imul(hash ^ hash >>> 16, 0x7feb352d)
                    var slot = (t ^ t >>> 15) & mask
                    for (; (e = table[slot]) !== 0; slot = slot + 1 & mask) {
                        if (hashes[e - 1] !== hash) continue
                        q = (e - 1) * KINDS
                        if (all[q + k] === now && (k === 0 || all[q] === p0) && (k === 1 || all[q + 1] === p1) && (k === 2 || all[q + 2] === p2)
                            && (k === 3 || all[q + 3] === p3) && (k === 4 || all[q + 4] === p4) && (k === 5 || all[q + 5] === p5)) { number = e - 1; break }
                    }
                    if (number < 0) {       // a new one
                        if (count >= most) { this.count = count; this.linked = linked; this.next = from; return false }
                        number = count++; q = number * KINDS
                        all[q] = p0; all[q + 1] = p1; all[q + 2] = p2; all[q + 3] = p3; all[q + 4] = p4; all[q + 5] = p5; all[q + k] = now
                        hashes[number] = hash; slots[number] = slot; reached[number] = from; table[slot] = number + 1
                    }
                    if (linked === links.length) { var more = new Int32Array(2 * linked); more.set(links); this.links = links = more }
                    links[linked++] = number
                }
            }
        }
        first[++from] = linked
        if (count - from > wide) break
    }
    this.count = count; this.linked = linked; this.next = from
    return count - from <= wide
}
Walk.prototype.big = function (n) { return 31 - Math.clz32(this.positions[n * KINDS + BIG]) }
Walk.prototype.pieces = function (n) {
    var out = []
    for (var c = 0; c < this.board.cells; c++) for (var k = 0; k < KINDS; k++)
        if (this.positions[n * KINDS + k] & 1 << c) out.push({ kind: k, at: c })
    return out
}
// How many moves every position is away from the nearest one with the big square at home, and what the way is like:
//   order    the positions, nearest first
//   moves    of each position, the moves it needs
//   strides  how often the big square itself moves, on the shortest way where it moves most
//   forks    how often there is more than one good next move, on the shortest way where that is so most
Walk.prototype.distances = function (home) {
    var count = this.count, all = this.positions, links = this.links, first = this.first
    var moves = new Int32Array(count).fill(-1), order = new Int32Array(count), n = 0
    var strides = new Int32Array(count), forks = new Int32Array(count), ways = new Int32Array(count), at = 1 << home
    for (var i = 0; i < count; i++) if (all[i * KINDS + BIG] === at) { moves[i] = 0; order[n++] = i }
    for (var q = 0; q < n; q++) {
        var from = order[q], next = moves[from] + 1, big = all[from * KINDS + BIG], fork = forks[from], stride = strides[from]
        if (ways[from] > 1) forks[from] = ++fork        // all the ways to here are known by now
        for (var l = first[from], end = first[from + 1]; l < end; l++) {
            var to = links[l]
            if (moves[to] < 0) { moves[to] = next; order[n++] = to }
            else if (moves[to] !== next) continue
            var s = all[to * KINDS + BIG] !== big ? stride + 1 : stride
            if (s > strides[to]) strides[to] = s
            if (fork > forks[to]) forks[to] = fork
            ways[to]++
        }
    }
    return { moves: moves, order: order, strides: strides, forks: forks }
}

// ---- Making a puzzle, a piece of the work at a time: call work(n) until `puzzle` is there. The pieces' size does not matter
// for the result. A puzzle is { tier, level, columns, rows, stones, home, par, pieces: [{ kind, at }] }, `stones` being bits.
function Maker(tierId, level) {
    this.tier = tier(tierId)
    this.level = level
    this.roll = dice(tierId, level)
    this.range = range(this.tier, level)
    var known = Math.min(this.tier.boards.length, 1 + Math.floor(level / 3)), left = level > 5 ? 1 : 0
    this.size = this.tier.boards[left + this.roll(known - left)]
    this.walk = null                    // the board at hand
    this.homes = null                   // places for the big square that have not been looked at, once all positions are known
    this.room = new Walk(board(this.size[0], this.size[1]), this.tier.positions[1], this.tier.wide)
    this.kinds = new Int32Array(KINDS)  // the board at hand as it was filled, see fill()
    this.stones = 0
    this.weight = 0
    this.puzzle = null
    this.found = null                   // the best so far, and how good it is
    this.joy = 0
    this.boards = 0                     // how many boards had something to offer
    this.tries = 0
    this.looked = 0
}
// About n positions' worth of work.
Maker.prototype.work = function (n) {
    while (n > 0 && !this.puzzle) {
        var w = this.walk
        if (!w) { this.begin(); n -= 20 }
        else if (w.next < w.count) { var was = w.next, fine = w.advance(Math.min(n, 64)); this.looked += w.next - was + 1; n -= w.next - was + 1; if (!fine) this.walk = null }
        else if (!this.homes) this.homes = this.places()
        else if (this.homes.length) { this.choose(this.homes.splice(this.roll(this.homes.length), 1)[0]); n -= w.count >> 3 }
        else {
            if (this.good && ++this.boards === this.tier.sample) this.puzzle = mirrored(this.found, this.level % 2 === 0, this.level % 4 > 1)
            this.walk = null
        }
    }
    return this.puzzle
}
// Step 1. Levels near each other should not be the same puzzle, or its mirror image. So each takes blocks and stones that
// the eleven before it do not: those stay the same however they are slid or mirrored. Where there seem to be none that make
// a puzzle, after a number of boards, any will do.
var APART = 12, PATIENCE = 150
Maker.prototype.begin = function () {
    this.tries++; this.homes = null; this.walk = this.room; this.good = false
    var picky = this.tries <= PATIENCE ? 60 : 0
    do this.fill(); while (picky-- > 0 && this.likeness() % APART !== this.level % APART)
    this.walk.reset(this.kinds, this.stones)
}
var WEIGHT = [1, 3, 5, 0, 7, 9]         // of each kind of block, in likeness()
Maker.prototype.likeness = function () {
    var b = this.room.board, sum = this.weight
    for (var c = 0; c < b.cells; c++) if (this.stones & 1 << c) {
        var x = c % b.columns, y = (c - x) / b.columns
        sum += 2 * Math.min(x, b.columns - 1 - x) + 5 * Math.min(y, b.rows - 1 - y)
    }
    return sum
}
// A board full of blocks but for the openings: `kinds` has a bit for each cell where a block of that kind stands, as in a
// position of the walk, `weight` the sum of their weights, and `stones` the stones.
Maker.prototype.fill = function () {
    var roll = this.roll, size = this.size, cover = this.room.board.cover, cells = this.room.board.cells, kinds = this.kinds
    var free = (1 << cells) - 1, weight = 0, stones = 0, i, at, c, n, one, two, kind
    for (i = 0; i < KINDS; i++) kinds[i] = 0
    // A block fits at a cell when it is on the board there, and all it covers is free.
    do { at = roll(cells); c = cover[BIG * 32 + at] } while (c === 0 || (c & ~free) !== 0)
    kinds[BIG] = 1 << at; free &= ~c
    for (i = 0; i < size[3]; i++) { do at = roll(cells); while ((free & 1 << at) === 0); stones |= 1 << at; free &= ~stones }
    for (i = 0; i < size[2]; i++) { do at = roll(cells); while ((free & 1 << at) === 0); free &= ~(1 << at) }
    var paired = 60 + roll(36), long = this.tier.long ? roll(this.tier.long + 1) : 0        // paired: of 100 cells, how many get a block of two
    for (at = 0; at < cells; at++) {
        if ((free & 1 << at) === 0) continue
        // The kinds that fit here, `one` and then `two`, `n` of them: first of three cells, while there may be more of those.
        n = 0
        if (long > 0) {
            c = cover[TALL3 * 32 + at]; if (c !== 0 && (c & ~free) === 0) { one = TALL3; n = 1 }
            c = cover[WIDE3 * 32 + at]; if (c !== 0 && (c & ~free) === 0) { if (n) two = WIDE3; else one = WIDE3; n++ }
        }
        if (n && roll(4) === 0) long--
        else {
            n = 0
            c = cover[TALL * 32 + at]; if (c !== 0 && (c & ~free) === 0) { one = TALL; n = 1 }
            c = cover[WIDE * 32 + at]; if (c !== 0 && (c & ~free) === 0) { if (n) two = WIDE; else one = WIDE; n++ }
            if (roll(100) >= paired) n = 0
        }
        kind = n === 0 ? SINGLE : roll(n) === 0 ? one : two
        kinds[kind] |= 1 << at; free &= ~cover[kind * 32 + at]; weight += WEIGHT[kind]
    }
    this.stones = stones; this.weight = weight
}
// Every place the big square can get to; none when the board is not worth a closer look.
Maker.prototype.places = function () {
    var w = this.walk, seen = 0, out = []
    if (w.count < this.tier.positions[0]) return out
    for (var n = 0; n < w.count; n++) seen |= 1 << w.big(n)
    for (var c = 0; c < w.board.cells; c++) if (seen & 1 << c) out.push(c)
    return out.length > 1 ? out : []
}
// Steps 3 and 4 for one home: remembers the best start there is for it, if it beats those of the other homes and boards.
Maker.prototype.choose = function (home) {
    var w = this.walk, roll = this.roll, least = this.range[0], most = this.range[1], columns = w.board.columns, i
    var d = w.distances(home), far = d.moves[d.order[w.count - 1]]
    if (far < least) return
    // Not always the hardest position there is: boards that are much alike should not give the same puzzle.
    var asked = least + roll(Math.min(far, most) - least + 1), starts = [], best = 0
    var moves = d.moves, strides = d.strides, forks = d.forks, all = w.positions, count = w.count, fewest = this.tier.strides, trips = this.tier.trip
    var single = this.level > 2 || this.tier.id > 1, hx = home % columns, hy = Math.floor(home / columns)        // single: one way on is not enough
    for (i = 0; i < count; i++) {
        if (moves[i] !== asked || strides[i] < fewest || forks[i] === 0 && single) continue
        var b = 31 - Math.clz32(all[i * KINDS + BIG]), trip = Math.abs(b % columns - hx) + Math.abs(Math.floor(b / columns) - hy)
        if (trip < trips) continue
        var joy = 5 * strides[i] + 4 * trip + forks[i]
        starts.push([i, joy]); if (joy > best) best = joy
    }
    this.good = this.good || starts.length > 0
    if (!starts.length || best <= this.joy) return
    starts = starts.filter(function (s) { return s[1] >= best - 1 })
    this.joy = best
    this.found = { tier: this.tier.id, level: this.level, columns: columns, rows: w.board.rows, stones: this.stones, home: home, par: asked, pieces: w.pieces(starts[roll(starts.length)][0]) }
}
// The same puzzle seen in a mirror, so that home is in another corner from one level to the next.
function mirrored(p, right, down) {
    function at(cell, width, height) {
        var x = cell % p.columns, y = (cell - x) / p.columns
        return (down ? p.rows - height - y : y) * p.columns + (right ? p.columns - width - x : x)
    }
    var stones = 0
    for (var c = 0; c < p.columns * p.rows; c++) if (p.stones & 1 << c) stones |= 1 << at(c, 1, 1)
    var pieces = p.pieces.map(function (q) { return { kind: q.kind, at: at(q.at, WIDTH[q.kind], HEIGHT[q.kind]) } }).sort(function (a, b) { return a.at - b.at })
    return { tier: p.tier, level: p.level, columns: p.columns, rows: p.rows, stones: stones, home: at(p.home, 2, 2), par: p.par, pieces: pieces }
}
function make(tierId, level) { var m = new Maker(tierId, level); while (!m.work(100000)) { } return m.puzzle }

// ---- Solving from any position, for hints; also a piece of the work at a time. When `done`, `path` holds the slides
// [{ index, to }] of a shortest way home, `index` being a place in the pieces that were given.
function Solver(puzzle, pieces) {
    // Whatever has been played, the position is one of those the puzzle was made from, and they were counted then.
    this.walk = new Walk(board(puzzle.columns, puzzle.rows), tier(puzzle.tier).positions[1])
    this.home = puzzle.home
    this.given = pieces
    this.walk.start(pieces, puzzle.stones)
    this.done = false
    this.path = null
    this.seen = 0
}
Solver.prototype.work = function (n) {
    var w = this.walk
    while (n-- > 0 && !this.done) {
        // Positions come in order of distance, so the first one with the big square at home is a nearest one.
        for (; this.seen < w.count; this.seen++) if (w.big(this.seen) === this.home) { this.trace(this.seen); return true }
        if (w.next >= w.count || !w.advance()) { if (this.seen >= w.count) this.done = true }
    }
    return this.done
}
Solver.prototype.trace = function (n) {
    var w = this.walk, way = []
    for (; n >= 0; n = w.from[n]) way.unshift(n)
    var pieces = this.given.map(function (p) { return { kind: p.kind, at: p.at } }), path = []
    for (var i = 1; i < way.length; i++) for (var k = 0; k < KINDS; k++) {
        var was = w.positions[way[i - 1] * KINDS + k], is = w.positions[way[i] * KINDS + k]
        if (was === is) continue
        var from = 31 - Math.clz32(was & ~is), to = 31 - Math.clz32(is & ~was)
        var index = pieces.findIndex(function (p) { return p.kind === k && p.at === from })
        pieces[index].at = to; path.push({ index: index, to: to })
    }
    this.path = path; this.done = true
}

// ---- A puzzle as text, to keep it: "4x5 13 24 B1T0T3X7..." and back, X being a stone. null for what is not one.
var LETTERS = "STWBLR"
function text(p) {
    var stones = ""
    for (var c = 0; c < p.columns * p.rows; c++) if (p.stones & 1 << c) stones += "X" + c
    return p.columns + "x" + p.rows + " " + p.home + " " + p.par + " " + p.pieces.map(function (q) { return LETTERS[q.kind] + q.at }).join("") + stones
}
// What is kept on disk about a level carries a sum of its own: a damaged puzzle is made again and never played, and a damaged
// result does not count. unsealed() gives the text back, or null when it is not as it was written.
function sealed(tierId, level, text) {
    var sum = mix(Math.imul(EDITION, 0x9e3779b1) ^ mix(tierId) + level)
    for (var i = 0; i < text.length; i++) sum = mix(sum ^ text.charCodeAt(i)) + i | 0
    return text + " #" + (sum >>> 0).toString(16)
}
function unsealed(tierId, level, s) {
    var text = String(s).split(" #")[0]
    return sealed(tierId, level, text) === s ? text : null
}
function parse(tierId, level, s) {
    var m = /^([3-6])x([3-6]) (\d+) (\d+) ((?:[STWBLRX]\d+)+)$/.exec(String(s))
    if (!m || m[1] * m[2] > 30) return null
    var b = board(Number(m[1]), Number(m[2])), home = Number(m[3]), taken = 0, stones = 0, good = true, bigs = 0, pieces = []
    m[5].match(/[A-Z]\d+/g).forEach(function (q) {
        var kind = q[0] === "X" ? SINGLE : LETTERS.indexOf(q[0]), at = Number(q.slice(1)), c = at < b.cells ? b.cover[kind * 32 + at] : 0
        if (!c || c & taken) good = false
        taken |= c
        if (q[0] === "X") stones |= c; else pieces.push({ kind: kind, at: at })
        if (kind === BIG) bigs++
    })
    if (!good || bigs !== 1 || home >= b.cells || !b.cover[BIG * 32 + home]) return null
    return { tier: tierId, level: level, columns: b.columns, rows: b.rows, stones: stones, home: home, par: Number(m[4]), pieces: pieces }
}
