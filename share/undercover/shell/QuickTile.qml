import QtQuick

// Windows 10 quick action tile (Action Center, network flyout).
Rectangle {
	id: root
	property string icon: ""
	property string label: ""
	property bool on: false
	signal clicked

	color: area.pressed ? (root.on ? Theme.accentDark : "#555555") : (root.on ? (area.containsMouse ? Theme.accentLight : Theme.accent) : (area.containsMouse ? "#4a4a4a" : Theme.quickTile))
	border.width: area.containsMouse ? 2 : 0
	border.color: "#80ffffff"

	Icon {
		x: 10
		y: 10
		size: 16
		name: root.icon
	}
	WText {
		x: 10
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 8
		width: parent.width - 16
		text: root.label
		font.pixelSize: Theme.fontNormal
		wrapMode: Text.WordWrap
		maximumLineCount: 2
	}
	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		onClicked: root.clicked()
	}
}
