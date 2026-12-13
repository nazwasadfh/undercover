import QtQuick

// Flat Windows 10 button: lighter on hover, lighter still when pressed.
Rectangle {
	id: root
	property bool active: false
	property bool hoverEnabled: true
	property color baseColor: "transparent"
	property color hoverColor: Theme.hover
	property color pressColor: Theme.pressed
	property color activeColor: Theme.selected
	readonly property bool hovered: mouse.containsMouse
	readonly property bool pressed: mouse.pressed
	property alias acceptedButtons: mouse.acceptedButtons
	signal clicked(var mouse)

	color: mouse.pressed ? root.pressColor : (root.active ? root.activeColor : (mouse.containsMouse && root.hoverEnabled ? root.hoverColor : root.baseColor))

	MouseArea {
		id: mouse
		anchors.fill: parent
		hoverEnabled: true
		acceptedButtons: Qt.LeftButton
		onClicked: m => root.clicked(m)
	}
}
