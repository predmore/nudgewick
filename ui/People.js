.pragma library
// The people who share the tablet, and what each of them has solved. No screen and no file here.

// ---- People: { list: [{ id, name }], next, active }. An id is "p1", "p2", ... and is never used again; a name is only a
// label, so any name is safe and can change.
var LONGEST = 16
var FIRST = "Player 1"

function cleanName(text) {
    return String(text === undefined || text === null ? "" : text).replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\ufeff]/g, " ").replace(/\s+/g, " ").trim().slice(0, LONGEST).trim()
}
function number(id) { var m = typeof id === "string" ? /^p([1-9][0-9]{0,5})$/.exec(id) : null; return m ? Number(m[1]) : 0 }
function first() { return { list: [{ id: "p1", name: FIRST }], next: 2, active: "p1" } }
// Reads the list. What is broken is left out; null when there is no list at all.
function parse(list, next, active) {
    var raw = null, seen = {}, out = [], top = 0
    try { raw = JSON.parse(list) } catch (e) { }
    if (!Array.isArray(raw)) return null
    raw.forEach(function (p) {
        var n = p ? number(p.id) : 0
        if (!n || seen[p.id]) return
        seen[p.id] = true; top = Math.max(top, n)
        out.push({ id: p.id, name: cleanName(p.name) || "Player " + n })
    })
    if (!out.length) return null
    var following = Math.floor(Number(next))
    if (!(following > top && following < 100000)) following = top + 1          // lost, or damaged
    return { list: out, next: following, active: number(active) && seen[active] === true ? active : out[0].id }
}
function person(people, id) { return people.list.find(function (p) { return p.id === id }) || null }
// Why a name cannot be used, or "". `self` is the id that may keep it.
function problem(people, text, self) {
    var name = cleanName(text)
    if (!name) return "Type a name first."
    var other = people.list.find(function (p) { return p.id !== self && p.name.toLowerCase() === name.toLowerCase() })
    return other ? "There is already a " + other.name + "." : ""
}
// `taken(id)` tells whether there are files of that id, should the counter have been lost.
function add(people, text, taken) {
    var n = people.next
    while (person(people, "p" + n) || taken("p" + n)) n++
    return { list: people.list.concat([{ id: "p" + n, name: cleanName(text) }]), next: n + 1, active: "p" + n }
}
function rename(people, id, text) {
    return { list: people.list.map(function (p) { return p.id === id ? { id: id, name: cleanName(text) } : p }), next: people.next, active: people.active }
}
// The list from a whole copy, when the other one, `odd`, is not as it was written. That is damage, or the work of version 1.0.0,
// which knows no copy: whoever it has under the next numbers and with new names was added there.
function recovered(whole, odd) {
    var list = whole.list, next = whole.next
    for (var p; (p = person(odd, "p" + next)) && !list.some(function (q) { return q.name === p.name }); next++) list = list.concat([p])
    return next > whole.next ? { list: list, next: next, active: number(odd.active) >= whole.next && number(odd.active) < next ? odd.active : whole.active } : whole
}
function select(people, id) { return person(people, id) ? { list: people.list, next: people.next, active: id } : people }

// ---- What one person has done: { best: { "3-12": [moves, stars, hints] }, last: { tier, level } }. "3-12" is Hard 12.
var TIERS = 5, HIGHEST = 999999
function key(tier, level) { return tier + "-" + level }
function place(tier, level) { return { tier: tier, level: level } }
function known(tier, level) { return tier >= 1 && tier <= TIERS && level >= 1 && level <= HIGHEST && Math.floor(tier) === tier && Math.floor(level) === level }
function freshRecord() { return { best: {}, last: place(1, 1) } }
function parseRecord(text) {
    var o = null, out = freshRecord()
    try { o = JSON.parse(text) } catch (e) { }
    if (!o || typeof o !== "object") return out
    for (var k in o.best) {
        var m = /^(\d)-(\d{1,6})$/.exec(k), b = o.best[k]
        if (m && known(Number(m[1]), Number(m[2])) && Array.isArray(b) && b[0] > 0 && b[1] >= 1 && b[1] <= 3) out.best[k] = [Math.floor(b[0]), Math.floor(b[1]), b[2] > 0 ? Math.floor(b[2]) : 0]
    }
    if (o.last && known(o.last.tier, o.last.level)) out.last = place(o.last.tier, o.last.level)
    return out
}
function recordText(r) { return JSON.stringify({ v: 1, best: r.best, last: r.last }) }
function best(r, tier, level) { return r.best[key(tier, level)] || null }
// Whether one result is better than another: more stars, then fewer moves, then fewer hints.
function better(a, b) { return !b || (a[1] !== b[1] ? a[1] > b[1] : a[0] !== b[0] ? a[0] < b[0] : a[2] < b[2]) }
function withResult(r, tier, level, result) {
    if (!better(result, best(r, tier, level))) return r
    var all = {}
    for (var k in r.best) all[k] = r.best[k]
    all[key(tier, level)] = result
    return { best: all, last: r.last }
}
function withLast(r, tier, level) { return { best: r.best, last: place(tier, level) } }
// { solved, stars } of one difficulty, or of all with 0.
function sum(r, tier) {
    var out = { solved: 0, stars: 0 }
    for (var k in r.best) if (!tier || k.charAt(0) === String(tier)) { out.solved++; out.stars += r.best[k][1] }
    return out
}
// The first puzzle not solved yet, from this level on.
function nextOpen(r, tier, level) {
    while (level <= HIGHEST && best(r, tier, level)) level++
    if (level > HIGHEST) for (level = 1; level < HIGHEST && best(r, tier, level);) level++        // after the last one, what was left out
    return place(tier, level)
}
// What to play in one difficulty: the puzzle opened last there, if it is begun, and else the first that is not solved.
// `games` has a key for each puzzle that is begun, the latest last.
function ahead(r, games, tier) {
    var begun = Object.keys(games).filter(function (k) { return k.charAt(0) === String(tier) }).pop()
    if (r.last.tier === tier) return offered(r, games)
    return begun ? place(tier, Number(begun.slice(2))) : nextOpen(r, tier, 1)
}
// What to offer first: the puzzle opened last, also when it is played once more, or once it is done the next of its difficulty.
function offered(r, games) { return key(r.last.tier, r.last.level) in games ? r.last : nextOpen(r, r.last.tier, r.last.level) }
