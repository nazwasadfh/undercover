import QtQuick
import QtQuick.Effects

// Liquid Glass, as on macOS Tahoe: a translucent tint (Hyprland blurs what is
// behind the layer), a specular rim that is bright along the top and bottom
// edges and faint at the sides, and a dark hairline outside it.
Item {
	id: root
	property color color: Theme.mGlass
	property real radius: 16
	property real rim: 1 // strength of the light rim, 0..1
	property bool hairline: true
	default property alias content: body.data

	Rectangle {
		visible: root.hairline
		anchors.fill: parent
		anchors.margins: -0.5
		radius: root.radius + 0.5
		color: "transparent"
		border.width: 1
		border.color: Theme.mGlassEdge
	}
	Rectangle {
		anchors.fill: parent
		radius: root.radius
		color: root.color
	}
	// the rim: a vertical light gradient seen only through a thin ring
	Item {
		id: shine
		anchors.fill: parent
		visible: false
		layer.enabled: true
		Rectangle {
			anchors.fill: parent
			radius: root.radius
			gradient: Gradient {
				GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.95 * root.rim) }
				GradientStop { position: 0.22; color: Qt.rgba(1, 1, 1, 0.35 * root.rim) }
				GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.18 * root.rim) }
				GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.75 * root.rim) }
			}
		}
	}
	Item {
		id: ring
		anchors.fill: parent
		visible: false
		layer.enabled: true
		Rectangle {
			anchors.fill: parent
			radius: root.radius
			color: "transparent"
			border.width: 1.5
			border.color: "#ffffff"
		}
	}
	MultiEffect {
		anchors.fill: parent
		source: shine
		maskEnabled: true
		maskSource: ring
		maskThresholdMin: 0.0
		maskSpreadAtMin: 1.0
	}
	Item {
		id: body
		anchors.fill: parent
	}
}
