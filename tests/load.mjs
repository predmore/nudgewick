// Loads one of the app's own JavaScript files (ui/*.js) in Node, so that the tests use exactly the code of the app. Such a
// file is a QML library: it starts with ".pragma library", has no exports, and names the libraries it uses in ".import"
// lines; those are given here. Returns everything it defines at the top level.
import fs from 'node:fs'
import { fileURLToPath } from 'node:url'

export function load(name, given = {}) {
  const source = fs.readFileSync(fileURLToPath(new URL('../ui/' + name, import.meta.url)), 'utf8').replace(/^\.(pragma|import) .*$/gm, '')
  // Functions, and what `var` lines say: the first name in any case, and all further ones in capitals.
  const names = [...source.matchAll(/^(?:var|function) (\w+)/gm), ...[...source.matchAll(/^var .*$/gm)].flatMap(l => [...l[0].matchAll(/, ([A-Z][A-Z0-9_]*) = /g)])].map(m => m[1])
  return new Function(...Object.keys(given), `${source}\nreturn { ${names.join(', ')} }`)(...Object.values(given))
}
