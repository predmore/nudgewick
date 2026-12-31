import QtQuick
import "Look.js" as Look

// One line of text that shrinks to its width. `display` is the heavy voice of titles and numbers.
Text {
    property real u: 1
    property real size: 32
    property bool display: false
    font.family: display ? Look.DISPLAY : Look.TEXT
    font.pixelSize: Math.max(1, Math.round(size * u))
    fontSizeMode: Text.HorizontalFit
    minimumPixelSize: Math.max(1, Math.min(font.pixelSize, 10))
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    color: "black"
}
