import QtQuick
import "Look.js" as Look

// What all screens but the first have: the night all over, a wooden sign back hanging from the top, the title in white,
// and what they are given by main.qml. A screen hangs its own signs at `signY` in the top row, and lists in `clear` where
// its words and things are, so that no star sits on them.
Item {
    id: page
    property var ui
    property var store
    property var shop
    property string title: ""
    property string backText: "Back"
    property real titleEnd: width - ui.margin       // where the title must stop
    property var clear: []
    property bool festive: false
    property real ground: height                    // where the meadow begins
    readonly property real titleRight: heading.x + heading.contentWidth
    property real moonSize: Math.min(150 * u, ui.header * 1.05, titleEnd - titleRight - 50 * u)      // where the title leaves room
    property real moonX: titleEnd - moonSize - 24 * u
    property real moonY: 8 * u
    readonly property real u: ui.u
    readonly property real signH: 84 * u
    readonly property real signY: (ui.header - signH) / 2
    signal back

    Night {
        u: page.u; width: page.width; height: page.height; festive: page.festive; ground: page.ground; moon: page.moonSize; moonX: page.moonX; moonY: page.moonY
        clear: [Qt.rect(0, 0, page.width, page.ui.header + 4 * page.u)].concat(page.clear)        // none among the signs above
    }
    Btn {
        id: backButton
        objectName: "back"; u: page.u; text: page.backText; point: page.backText === "Back" ? -1 : 0
        width: (page.backText === "Back" ? 200 : 180) * page.u; height: page.signH; x: page.ui.margin; y: page.signY; hang: y; onClicked: page.back()
    }
    Label { id: heading; objectName: "title"; u: page.u; size: 64; display: true; color: "white"; text: page.title; x: backButton.x + backButton.width + 34 * page.u; width: page.titleEnd - x; height: page.ui.header }
}
