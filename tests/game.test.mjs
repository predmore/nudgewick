// The rules of play, and the people who play.
import assert from 'node:assert/strict'
import test from 'node:test'
import { load } from './load.mjs'

const Engine = load('Engine.js'), Game = load('Game.js', { Engine }), People = load('People.js')
const plain = x => JSON.parse(JSON.stringify(x))
// B B . .     Wick, and a small one that has the rest of the board to itself but for a stone
// B B S .
// . . . X
const open = Engine.parse(1, 1, '4x3 6 1 B0S6X11')
const at = s => plain(s.at)

test('tapping goes through all places of a block and back, and is one move', () => {
  let s = Game.fresh(open), seen = []
  for (let n = 0; n < 20; n++) {
    s = Game.slide(s, 1, Game.tapped(open, s, 1))
    if (s.at[1] === 6) break
    seen.push(s.at[1])
    assert.equal(Game.moves(s), 1)
  }
  assert.deepEqual(seen.sort((a, b) => a - b), [2, 3, 7, 8, 9, 10])
  assert.equal(Game.moves(s), 0, 'back where it was: no move')
})
test('a block that is tapped on goes straight ahead before it turns', () => {
  const p = Engine.parse(1, 1, '5x3 3 1 S5B3')        // from the left edge of a free board: a step right, then on to the right
  const way = plain(Engine.reach(Game.grid(p), Game.pieces(p, Game.fresh(p)), 0, 0))
  assert.equal(way[0], 6); assert.ok(way.indexOf(7) < way.indexOf(1))
})
test('a block that is shut in does not move', () => {
  const p = Engine.parse(1, 1, '3x3 1 1 S0B1S3W6S8')
  assert.equal(Game.tapped(p, Game.fresh(p), 0), -1)
  assert.equal(Game.stroked(p, Game.fresh(p), 0, 1, 0), -1)
})
test('a swipe sends a block as far as it goes, however short the swipe is, and Wick stops at the bed', () => {
  const s = Game.fresh(open)
  assert.equal(Game.stroked(open, s, 1, 0, -1), 2)
  assert.equal(Game.stroked(open, s, 1, 0.2, 0.1), 7)
  assert.equal(Game.stroked(open, s, 1, -0.6, 0), -1, 'Wick is in the way')
  assert.equal(Game.stroked(open, Game.slide(s, 1, 10), 1, -0.2, 0), 8, 'two cells'); assert.equal(Game.stroked(open, Game.slide(s, 1, 10), 1, -3, 0), 8)
  assert.equal(Game.stroked(open, s, 0, 0, 1), 4); assert.equal(Game.stroked(open, s, 0, 0, -1), -1)
  const wide = Engine.parse(1, 1, '6x3 2 1 B0S17')
  assert.equal(Game.stroked(wide, Game.fresh(wide), 0, 0.3, 0), 2, 'not past the bed')
})
test('an opening calls the only block that can come, or the one in hand', () => {
  const s = Game.fresh(open)
  assert.deepEqual(plain(Game.called(open, s, 3)), { index: 1, to: 3 })
  assert.equal(Game.called(open, s, 8).index, -1, 'both can get there')
  assert.deepEqual(plain(Game.called(open, Game.slide(s, 1, 10), 8)), { index: 1, to: 8 })
  const shut = Engine.parse(1, 1, '3x3 0 1 B0X2X5X6X7')
  assert.equal(Game.called(shut, Game.fresh(shut), 8), null)
})
test('undo takes whole moves', () => {
  let s = Game.fresh(open)
  s = Game.slide(s, 1, 10); s = Game.slide(s, 1, 9); s = Game.slide(s, 1, 3); s = Game.slide(s, 0, 1)
  assert.equal(Game.moves(s), 2)
  s = Game.undo(s); assert.deepEqual(at(s), [0, 3])
  s = Game.undo(s); assert.deepEqual(at(s), [0, 6]); assert.equal(Game.undo(s), s)
  assert.ok(Game.untouched(s), 'back at the start, nothing is begun')
})
test('Start over can be undone, also after a break, until something moves', () => {
  const p = Engine.make(2, 5), solver = new Engine.Solver(p, p.pieces)
  while (!solver.work(100)) { }
  let s = Game.hinted(Game.fresh(p))
  for (const m of solver.path.slice(0, 3)) s = Game.slide(s, m.index, m.to)
  const over = Game.parse(p, Game.text(Game.again(p, s)))
  assert.ok(Game.untouched(over)); assert.deepEqual(plain(Game.undo(over)), plain(s))
  assert.deepEqual(plain(Game.undo(Game.again(p, over))), plain(s), 'twice is as good as once')
  const moved = Game.slide(over, solver.path[0].index, solver.path[0].to)
  assert.ok(Game.untouched(Game.undo(moved))); assert.equal(Game.undo(moved).before, undefined)
  assert.equal(Game.again(p, Game.fresh(p)).before, undefined)
  const peeked = Game.parse(p, Game.text(Game.hinted(over)))
  assert.deepEqual(at(Game.undo(peeked)), at(s), 'a hint does not lose it'); assert.equal(Game.undo(peeked).hints, s.hints + 1, 'but it counts')
  const twice = Game.again(p, peeked)
  assert.ok(Game.untouched(twice)); assert.deepEqual(at(Game.undo(twice)), at(s)); assert.equal(Game.undo(twice).hints, s.hints + 1)
  assert.deepEqual(plain(Game.parse(p, '{"undo":[],"hints":0,"before":{"undo":[[0,0,99]]}}')), plain(Game.fresh(p)))
})
test('stars', () => {
  assert.equal(Game.stars(10, 10, 0), 3); assert.equal(Game.stars(10, 10, 1), 2); assert.equal(Game.stars(15, 10, 0), 2)
  assert.equal(Game.stars(16, 10, 0), 1); assert.equal(Game.stars(4, 3, 0), 2)
})
test('a slide too far that is put right later is one move for the stars', () => {
  const p = Engine.parse(1, 1, '4x3 2 3 B0S2S3S8S9')          // the two small ones above go down, and Wick goes right
  const count = steps => {
    const s = steps.reduce((s, [i, to]) => { assert.ok(Game.reach(p, s, i).includes(to)); return Game.slide(s, i, to) }, Game.fresh(p))
    assert.ok(Game.solved(p, s)); assert.equal(Game.moves(s), steps.length, 'undo still takes every move')
    return Game.counted(p, s)
  }
  assert.equal(count([[1, 10], [2, 11], [0, 2]]), 3)
  assert.equal(count([[1, 11], [2, 7], [1, 10], [2, 11], [0, 2]]), 3, 'too far, and back a little')
  assert.equal(count([[1, 6], [2, 7], [1, 10], [2, 11], [0, 2]]), 3, 'not far enough, and on')
  assert.equal(count([[1, 6], [4, 10], [1, 2], [4, 9], [1, 10], [2, 11], [0, 2]]), 6, 'there and back counts, also for a block that goes on later')
})
test('whatever is slid too far on a shortest way, it stays a shortest way, and no way counts as shorter', () => {
  let forgiven = 0, roll = 7
  const dice = n => (roll = roll * 48271 % 2147483647) % n
  const home = (p, s) => { const v = new Engine.Solver(p, Game.pieces(p, s)); while (!v.work(500)) { } return v.path }
  for (let tier = 1; tier <= 5; tier++) for (let level = 1; level <= 6; level++) {
    const p = Engine.make(tier, level), path = home(p, Game.fresh(p))
    let s = Game.fresh(p)
    path.forEach((m, n) => {          // another place first, then the next block, then where it belongs
      const next = path[n + 1]
      const far = next && next.index !== m.index ? Game.reach(p, s, m.index).filter(to => to !== m.to) : []
      for (const to of far) {
        let t = Game.slide(s, m.index, to)
        if (!Game.reach(p, t, next.index).includes(next.to)) continue
        t = Game.slide(t, next.index, next.to)
        if (Game.solved(p, t) || !Game.reach(p, t, m.index).includes(m.to)) continue
        t = Game.slide(t, m.index, m.to)
        for (const r of path.slice(n + 2)) t = Game.slide(t, r.index, r.to)
        assert.ok(Game.solved(p, t)); assert.ok(Game.moves(t) > p.par || path[n + 2]?.index === m.index)
        assert.equal(Game.counted(p, t), p.par); forgiven++
      }
      s = Game.slide(s, m.index, m.to)
    })
    let t = Game.fresh(p)
    for (let n = 0; n < 80 && !Game.solved(p, t); n++) { const i = dice(p.pieces.length), to = Game.tapped(p, t, i); if (to >= 0) t = Game.slide(t, i, to) }
    if (!Game.solved(p, t)) for (const m of home(p, t)) t = Game.slide(t, m.index, m.to)
    const c = Game.counted(p, t); if (tier === 1 && Game.moves(t) > 5 * p.par) assert.ok(c > p.par, 'wandering about is not perfect')
    assert.ok(c >= p.par && c <= Game.moves(t), `${c} of ${Game.moves(t)}, ${p.par} at least`)
  }
  assert.ok(forgiven > 30, `${forgiven} forgiven`)
})
test('a game is kept as text, and a broken one starts anew', () => {
  const p = Engine.make(2, 5)
  let s = Game.fresh(p), roll = 7
  for (let n = 0; n < 60; n++) {
    roll = roll * 48271 % 2147483647
    const to = Game.tapped(p, s, roll % p.pieces.length)
    if (to >= 0) s = Game.slide(s, roll % p.pieces.length, to)
    if (n % 9 === 8) s = Game.undo(Game.undo(s))
  }
  s = Game.hinted(s)
  assert.deepEqual(plain(Game.parse(p, Game.text(s))), plain(s))
  for (const bad of ['', '{', 'null', '[]', '{"undo":[[0,0,99]]}', '{"undo":[["x",0,1]]}', '{"undo":[1]}', Game.text(s).replace(/\[\d+,/, '[99,')])
    assert.deepEqual(plain(Game.parse(p, bad)), plain(Game.fresh(p)), bad)
})
test('solving by hints from anywhere counts right', () => {
  const p = Engine.make(3, 2)
  let s = Game.fresh(p)
  for (let n = 0; n < p.par; n++) {
    const solver = new Engine.Solver(p, Game.pieces(p, s))
    while (!solver.work(50)) { }
    assert.equal(solver.path.length, p.par - n)
    s = Game.slide(s, solver.path[0].index, solver.path[0].to)
  }
  assert.ok(Game.solved(p, s)); assert.equal(Game.moves(s), p.par)
})

test('people: names, numbers and broken lists', () => {
  let p = People.first()
  p = People.add(p, '  Ada   Lovelace the First ', () => false)
  assert.equal(People.person(p, 'p2').name, 'Ada Lovelace the'); assert.equal(p.active, 'p2')
  p = People.add(p, 'Ben', id => id === 'p3')
  assert.equal(p.active, 'p4', 'p3 has files, though nobody knows them')
  assert.match(People.problem(p, 'ben', ''), /already/); assert.equal(People.problem(p, 'ben', 'p4'), ''); assert.notEqual(People.problem(p, ' ', ''), '')
  assert.deepEqual(plain(People.parse(JSON.stringify(p.list), p.next, p.active)), plain(p))
  assert.equal(People.parse('{', 1, 'p1'), null); assert.equal(People.parse('[{"id":"../x"}]', 1, 'p1'), null)
  assert.deepEqual(plain(People.parse('[{"id":"p7","name":""},{"id":"p7"},5]', 2, 'p9')), { list: [{ id: 'p7', name: 'Player 7' }], next: 8, active: 'p7' })
})
test('the word to tap again is only said where that sends the block on', () => {
  const p = Engine.parse(1, 1, '5x3 3 1 S5B3'), s = Game.fresh(p)          // along a free row
  assert.equal(Game.further(p, s), false)
  const one = Game.slide(s, 0, Game.tapped(p, s, 0)); assert.equal(one.at[0], 6)
  assert.equal(Game.further(p, one), Game.tapped(p, one, 0) === 7)
  for (const q of [Engine.make(1, 1), Engine.make(1, 4), Engine.make(2, 2)]) {
    let g = Game.fresh(q), told = 0
    for (let n = 0; n < 400; n++) {
      const i = (n * 7919) % q.pieces.length, to = n % 3 ? Game.tapped(q, g, i) : Game.stroked(q, g, i, n % 5 - 2, n % 7 - 3)
      if (to < 0) continue
      g = Game.slide(g, i, to)
      if (!Game.further(q, g)) continue
      const from = g.undo.at(-1)[1], far = c => Math.abs(c % q.columns - from % q.columns) + Math.abs(Math.floor(c / q.columns) - Math.floor(from / q.columns))
      assert.ok(far(Game.tapped(q, g, i)) > far(to)); told++
    }
    assert.ok(told > 0)
  }
})
test('a hint that was taken stays until something moves', () => {
  const p = Engine.make(2, 3), solver = new Engine.Solver(p, p.pieces)
  while (!solver.work(100)) { }
  const h = solver.path[0], s = Game.parse(p, Game.text(Game.hinted(Game.fresh(p), h)))
  assert.deepEqual(plain(s.hint), plain(h)); assert.equal(Game.slide(s, h.index, h.to).hint, undefined); assert.equal(Game.again(p, s).hint, undefined)
  assert.deepEqual(plain(Game.undo(Game.parse(p, Game.text(Game.again(p, s))))), plain(s), 'also behind Start over')
  assert.equal(Game.parse(p, Game.text(s).replace(/"to":\d+/, '"to":99')).hint, undefined)
})
test('an odd list of people adds nobody but who was added by the old version', () => {
  const whole = { list: [{ id: 'p1', name: 'A' }, { id: 'p2', name: 'B' }], next: 3, active: 'p2' }, odd = ids => ({ list: ids.map(([id, name]) => ({ id, name })), next: 9, active: 'p1' })
  for (const ids of [[['p2', 'A'], ['p2', 'B']], [['p1', 'A'], ['p999999', 'B']], [['p3', 'A'], ['p2', 'B']], [['p1', 'A']], [['p1', 'A'], ['p7', 'B']]]) assert.equal(People.recovered(whole, odd(ids)), whole, String(ids))
  assert.deepEqual(plain(People.recovered(whole, odd([['p1', 'A'], ['p2', 'B'], ['p3', 'C']]))), { list: [...whole.list, { id: 'p3', name: 'C' }], next: 4, active: 'p2' })
  const two = { ...odd([['p1', 'A'], ['p2', 'B'], ['p3', 'C'], ['p4', 'D'], ['p6', 'E']]), active: 'p4' }
  assert.deepEqual(plain(People.recovered(whole, two)), { list: [...whole.list, { id: 'p3', name: 'C' }, { id: 'p4', name: 'D' }], next: 5, active: 'p4' })
  for (const next of [9999999, 1000000, -1, NaN, 0]) assert.equal(People.parse('[{"id":"p1","name":"A"}]', next, 'p1').next, 2, String(next))
})
test('a difficulty goes on where it was left, and the last puzzle is the last', () => {
  const solved = People.withResult(People.withLast(People.freshRecord(), 1, 999999), 1, 999999, [9, 1, 0])
  assert.deepEqual(plain(People.nextOpen(solved, 1, 1000000)), { tier: 1, level: 1 }, 'after the last one, what was left out')
  assert.deepEqual(plain(People.offered(solved, {})), { tier: 1, level: 1 })
  const r = People.withLast(People.freshRecord(), 1, 1), games = { '2-7': '', '2-10': '', '1-1': '' }
  assert.deepEqual(plain(People.ahead(r, games, 2)), { tier: 2, level: 10 })
  assert.deepEqual(plain(People.ahead(r, games, 3)), { tier: 3, level: 1 })
  assert.deepEqual(plain(People.ahead(People.withLast(r, 2, 4), games, 2)), { tier: 2, level: 4 })
})
test('records keep the best, and what is broken stays out', () => {
  let r = People.freshRecord()
  r = People.withResult(r, 3, 12, [40, 2, 0]); r = People.withResult(r, 3, 12, [45, 2, 0]); assert.deepEqual(plain(People.best(r, 3, 12)), [40, 2, 0])
  r = People.withResult(r, 3, 12, [30, 3, 0]); r = People.withResult(r, 3, 12, [30, 2, 1]); assert.deepEqual(plain(People.best(r, 3, 12)), [30, 3, 0])
  r = People.withLast(People.withResult(r, 1, 1, [9, 1, 0]), 3, 12)
  assert.deepEqual(plain(People.sum(r, 0)), { solved: 2, stars: 4 }); assert.deepEqual(plain(People.sum(r, 3)), { solved: 1, stars: 3 })
  assert.deepEqual(plain(People.offered(r, {})), { tier: 3, level: 13 }); assert.deepEqual(plain(People.offered(r, { '3-12': '' })), { tier: 3, level: 12 }, 'played once more')
  assert.deepEqual(plain(People.parseRecord(People.recordText(r))), plain(r))
  assert.deepEqual(plain(People.parseRecord('{"best":{"9-1":[1,3,0],"1-0":[1,3,0],"1-2":[0,3,0],"1-3":[5,9,0],"__proto__":[1,1,1],"1-4":[5,2]},"last":{"tier":8,"level":1}}')), { best: { '1-4': [5, 2, 0] }, last: { tier: 1, level: 1 } })
  assert.deepEqual(plain(People.parseRecord('[')), plain(People.freshRecord()))
})
