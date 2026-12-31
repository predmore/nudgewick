import QtQuick

// A small drawing beside words, from ui/icons (tools/icons.py makes them).
Image {
    property string name
    property bool white: false
    height: width
    source: name ? "icons/" + name + (white ? "-white" : "") + ".png" : ""
    sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(width)))
}
