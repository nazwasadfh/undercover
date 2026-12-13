import QtQuick
import Quickshell

// Windows 10 / 11 tooltip shown above an item after a short hover.
PopupWindow {
	id: root
	property Item target
	property string text: ""
	property bool show: false

	anchor.item: root.target
	anchor.edges: Edges.Top
	anchor.gravity: Edges.Top
	anchor.margins.top: -6
	implicitWidth: label.implicitWidth + (Theme.win11 ? 18 : 16)
	implicitHeight: label.implicitHeight + (Theme.win11 ? 12 : 10)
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
		color: Theme.win11 ? "#f9f9f9" : Theme.flyoutRaised
		border.color: Theme.win11 ? Theme.fStroke : "#767676"
		border.width: 1
		radius: Theme.win11 ? Theme.fRadiusSmall : 0
		WText {
			id: label
			anchors.centerIn: parent
			text: root.text
			color: Theme.win11 ? Theme.fText : Theme.text
			font.family: Theme.win11 ? Theme.fFont : Theme.font
			font.pixelSize: Theme.fontNormal
			lineHeight: 1.1
		}
	}
}
