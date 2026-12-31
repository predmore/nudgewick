// Writes tests/puzzles.json: the first puzzles of every difficulty, and some far ones. Puzzles must never change once they
// are released, because people compare them; only do this together with a new EDITION in ui/Engine.js.
//   node tests/puzzles.mjs lock
import fs from 'node:fs'
import { load } from './load.mjs'

export const FILE = new URL('./puzzles.json', import.meta.url)
export const LEVELS = [...Array(30).keys()].map(n => n + 1).concat([100, 1000, 12345, 999999])

if (process.argv[2] === 'lock') {
  const Engine = load('Engine.js'), all = { edition: Engine.EDITION }
  for (const t of Engine.TIERS) for (const level of LEVELS) all[t.id + '-' + level] = Engine.text(Engine.make(t.id, level))
  fs.writeFileSync(FILE, JSON.stringify(all, null, 1) + '\n')
  console.log(Object.keys(all).length - 1, 'puzzles of edition', all.edition)
}
