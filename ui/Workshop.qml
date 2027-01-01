import QtQuick
import "Engine.js" as Engine

// Where puzzles are made and hints are found: long work, done in small pieces so that taps are answered in between.
// There is one urgent job, that somebody waits for, and a few spare ones, the puzzles they will probably want soon, the
// likeliest first. With none, nothing runs. What is made is kept (Store.keep), so each puzzle is made once.
QtObject {
    id: shop
    property var store
    property var urgent: null           // { job, done, name }: job.work(n) works on, and is true at the end
    property var spares: []             // the same, with the name of their puzzle
    readonly property int most: 6       // spares; the least likely go first
    readonly property bool busy: urgent !== null
    readonly property bool idle: urgent === null && spares.length === 0

    property Timer turn: Timer { interval: 1; repeat: true; running: !shop.idle; onTriggered: shop.work() }
    function work() {
        const mine = urgent || spares[0], end = Date.now() + (urgent ? 40 : 12)
        do if (mine.job.work(25)) {
            if (mine === urgent) urgent = null; else spares = spares.slice(1)
            mine.done(mine.job)
            return
        } while (Date.now() < end)
    }
    function run(job, done) { urgent = { job: job, done: done, name: "" } }
    // Puts the job of a puzzle, begun or new, first among the spares.
    function first(name, job) { spares = [{ job: job, name: name, done: m => store.keep(m.puzzle) }].concat(spares.filter(s => s.name !== name)).slice(0, most) }
    // Nobody waits any more. A puzzle is still made to its end: it is often the very one that is opened next.
    function drop() {
        if (urgent && urgent.name) first(urgent.name, urgent.job)
        urgent = null
    }

    // Calls done(puzzle): at once if it was made before.
    function want(tier, level, done) {
        drop()
        const ready = store.made(tier, level), name = tier + "-" + level
        if (ready) return done(ready)
        const had = spares.find(s => s.name === name)
        spares = spares.filter(s => s !== had)
        urgent = { job: had ? had.job : new Engine.Maker(tier, level), name: name, done: m => { store.keep(m.puzzle); done(m.puzzle) } }
    }
    // A puzzle that will probably be wanted soon, likelier than those asked for before.
    function prepare(tier, level) {
        const name = tier + "-" + level
        if (store.made(tier, level) || urgent && urgent.name === name) return
        const had = spares.find(s => s.name === name)
        first(name, had ? had.job : new Engine.Maker(tier, level))
    }
    function stop() { urgent = null; spares = [] }
}
