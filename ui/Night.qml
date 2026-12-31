import QtQuick

// The night over the village: black from the top down to the ground, a large yellow moon and stars here and there. Only to
// look at. Stars stay out of the places in `clear` (rectangles), where there are words.
Rectangle {
    id: night
    property real u: 1
    property real moon: 150 * u
    property real moonX: width - moon - 60 * u
    property real moonY: 20 * u
    property var clear: []
    property bool festive: false        // more stars, for a perfect win
    property real ground: height        // no star is cut by the ground
    color: "black"
    Icon { name: "moon"; visible: night.moon > 40 * night.u; width: Math.max(1, night.moon); x: night.moonX; y: night.moonY }
    Repeater {
        // [place across, place down, size]: scattered by hand, so the sky looks the same on every screen
        model: [[0.05, 0.07, 30], [0.31, 0.03, 22], [0.46, 0.09, 34], [0.6, 0.04, 20], [0.73, 0.12, 26], [0.12, 0.2, 22], [0.88, 0.25, 34],
                [0.04, 0.34, 26], [0.94, 0.4, 20], [0.07, 0.5, 34], [0.9, 0.55, 24], [0.03, 0.66, 20], [0.95, 0.7, 30], [0.36, 0.17, 18],
                [0.58, 0.22, 24], [0.22, 0.42, 20], [0.8, 0.33, 18], [0.5, 0.36, 22], [0.15, 0.8, 24], [0.85, 0.85, 22]]
                .concat(night.festive ? [[0.18, 0.11, 26], [0.27, 0.27, 30], [0.66, 0.15, 30], [0.83, 0.07, 22], [0.4, 0.29, 26], [0.92, 0.18, 28],
                                         [0.1, 0.4, 24], [0.7, 0.42, 26], [0.3, 0.55, 22], [0.62, 0.6, 24], [0.05, 0.6, 28], [0.97, 0.62, 22]] : [])
        Icon {
            required property var modelData
            name: "sparkle"; width: modelData[2] * 1.5 * night.u; x: modelData[0] * night.width - width / 2; y: modelData[1] * night.height - width / 2
            visible: y + width < night.ground - 6 * night.u && !night.clear.some(r => x + width > r.x && x < r.x + r.width && y + height > r.y && y < r.y + r.height)
                     && !(x + width > night.moonX && x < night.moonX + night.moon && y + height > night.moonY && y < night.moonY + night.moon)
        }
    }
}
