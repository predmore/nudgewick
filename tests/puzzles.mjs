// Writes tests/puzzles.json: the first puzzles of every difficulty, and some far ones; and ui/Book.js, the first puzzles
// that come with the app. Puzzles must never change once they are released, because people compare them; only do this
// together with a new EDITION in ui/Engine.js.
//   node tests/puzzles.mjs lock
import fs from 'node:fs'
import { load } from './load.mjs'

export const FILE = new URL('./puzzles.json', import.meta.url)
export const LEVELS = [...Array(30).keys()].map(n => n + 1).concat([100, 1000, 12345, 999999])
export const BOOK = new URL('../ui/Book.js', import.meta.url), BOOKED = 60

if (process.argv[2] === 'lock') {
  const Engine = load('Engine.js'), all = { edition: Engine.EDITION }
  for (const t of Engine.TIERS) for (const level of LEVELS) all[t.id + '-' + level] = Engine.text(Engine.make(t.id, level))
  fs.writeFileSync(FILE, JSON.stringify(all, null, 1) + '\n')
  console.log(Object.keys(all).length - 1, 'puzzles of edition', all.edition)
  const book = []
  for (const t of Engine.TIERS) for (let level = 1; level <= BOOKED; level++) book.push(`"${t.id}-${level}": "${Engine.text(Engine.make(t.id, level))}"`)
  fs.writeFileSync(BOOK, `.pragma library
// The first ${BOOKED} puzzles of every difficulty, made beforehand by tests/puzzles.mjs, so that the tablet need not make them:
// a new player, and everyone who tries another difficulty, starts at once. They are exactly what Engine.js makes, of the
// edition below; tests/engine.test.mjs makes sure.
var EDITION = ${Engine.EDITION}
var LEVELS = ${BOOKED}
var PUZZLES = {
${book.map(b => '    ' + b).join(',\n')}
}
`)
  console.log(book.length, 'puzzles in the book')
}
