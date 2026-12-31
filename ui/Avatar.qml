import QtQuick
import "Look.js" as Look

// A person: a small block in their own color, awake.
Item {
    id: avatar
    property string person
    width: 80; height: width
    Rectangle { anchors.fill: parent; radius: width * 0.2; color: "black" }
    Rectangle { x: avatar.width * 0.05; y: x; width: avatar.width * 0.9; height: avatar.width * 0.83; radius: avatar.width * 0.16; color: Look.person(avatar.person) }
    Eyes { size: avatar.width * 0.27; gap: size * 0.35; open: true; lookY: 0.3; anchors.horizontalCenter: parent.horizontalCenter; y: avatar.width * 0.32 }
}
