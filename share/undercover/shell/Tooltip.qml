import QtQuick
import Quickshell

// Windows 10 tooltip shown above an item after a short hover.
PopupWindow {
	id: root
	property Item target
	property string text: ""
	property bool show: false

	anchor.item: root.target
	anchor.edges: Edges.Top
	anchor.gravity: Edges.Top
	anchor.margins.top: -6
	implicitWidth: label.implicitWidth + 16
	implicitHeight: label.implicitHeight + 10
	color: "transparent"
	visible: false

	Timer {
		id: delay
		interval: 700
		onTriggered: root.visible = root.show && root.text !== ""
	}
	onShowChanged: {
		if (root.show)
			delay.restart();
		else {
			delay.stop();
			root.visible = false;
		}
	}

	Rectangle {
		anchors.fill: parent
		color: Theme.flyoutRaised
		border.color: "#767676"
		border.width: 1
		WText {
			id: label
			anchors.centerIn: parent
			text: root.text
			font.pixelSize: Theme.fontNormal
			lineHeight: 1.1
		}
	}
}
