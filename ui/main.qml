import QtQuick
import "People.js" as People

// Nudgewick: a sliding-block puzzle for the reMarkable Paper Pro. An AppLoad app in QML only: no helper process, no
// network, no animation, and nothing runs while nobody plays, except to make the next puzzles once.
Rectangle {
    id: root
    anchors.fill: parent
    color: "black"                      // the night, which every screen has

    // AppLoad calls these.
    signal close
    function unloading() { shop.stop() }

    // A fixed path: the tablet's own app, which hosts this one, may run without HOME.
    property url saveFile: "file:///home/root/.config/nudgewick/nudgewick.ini"

    FontLoader { source: "fonts/text.ttf" }
    FontLoader { source: "fonts/display.ttf" }

    // AppLoad runs the app full screen or in a window of any size from 400 x 533, and may resize it at any time. Made small,
    // its window gives the app no height: the last size stays then.
    property real screenArea: Screen.width * Screen.height
    property size room: Qt.size(0, 0)
    onWidthChanged: fit()
    onHeightChanged: fit()
    function fit() { if (width > 0 && height > 0) room = Qt.size(width, height) }
    QtObject {
        id: style
        // The size of type and controls: 1 on the full Paper Pro. It shrinks more slowly than the window, by the square
        // root, and not below 0.6, so a small window keeps readable text and targets for a finger.
        readonly property real u: Math.max(0.6, Math.min(1, Math.sqrt(Math.min(Math.min(root.room.width, root.room.height) / 1620, Math.max(root.room.width, root.room.height) / 2160))))
        readonly property bool wide: root.room.width > root.room.height * 1.1
        readonly property real margin: (root.room.width < 1250 * u ? 36 : 60) * u
        readonly property real header: 148 * u
        // In a window, AppLoad's resize handle takes all taps in the lower right 100 x 100 px.
        readonly property real corner: root.room.width * root.room.height < 0.9 * root.screenArea ? 104 : 0
    }
    Store { id: disk; file: root.saveFile }
    Workshop { id: shop; store: disk }
    readonly property bool ready: stage.status === Loader.Ready && trail.length > 0
    readonly property bool idle: ready && shop.idle     // for the tests
    readonly property bool busy: !ready || shop.busy

    // The way here, the first screen at the bottom. Every screen is built anew when it is entered.
    property var trail: []
    readonly property var now: trail.length ? trail[trail.length - 1] : null
    Component.onCompleted: fit()

    // A tap on the icon is answered at once: the first frame is only the night and the name of the village, where the
    // first screen has it. Only after that frame is anything read from disk, and the first screen is built in pieces
    // between frames; it then appears around the name all at once. Later screens replace each other directly.
    Name { objectName: "starting"; ui: style; room: root.room.width; visible: !root.ready && root.room.width > 0 }
    function begin() { if (!trail.length) show([{ screen: "home" }]) }
    Connections { target: root.Window.window; function onFrameSwapped() { root.begin() } }
    Timer { running: true; interval: 100; onTriggered: root.begin() }      // should no frame be reported

    function screen(step) {
        const home = () => show([{ screen: "home" }])
        const play = (tier, level) => go({ screen: "play", tier: tier, level: level })
        switch (step.screen) {
        case "home": return { file: "HomePage", said: { play: play, pick: t => play(t, ahead(t)), people: () => go({ screen: "people" }), help: () => go({ screen: "help" }), leave: close } }
        case "levels": return { file: "LevelsPage", given: { view: step }, said: { play: play, back: home, jump: () => go({ screen: "jump", tier: step.tier }) } }
        case "jump": return { file: "JumpPage", given: { tier: step.tier }, said: { back: back, chosen: n => { show(trail.slice(0, -1).concat([{ screen: "play", tier: step.tier, level: n }])) } } }
        case "play": return { file: "PlayPage", given: { tier: step.tier, level: step.level, kept: step.kept || null }, said: { back: () => { const before = trail[trail.length - 2]; if (before.screen === "levels") before.level = 0; back() }, help: () => show(trail.slice(0, -1).concat([{ screen: "play", tier: step.tier, level: step.level, kept: stage.item.won ? stage.item.game : null }, { screen: "help" }])), levels: () => show([{ screen: "home" }, { screen: "levels", tier: step.tier, level: 0 }]), another: n => show(trail.slice(0, -1).concat([{ screen: "play", tier: step.tier, level: n }])), harder: () => show(trail.slice(0, -1).concat([{ screen: "play", tier: step.tier + 1, level: ahead(step.tier + 1) }])),
                                                                                                  easier: () => show(trail.slice(0, -1).concat([{ screen: "play", tier: step.tier - 1, level: ahead(step.tier - 1) }])) } }
        case "help": return { file: "HelpPage", said: { back: back } }
        case "people": return { file: "PeoplePage", said: { back: back, chosen: home, typeName: id => go({ screen: "name", who: id }) } }
        case "name": return { file: "NamePage", given: { who: step.who }, said: { back: back, done: step.who ? back : home } }
        }
    }
    // The puzzle a difficulty opens with: the one left begun there, else its first one not solved yet.
    function ahead(tier) { return People.ahead(disk.record, disk.games, tier).level }
    property bool started: false        // whether what is on disk has been read
    function show(way) {
        if (!started) { started = true; disk.start() }
        shop.drop()
        stage.source = ""
        trail = way
        const s = screen(now)
        said = s.said
        stage.setSource(s.file + ".qml", Object.assign({ ui: style, store: disk, shop: shop }, s.given))
    }
    function go(step) { show(trail.concat([step])) }
    function back() { if (trail.length > 1) show(trail.slice(0, -1)) }

    property var said: ({})             // what the screen that is being built says, and what it means
    Loader {
        id: stage; width: root.room.width; height: root.room.height; focus: true
        asynchronous: true              // only the first screen, see begin(). Turned off while loading, it would start over
        onLoaded: { asynchronous = false; for (const word in root.said) item[word].connect(root.said[word]) }
    }
}
