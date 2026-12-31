import QtQuick
import "Look.js" as Look

// What all screens but the first have: the night sky above, a signpost back, the title, and what they are given by main.qml.
// Signs of a screen's own stand in the sky too, at `signY`, on posts down to the ground.
Item {
    id: page
    property var ui
    property var store
    property var shop
    property string title: ""
    property string backText: "Back"
    property real titleEnd: width - ui.margin       // where the title must stop
    property real skyHeight: ui.header
    readonly property real u: ui.u
    readonly property real signH: 84 * u
    readonly property real signY: (ui.header - signH) / 2 - 6 * u
    readonly property real signPost: ui.header - signY - signH
    signal back

    Sky { id: sky; u: page.u; width: page.width; height: page.skyHeight; from: heading.x + heading.contentWidth + 30 * page.u; to: page.titleEnd; band: page.ui.header }
    Btn {
        id: backButton
        objectName: "back"; u: page.u; text: page.backText; fill: Look.SAND; point: page.backText === "Back" ? -1 : 0; post: page.signPost
        width: (page.backText === "Back" ? 200 : 180) * page.u; height: page.signH; x: page.ui.margin; y: page.signY; onClicked: page.back()
    }
    Label { id: heading; objectName: "title"; u: page.u; size: 64; display: true; color: "white"; text: page.title; x: backButton.x + backButton.width + 34 * page.u; width: page.titleEnd - x; height: page.ui.header }
}
