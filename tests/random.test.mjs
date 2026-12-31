// Thousands of games played at random: slides, taps, undo, Start over, hints and breaks in any order. Beside the app's rules
// runs a plain model of what a player expects, and after every step both must agree. SEED=n plays other games.
import assert from 'node:assert/strict'
import test from 'node:test'
import { load } from './load.mjs'

const Engine = load('Engine.js'), Game = load('Game.js', { Engine })
const plain = x => JSON.parse(JSON.stringify(x))
let seed = Number(process.env.SEED || 1)
const roll = n => { seed = (seed * 48271 + 11) % 2147483647; return seed % n }

test('nothing a player did is ever lost, in any order of things', () => {
  let steps = 0, restored = 0
  for (let round = 0; round < 400; round++) {
    const p = Engine.make(1 + round % 3, 1 + roll(12)), start = p.pieces.map(q => q.at)
    let game = Game.fresh(p)
    // the model: places after every move, the block that made it, hints, and the same of the game before Start over
    let now = { boards: [start], blocks: [], hints: 0 }, before = null
    for (let n = 0; n < 60; n++, steps++) {
      const what = roll(100)
      if (what < 60) {
        const i = roll(p.pieces.length), to = what < 40 ? Game.tapped(p, game, i) : Game.stroked(p, game, i, roll(3) - 1, roll(3) - 1)
        if (to < 0) continue
        assert.ok(Game.reach(p, game, i).includes(to), 'a slide that cannot be done')
        game = Game.slide(game, i, to); before = null
        const board = now.boards.at(-1).slice(); board[i] = to
        if (now.blocks.at(-1) === i) { now.boards.pop(); now.blocks.pop() }                 // the same block goes on: the same move
        if (String(now.boards.at(-1)) !== String(board)) { now.boards.push(board); now.blocks.push(i) }
      } else if (what < 75) {
        if (now.blocks.length) { now.boards.pop(); now.blocks.pop() }
        else if (before) { now = { ...before, hints: before.hints + now.hints }; before = null; restored++ }
        game = Game.undo(game)
      } else if (what < 82) {
        if (now.blocks.length || !before) before = now; else before = { ...before, hints: before.hints + now.hints }
        if (!before.blocks.length && !before.hints) before = null
        now = { boards: [start], blocks: [], hints: 0 }; game = Game.again(p, game)
      } else if (what < 90) { now.hints++; game = Game.hinted(game) } else game = Game.parse(p, Game.text(game))      // a break
      assert.deepEqual(plain(game.at), now.boards.at(-1)); assert.equal(Game.moves(game), now.blocks.length); assert.equal(game.hints, now.hints)
      assert.deepEqual(game.before ? plain(game.before.at) : null, before ? before.boards.at(-1) : null)
      if (Game.solved(p, game)) break
    }
    // and all the way back to the start
    while (Game.moves(game)) game = Game.undo(game)
    assert.deepEqual(plain(game.at), start)
  }
  assert.ok(steps > 8000 && restored > 100, `${steps} steps, ${restored} games brought back`)
})
