import QtQuick
import QtCore
import "Engine.js" as Engine
import "Game.js" as Game
import "People.js" as People

// Everything on disk, in <folder> beside the main file:
//   nudgewick.ini               the people, and who is playing
//   puzzles.ini                 puzzles made before, so they open at once; it can be deleted at any time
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
        const s = open("nudgewick"), known = People.parse(s.value("people/list", ""), s.value("people/next", 0), s.value("people/active", ""))
        s.destroy()
        people = known || People.first()
        load()
    }
    function load() { record = recordOf(people.active); games = parsed(read(mine("games"), "games")) }
    function mine(what) { return "players/" + people.active + "/" + what }
    function recordOf(id) { return People.parseRecord(read("players/" + id + "/record", "record")) }

    // ---- people
    function setPeople(p) { people = p; write("nudgewick", { "people/list": JSON.stringify(p.list), "people/next": p.next, "people/active": p.active }) }
    function select(id) { if (id !== people.active) { setPeople(People.select(people, id)); load() } }
    function add(name) { setPeople(People.add(people, name, id => read("players/" + id + "/record", "record") !== "")); load(); saveRecord(record) }
    function rename(id, name) { setPeople(People.rename(people, id, name)) }

    // ---- what is solved
    function saveRecord(r) { record = r; write(mine("record"), { record: People.recordText(r) }) }
    function opened(tier, level) { saveRecord(People.withLast(record, tier, level)) }
    function finished(tier, level, moves, stars, hints) { saveRecord(People.withResult(record, tier, level, [moves, stars, hints])) }
    // Everybody's best for one puzzle, the best first: [{ id, name, best }].
    function table(tier, level) {
        return people.list.map(p => ({ id: p.id, name: p.name, best: People.best(p.id === people.active ? record : recordOf(p.id), tier, level) }))
            .filter(p => p.best).sort((a, b) => People.better(a.best, b.best) ? -1 : People.better(b.best, a.best) ? 1 : 0)
    }

    // ---- puzzles that are begun: { "3-12": the game as text }, the latest last
    property var games: ({})
    readonly property int most: 40
    function game(puzzle) { return Game.parse(puzzle, games[People.key(puzzle.tier, puzzle.level)] || "") }
    function saveGame(puzzle, state) {
        const key = People.key(puzzle.tier, puzzle.level), all = {}
        const keys = Object.keys(games).filter(k => k !== key).slice(-most + 1)
        for (const k of keys) all[k] = games[k]
        if (state && (state.before || !Game.untouched(state))) all[key] = Game.text(state)
        else if (!(key in games)) return
        games = all; write(mine("games"), { games: JSON.stringify(all) })
    }

    // ---- puzzles made before, for everybody. `edition` names the way they are made, see Engine.js.
    property var shelf: null
    function made(tier, level) {
        if (!shelf) shelf = read("puzzles", "edition") === String(Engine.EDITION) ? parsed(read("puzzles", "puzzles")) : {}
        const text = shelf[People.key(tier, level)]
        return text ? Engine.parse(tier, level, text) : null
    }
    function keep(puzzle) {
        const all = {}
        for (const k of Object.keys(shelf).slice(-299)) all[k] = shelf[k]
        all[People.key(puzzle.tier, puzzle.level)] = Engine.text(puzzle); shelf = all
        write("puzzles", { edition: Engine.EDITION, puzzles: JSON.stringify(all) })
    }
}
