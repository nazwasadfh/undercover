import QtQuick
import QtQuick.Effects

// A Windows 11 flyout surface: rounded, a hairline edge and a soft shadow.
// Lay it out inside a transparent window with room for the shadow around it.
Item {
	id: root
	property color color: Theme.fFlyout
	property int radius: Theme.fRadius
	default property alias content: body.data

	RectangularShadow {
		anchors.fill: body
		offset.y: 8
		radius: root.radius
		blur: 28
		spread: 0
		color: "#40000000"
	}
	Rectangle {
		id: body
		anchors.fill: parent
		radius: root.radius
		color: root.color
		border.width: 1
		border.color: Theme.fStroke
	}
}
