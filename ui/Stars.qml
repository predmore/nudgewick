import QtQuick

// Three stars in a row, `n` of them won.
Row {
    id: stars
    property int n: 0
    property real size: 40
    spacing: size * 0.12
    Repeater { model: 3; Icon { required property int index; name: index < stars.n ? "star" : "star-off"; width: stars.size } }
}
