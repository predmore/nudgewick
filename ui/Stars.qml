import QtQuick

// Three stars in a row, `n` of them won.
Row {
    id: stars
    property int n: 0
    property real size: 40
    property bool dark: false           // under the night sky
    spacing: size * 0.12
    Repeater { model: 3; Icon { required property int index; name: index < stars.n ? "star" : stars.dark ? "star-dark" : "star-off"; width: stars.size } }
}
