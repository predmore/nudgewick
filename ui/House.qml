import QtQuick
import "Look.js" as Look

// A house of the village: floors stacked like blocks, a door below, a roof in the color of its difficulty. Its windows light
// up one by one, from below: `lit` of them. A crooked one leans this way and that. `width` is the width of a floor.
Item {
    id: house
    property int floors: 1
    property real floorH: 100
    property int tier: 1
    property int lit: 0
    property bool crooked: false
    property bool dark: false           // pressed
    readonly property real line: Math.max(2, width * 0.025)
    readonly property real roofTop: width * 0.56
    readonly property var lean: [0, 0.07, -0.05, 0.09, -0.03, 0.06]
    height: roofTop + floors * floorH

    Repeater {          // a white rim around the floors, to be seen against the night, behind everything
        model: house.floors
        Rectangle {
            required property int index
            readonly property real rim: house.line * 0.7
            x: (house.crooked ? house.lean[index] * house.width : 0) - rim; y: house.height - (index + 1) * house.floorH - rim; width: house.width + 2 * rim; height: house.floorH + house.line + 2 * rim
            radius: house.width * 0.07 + rim; color: "white"
        }
    }
    Image {
        source: "icons/gable-" + Look.tier(house.tier).slice(1) + ".png"; width: house.width * 1.2; height: house.width * 0.62
        x: -house.width * 0.1 + (house.crooked ? house.lean[house.floors - 1] * house.width : 0); y: 0
        rotation: house.crooked ? 5 : 0; sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
    }
    Repeater {
        model: house.floors
        Item {
            id: floor
            required property int index
            x: house.crooked ? house.lean[index] * house.width : 0; y: house.height - (index + 1) * house.floorH; width: house.width; height: house.floorH + house.line
            readonly property real high: height - house.line * 2 - house.width * 0.03
            Rectangle { anchors.fill: parent; radius: house.width * 0.07; color: "black" }
            Rectangle { x: house.line; y: house.line; width: parent.width - 2 * x; height: floor.high; radius: house.width * 0.07 - house.line; color: house.dark ? "black" : "white" }
            Repeater {
                model: 2
                Rectangle {         // a window: black at night, yellow with the light on
                    required property int index
                    readonly property bool on: floor.index * 2 + index < house.lit
                    width: Math.min(house.width * 0.22, floor.high * 0.56); height: width; radius: width * 0.18; color: "black"
                    x: index ? house.width * 0.9 - width : house.width * 0.1; y: house.line + (floor.high - height) / 2 - (floor.index ? 0 : floor.high * 0.08)
                    Rectangle {
                        visible: parent.on; anchors { fill: parent; margins: house.line } radius: parent.radius * 0.6; color: Look.YELLOW
                        Rectangle { width: house.line; height: parent.height; anchors.horizontalCenter: parent.horizontalCenter; color: "black" }
                        Rectangle { height: house.line; width: parent.width; anchors.verticalCenter: parent.verticalCenter; color: "black" }
                    }
                }
            }
            Item {                  // the door, rounded above and square at the floor
                visible: floor.index === 0; clip: true
                width: house.width * 0.26; height: Math.min(floor.high * 0.82, width * 1.7); x: (house.width - width) / 2; y: house.line + floor.high - height
                Rectangle { width: parent.width; height: parent.height + radius; radius: width * 0.3; color: "black"
                    Rectangle { x: house.line; y: x; width: parent.width - 2 * x; height: parent.height; radius: parent.radius - x; color: Look.SAND } }
                Rectangle { width: house.line * 1.6; height: width; radius: width / 2; color: "black"; x: parent.width * 0.68; y: parent.height * 0.55 }
            }
        }
    }
}
