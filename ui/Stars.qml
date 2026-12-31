import QtQuick

// Three stars in a row, `n` of them won. Under the night sky (`dark`) a won one is all yellow and a missed one a white
// outline; `arc` lifts the middle one.
Row {
    id: stars
    property int n: 0
    property real size: 40
    property bool dark: false
    property bool arc: false
    spacing: size * 0.12
    height: size * (arc ? 1.18 : 1)
    Repeater {
        model: 3
        Icon {
            required property int index
            name: index < stars.n ? (stars.dark ? "star-night" : "star") : stars.dark ? "star-dark" : "star-off"
            width: stars.size; y: stars.arc && index !== 1 ? stars.size * 0.18 : 0
        }
    }
}
