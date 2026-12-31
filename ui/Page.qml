import QtQuick

// What all screens but the first have: a way back, a title, and what they are given by main.qml.
Item {
    id: page
    property var ui
    property var store
    property var shop
    property string title: ""
    property string backText: "Back"
    property real titleEnd: width - ui.margin       // where the title must stop
    readonly property real u: ui.u
    signal back

    Btn { id: backButton; objectName: "back"; u: page.u; icon: page.backText === "Back" ? "back" : ""; text: page.backText; width: 180 * page.u; x: page.ui.margin; y: (page.ui.header - height) / 2; onClicked: page.back() }
    Label { objectName: "title"; u: page.u; size: 64; display: true; text: page.title; x: backButton.x + backButton.width + 34 * page.u; width: page.titleEnd - x; height: page.ui.header }
}
