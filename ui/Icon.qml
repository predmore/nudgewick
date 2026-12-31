import QtQuick

// A small drawing beside words, from ui/icons (tools/icons.py makes them).
Image {
    property string name
    property bool white: false
    property bool off: false            // gray: it cannot be used now
    property real ratio: name.startsWith("gable") ? 0.52 : 1        // height to width: a little roof is wider than high
    height: width * ratio
    source: name ? "icons/" + name + (off ? "-off" : white ? "-white" : "") + ".png" : ""
    sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
}
