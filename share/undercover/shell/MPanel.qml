import QtQuick
import QtQuick.Effects

// A macOS popover or menu surface: Liquid Glass over a soft shadow.
// Lay it out inside a transparent window with room for the shadow.
Item {
	id: root
	property color color: Theme.mMenu
	property real radius: 14
	default property alias content: glass.content

	RectangularShadow {
		anchors.fill: glass
		offset.y: 8
		radius: root.radius
		blur: 28
		spread: 0
		color: "#30000000"
	}
	MGlass {
		id: glass
		anchors.fill: parent
		radius: root.radius
		color: root.color
	}
}
