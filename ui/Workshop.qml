import QtQuick
import "Engine.js" as Engine

// Where puzzles are made and hints are found: long work, done in small pieces so that taps are answered in between.
// There is one urgent job, that somebody waits for, and one spare job, the puzzle they will probably want next. With
// neither, nothing runs.
QtObject {
    id: shop
    property var store
    property var urgent: null           // { job, done, name }: job.work(n) works on, and is true at the end
    property var spare: null
    readonly property bool busy: urgent !== null
    readonly property bool idle: urgent === null && spare === null

    property Timer turn: Timer { interval: 1; repeat: true; running: !shop.idle; onTriggered: shop.work() }
    function work() {
        const mine = urgent || spare, end = Date.now() + (urgent ? 40 : 12)
        do if (mine.job.work(25)) {
            if (mine === urgent) urgent = null; else spare = null
            mine.done(mine.job)
            return
        } while (Date.now() < end)
    }
    function run(job, done) { urgent = { job: job, done: done, name: "" } }
    // Nobody waits any more. A puzzle is still made to its end: it is often the very one that is opened next.
    function drop() {
        if (urgent && urgent.name) spare = { job: urgent.job, name: urgent.name, done: m => store.keep(m.puzzle) }
        urgent = null
    }

    // Calls done(puzzle): at once if it was made before.
    function want(tier, level, done) {
        drop()
        const ready = store.made(tier, level), name = tier + "-" + level
        if (ready) return done(ready)
        const begun = spare && spare.name === name ? spare.job : new Engine.Maker(tier, level)
        if (spare && spare.name === name) spare = null
        urgent = { job: begun, name: name, done: m => { store.keep(m.puzzle); done(m.puzzle) } }
    }
    function prepare(tier, level) {
        const name = tier + "-" + level
        if (store.made(tier, level) || (spare && spare.name === name)) return
        spare = { job: new Engine.Maker(tier, level), name: name, done: m => store.keep(m.puzzle) }
    }
    function stop() { urgent = null; spare = null }
}
