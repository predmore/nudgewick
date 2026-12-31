.pragma library
.import "Engine.js" as Engine
// How everything looks. Flat, strong colors with black contours: on color e-ink they stay clean, where tints, grays and
// gradients turn to noise. The values are those of InkBloom, which were chosen on a real Paper Pro.
var RED = "#ff0000", ORANGE = "#ff7600", YELLOW = "#ffff00", GREEN = "#00be00", MINT = "#a1ffcb"
var SKY = "#009aff", BLUE = "#0057ff", LILAC = "#992aff", ROSE = "#ff8dd6", SAND = "#ffd473"
var FADED = "#707070"                       // only for what cannot be tapped
var TEXT = "Nudgewick Text", DISPLAY = "Nudgewick Display"      // ui/fonts, loaded in main.qml

// Blocks of one shape have one color, so a board is read at a glance; the shapes tell them apart without color too. Pink
// is for Wick's home alone.
var BLOCKS = []
BLOCKS[Engine.SINGLE] = MINT; BLOCKS[Engine.TALL] = SKY; BLOCKS[Engine.WIDE] = YELLOW
BLOCKS[Engine.BIG] = RED; BLOCKS[Engine.TALL3] = ORANGE; BLOCKS[Engine.WIDE3] = ORANGE
var TIERS = [GREEN, SKY, YELLOW, ORANGE, RED]
function tier(id) { return TIERS[id - 1] }

// Everyone's own color, whatever the name.
var PEOPLE = [ORANGE, SKY, ROSE, GREEN, YELLOW, LILAC, MINT, RED, SAND, BLUE]
function person(id) { return PEOPLE[(Number(String(id).slice(1)) + PEOPLE.length - 1) % PEOPLE.length] }

function count(n, one, many) { return n + " " + (n === 1 ? one : many || one + "s") }
function thousands(n) { return String(n).replace(/\B(?=(\d{3})+$)/g, ",") }
