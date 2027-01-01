// How puzzles are made and solved. TIER=1..5 looks at one difficulty, so that all can run side by side (tests/run.sh).
import assert from 'node:assert/strict'
import fs from 'node:fs'
import test from 'node:test'
import { load } from './load.mjs'
import { BOOKED, FILE, LEVELS } from './puzzles.mjs'

const Engine = load('Engine.js'), Book = load('Book.js')
const locked = JSON.parse(fs.readFileSync(FILE, 'utf8'))
const tiers = Engine.TIERS.filter(t => !process.env.TIER || t.id === Number(process.env.TIER))
const plain = x => JSON.parse(JSON.stringify(x))

// A solver that shares nothing with the app's: boards are strings of letters, and it searches from the start. The same
// letter stands for all blocks of a kind, so boards that look alike are one.
function fewest(p) {
  const W = p.columns, H = p.rows, SIZE = [[1, 1], [1, 2], [2, 1], [2, 2], [1, 3], [3, 1]]
  const draw = blocks => {
    const g = Array(W * H).fill('.')
    for (let c = 0; c < W * H; c++) if (p.stones >> c & 1) g[c] = '#'
    for (const [kind, x, y] of blocks) for (let j = 0; j < SIZE[kind][1]; j++) for (let i = 0; i < SIZE[kind][0]; i++) {
      assert.equal(g[(y + j) * W + x + i], '.', 'blocks overlap')
      g[(y + j) * W + x + i] = i || j ? 'v' : String(kind)
    }
    return g.join('')
  }
  const home = blocks => blocks.some(([kind, x, y]) => kind === 3 && y * W + x === p.home)
  let front = [p.pieces.map(q => [q.kind, q.at % W, Math.floor(q.at / W)])]
  const seen = new Set([draw(front[0])])
  for (let moves = 0; front.length; moves++) {
    if (front.some(home)) return moves
    const next = []
    for (const blocks of front) blocks.forEach(([kind, x0, y0], n) => {
      const others = draw(blocks.filter((_, i) => i !== n)), [w, h] = SIZE[kind], been = new Set([x0 + ',' + y0]), way = [[x0, y0]]
      for (const [x, y] of way) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const a = x + dx, b = y + dy
        if (a < 0 || b < 0 || a + w > W || b + h > H || been.has(a + ',' + b)) continue
        let free = true
        for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) if (others[(b + j) * W + a + i] !== '.') free = false
        if (!free) continue
        been.add(a + ',' + b); way.push([a, b])
        const now = blocks.map((q, i) => i === n ? [kind, a, b] : q), look = draw(now)
        if (!seen.has(look)) { seen.add(look); next.push(now) }
      }
    })
    front = next
  }
  return -1
}

// The same text for a puzzle and its mirror images.
function alike(p) {
  const W = p.columns, H = p.rows, looks = []
  for (const right of [false, true]) for (const down of [false, true]) {
    const at = (c, w, h) => (down ? H - h - Math.floor(c / W) : Math.floor(c / W)) * W + (right ? W - w - c % W : c % W)
    const things = p.pieces.map(q => q.kind + ':' + at(q.at, Engine.WIDTH[q.kind], Engine.HEIGHT[q.kind]))
    for (let c = 0; c < W * H; c++) if (p.stones >> c & 1) things.push('x:' + at(c, 1, 1))
    looks.push([W, at(p.home, 2, 2), ...things.sort()].join())
  }
  return looks.sort()[0]
}

for (const t of tiers) {
  test(t.name + ': released puzzles never change', () => {
    assert.equal(locked.edition, Engine.EDITION)
    for (const level of LEVELS) assert.equal(Engine.text(Engine.make(t.id, level)), locked[t.id + '-' + level], `${t.name} ${level}`)
  })
  test(t.name + ': the fewest moves are the fewest moves', () => {
    for (const level of LEVELS.slice(0, 12).concat(12345)) {
      const p = Engine.make(t.id, level)
      assert.equal(fewest(p), p.par, `${t.name} ${level}`)
    }
  })
  test(t.name + ': every puzzle is as hard as its level asks, and the hints lead home in that many moves', () => {
    const seen = new Set()
    for (let level = 1; level <= 60; level++) {
      const p = Engine.make(t.id, level), [least, most] = Engine.range(t, level), b = Engine.board(p.columns, p.rows)
      assert.ok(p.par >= least && p.par <= most, `${t.name} ${level}: ${p.par}`)
      seen.add(Engine.text(p))
      const s = new Engine.Solver(p, p.pieces)
      while (!s.work(100)) { }
      assert.equal(s.path.length, p.par)
      const now = plain(p.pieces)
      for (const { index, to } of s.path) {
        assert.ok(Engine.reach(b, now, p.stones, index).includes(to), 'a hint that cannot be done')
        now[index].at = to
      }
      assert.equal(now.find(q => q.kind === Engine.BIG).at, p.home)
      assert.deepEqual(plain(Engine.parse(t.id, level, Engine.text(p))), plain(p))
    }
    assert.ok(seen.size >= 59, `${60 - seen.size} of 60 puzzles are not new`)
  })
  test(t.name + ': levels near each other are not alike, not even mirrored, and the big square has a way to go', () => {
    const seen = new Map(), homes = new Set()
    for (let level = 1; level <= 60; level++) {
      const p = Engine.make(t.id, level), look = alike(p)
      assert.ok(!(level - seen.get(look) < 12), `${t.name} ${level} is ${seen.get(look)} again`)
      seen.set(look, level)
      const w = new Engine.Walk(Engine.board(p.columns, p.rows), t.positions[1])
      w.start(p.pieces, p.stones)
      while (w.next < w.count) assert.ok(w.advance())
      const d = w.distances(p.home)
      assert.ok(w.count >= t.positions[0]); assert.ok(d.strides[0] >= t.strides); assert.ok(level <= 2 && t.id === 1 || d.forks[0] > 0, 'a single corridor')
      if (level > 56) homes.add(p.home)
    }
    assert.ok(homes.size > 1, 'home is always in the same place')
  })
  test(t.name + ': the puzzles that come with the app are those it would make', () => {
    assert.equal(Book.EDITION, Engine.EDITION, 'node tests/puzzles.mjs lock'); assert.equal(Book.LEVELS, BOOKED)
    for (let level = 1; level <= BOOKED; level++) assert.equal(Book.PUZZLES[t.id + '-' + level], Engine.text(Engine.make(t.id, level)), `${t.name} ${level}`)
    assert.equal(Object.keys(Book.PUZZLES).length, BOOKED * Engine.TIERS.length)
  })
  test(t.name + ': how the work is divided does not matter', () => {
    for (const level of [1, 7]) {
      const m = new Engine.Maker(t.id, level)
      for (let n = 1; !m.work(n % 37 + 1); n++) { }
      assert.equal(Engine.text(m.puzzle), Engine.text(Engine.make(t.id, level)))
    }
  })
}

if (tiers.some(t => t.id === 1)) {
  test('the puzzle in the help can be done, in the way it shows', () => {
    const help = fs.readFileSync(new URL('../ui/HelpPage.qml', import.meta.url), 'utf8'), texts = [...help.matchAll(/puzzle: "([^"]+)", at: \[([\d, ]+)\]/g)]
    assert.equal(texts.length, 3); assert.equal(new Set(texts.map(t => t[1])).size, 1)
    // It starts as the puzzle does; one tap makes the second scene, where one more really goes farther; and the end is a win.
    const Game = load('Game.js', { Engine }), p = Engine.parse(1, 1, texts[0][1]), s = new Engine.Solver(p, p.pieces), scenes = texts.map(t => t[2].split(',').map(Number))
    while (!s.work(100)) { }
    assert.equal(s.path.length, p.par); assert.deepEqual(scenes[0], p.pieces.map(q => q.at))
    let game = Game.fresh(p); game = Game.slide(game, 1, Game.tapped(p, game, 1))
    assert.deepEqual([...game.at], scenes[1]); assert.ok(Game.further(p, game))
    game = Game.slide(game, 1, Game.tapped(p, game, 1)); game = Game.slide(game, 2, scenes[2][2]); game = Game.slide(game, 0, Game.stroked(p, game, 0, 1, 0))
    assert.deepEqual([...game.at], scenes[2]); assert.ok(Game.solved(p, game)); assert.equal(Game.moves(game), p.par)
  })
  test('what is not a puzzle is refused', () => {
    for (const s of ['', 'x', '4x5 13 24', '9x9 0 1 B0', '4x4 0 1 S0', '4x4 0 1 B0B2', '4x4 0 1 B0S1', '4x4 3 1 B0', '4x4 99 1 B0', '4x4 0 1 B3', '4x4 5 1 B0X5', null, undefined]) assert.equal(Engine.parse(1, 1, s), null, String(s))
  })
  test('a puzzle on disk is only taken as it was written', () => {
    const text = Engine.text(Engine.make(1, 1)), kept = Engine.sealed(1, 1, text)
    assert.equal(Engine.unsealed(1, 1, kept), text)
    for (const s of [text, kept.replace(' 4 ', ' 5 '), kept.slice(0, -1), kept + '0', '']) assert.equal(Engine.unsealed(1, 1, s), null, s)
    assert.equal(Engine.unsealed(1, 2, kept), null); assert.equal(Engine.unsealed(2, 1, kept), null); assert.equal(Engine.unsealed(1, 1, undefined), null)
  })
  test('levels get harder, and stay within their range for ever', () => {
    for (const t of Engine.TIERS) {
      let last = [0, 0]
      for (let level = 1; level < 50; level++) {
        const r = Engine.range(t, level)
        assert.ok(r[0] >= last[0] && r[1] >= last[1] && r[0] <= r[1]); last = r
      }
      assert.deepEqual(plain(Engine.range(t, 999999)), plain(t.moves[1]))
    }
  })
}
