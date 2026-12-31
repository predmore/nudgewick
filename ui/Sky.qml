import QtQuick

// The night over the village: black, with a yellow moon and a few stars where nothing else is. Only to look at.
Rectangle {
    id: sky
    property real u: 1
    property real from: 0               // the stretch that is free of words and buttons
    property real to: width
    property real band: height          // the stars stay in this upper part
    readonly property real room: to - from
    readonly property real moon: Math.min(100 * u, height * 0.62)
    color: "black"
    Icon { name: "moon"; visible: sky.room > sky.moon * 1.6; width: sky.moon; x: sky.to - width - 20 * sky.u; y: Math.min(22 * sky.u, (sky.height - height) / 2) }
    Repeater {
        // [place across the free stretch, height in the sky, size]
        model: [[0.06, 0.26, 30], [0.22, 0.62, 20], [0.4, 0.2, 24], [0.55, 0.66, 34], [0.7, 0.3, 18]]
        Icon {
            required property var modelData
            readonly property real across: sky.room - sky.moon * 1.6
            name: "sparkle"; width: modelData[2] * sky.u; visible: across > 160 * sky.u && modelData[0] * across + width < across
            x: sky.from + modelData[0] * across; y: modelData[1] * sky.band - width / 2
        }
    }
}
