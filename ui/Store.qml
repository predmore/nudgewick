import QtQuick
import QtCore
import "Book.js" as Book
import "Engine.js" as Engine
import "Game.js" as Game
import "People.js" as People

// Everything on disk, in <folder> beside the main file:
//   nudgewick.ini               the people, and who is playing, with a sum; nudgewick-copy.ini is the same, should the first be damaged
//   puzzles.ini                 puzzles made before, so they open at once; it can be deleted at any time. The first ones of
//                               each difficulty come with the app, in Book.js
//   players/<id>/record.ini     what one person has solved, and what they opened last
//   players/<id>/games.ini      their puzzles that are begun and not solved
// Every change is written at once, so closing the app, or a flat battery, loses nothing.
QtObject {
    id: store
    property url file
    readonly property string folder: file.toString().replace(/[^\/]*$/, "")
    property var people: People.first()
    property var record: People.freshRecord()       // of the active person
    readonly property string name: People.person(people, people.active).name

    property Component ini: Component { Settings {} }
    function open(what) { return ini.createObject(store, { location: folder + what + ".ini" }) }
    function read(what, key) { const s = open(what), v = String(s.value(key, "")); s.destroy(); return v }
    function write(what, values) { const s = open(what); for (const k in values) s.setValue(k, values[k]); s.sync(); s.destroy() }
    function parsed(text) { try { const o = JSON.parse(text); return o && typeof o === "object" && !Array.isArray(o) ? o : {} } catch (e) { return {} } }

    function start() {
        const main = peopleIn("nudgewick"), copy = peopleIn("nudgewick-copy"), best = main.whole ? main : copy.whole ? copy : main.people ? main : copy
        people = !best.people ? People.first() : best === copy && main.people ? People.recovered(copy.people, main.people) : best.people
        if (best.people && !(main.whole && copy.whole && main.text === copy.text)) setPeople(people)      // one of the two was damaged, or missing
        load()
    }
    // { people: null when there is no list, whole: whether it is as it was written, text }
    function peopleIn(what) {
        const s = open(what), list = String(s.value("people/list", "")), next = Number(s.value("people/next", 0)), active = String(s.value("people/active", "")), sum = String(s.value("people/sum", ""))
        s.destroy()
        const known = People.parse(list, next, active)
        return { people: known, whole: known !== null && sum === sumOf(list, next, active), text: list + next + active }
    }
    function sumOf(list, next, active) { return Engine.sealed(0, next, list + " " + active).split(" #").pop() }
    function load() {
        const won = parsed(read(mine("games"), "won"))
        games = parsed(read(mine("games"), "games")); record = recordOf(people.active)
        const whole = Engine.unsealed(won.tier, won.level, won.result)
        if (whole) record = People.withResult(record, won.tier, won.level, whole.split(" ").map(Number))     // it is there already, unless the app was stopped in between
    }
    function mine(what) { return "players/" + people.active + "/" + what }
    function recordOf(id) { return People.parseRecord(read("players/" + id + "/record", "record")) }

    // ---- people
    function setPeople(p) {
        people = p
        const list = JSON.stringify(p.list)
        for (const what of ["nudgewick", "nudgewick-copy"]) write(what, { "people/list": list, "people/next": p.next, "people/active": p.active, "people/sum": sumOf(list, p.next, p.active) })
    }
    function select(id) { if (id !== people.active) { setPeople(People.select(people, id)); load() } }
    function add(name) { setPeople(People.add(people, name, id => read("players/" + id + "/record", "record") !== "" || read("players/" + id + "/games", "games") !== "")); load(); saveRecord(record) }
    function rename(id, name) { setPeople(People.rename(people, id, name)) }

    // ---- what is solved
    function saveRecord(r) { record = r; write(mine("record"), { record: People.recordText(r) }) }
    function opened(tier, level) { saveRecord(People.withLast(record, tier, level)) }
    // The end of the game and the result go to disk in one piece, and only then the result to the record.
    function finished(puzzle, moves, stars, hints) {
        const all = Object.assign({}, games), result = [moves, stars, hints]
        delete all[People.key(puzzle.tier, puzzle.level)]; games = all
        write(mine("games"), { games: JSON.stringify(all), won: JSON.stringify({ tier: puzzle.tier, level: puzzle.level, result: Engine.sealed(puzzle.tier, puzzle.level, result.join(" ")) }) })
        saveRecord(People.withResult(record, puzzle.tier, puzzle.level, result))
    }

    // ---- puzzles that are begun: { "3-12": the game as text }, the latest last
    property var games: ({})
    function game(puzzle) { return Game.parse(puzzle, games[People.key(puzzle.tier, puzzle.level)] || "") }
    function saveGame(puzzle, state) {
        const key = People.key(puzzle.tier, puzzle.level), all = {}
        for (const k in games) if (k !== key) all[k] = games[k]
        if (state && (state.before || !Game.untouched(state))) all[key] = Game.text(state)
        else if (!(key in games)) return
        games = all; write(mine("games"), { games: JSON.stringify(all) })
    }

    // ---- puzzles made before, for everybody. `edition` names the way they are made, see Engine.js.
    property var shelf: null
    function made(tier, level) {
        if (level <= Book.LEVELS && Book.EDITION === Engine.EDITION) { const p = Engine.parse(tier, level, Book.PUZZLES[People.key(tier, level)]); if (p) return p }
        if (!shelf) shelf = read("puzzles", "edition") === String(Engine.EDITION) ? parsed(read("puzzles", "puzzles")) : {}
        const text = shelf[People.key(tier, level)]
        const whole = text ? Engine.unsealed(tier, level, text) : null
        return whole ? Engine.parse(tier, level, whole) : null
    }
    function keep(puzzle) {
        const all = {}
        for (const k of Object.keys(shelf).slice(-299)) all[k] = shelf[k]
        all[People.key(puzzle.tier, puzzle.level)] = Engine.sealed(puzzle.tier, puzzle.level, Engine.text(puzzle)); shelf = all
        write("puzzles", { edition: Engine.EDITION, puzzles: JSON.stringify(all) })
    }
}
