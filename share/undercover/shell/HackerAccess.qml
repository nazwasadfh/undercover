pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The big ACCESS GRANTED when an app starts, and the obligatory "I'M IN."
// when hackermode comes on. It takes no clicks and goes by itself.
PanelWindow {
	id: root
	required property var bar
	readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === root.bar.screenName : true)
	property string head: ""
	property string sub: ""

	screen: root.bar.screen
	visible: banner.opacity > 0
	anchors {
		top: true
		left: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Ignore
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-access"
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
	color: "transparent"
	mask: Region {}

	function show(head, sub, ms) {
		if (!root.primary)
			return;
		root.head = head;
		root.sub = sub;
		hold.duration = ms;
		flash.restart();
	}

	Connections {
		target: Desk
		function onAccessGranted(what) {
			root.show("ACCESS GRANTED", "BREACHED :: " + what.toUpperCase(), 900);
		}
	}
	Timer {
		interval: 700
		running: true
		onTriggered: root.show("I'M IN.", "ALL YOUR BASE ARE BELONG TO " + Desk.userName.toUpperCase(), 1600)
	}

	SequentialAnimation {
		id: flash
		NumberAnimation { target: banner; property: "opacity"; to: 1; duration: 60 }
		NumberAnimation { target: banner; property: "opacity"; to: 0.3; duration: 50 }
		NumberAnimation { target: banner; property: "opacity"; to: 1; duration: 50 }
		PauseAnimation { id: hold; duration: 900 }
		NumberAnimation { target: banner; property: "opacity"; to: 0; duration: 220 }
	}

	Rectangle {
		id: banner
		anchors.centerIn: parent
		width: Math.max(560, title.implicitWidth + 120)
		height: 170
		opacity: 0
		color: "#e6000000"
		border.width: 2
		border.color: Theme.hGreen
		Rectangle {
			anchors.fill: parent
			anchors.margins: 6
			color: "transparent"
			border.width: 1
			border.color: Theme.hFaint
		}
		HText {
			id: title
			anchors.horizontalCenter: parent.horizontalCenter
			y: 32
			text: root.head
			font.pixelSize: 54
			font.bold: true
			font.letterSpacing: 6
			color: Theme.hGreen
			style: Text.Outline
			styleColor: "#0000ff9c"
			// a little jitter, as if the signal were bad
			SequentialAnimation on anchors.horizontalCenterOffset {
				running: banner.opacity > 0
				loops: Animation.Infinite
				NumberAnimation { to: 3; duration: 40 }
				NumberAnimation { to: -2; duration: 40 }
				NumberAnimation { to: 0; duration: 40 }
				PauseAnimation { duration: 300 }
			}
		}
		HText {
			anchors.horizontalCenter: parent.horizontalCenter
			y: 116
			text: root.sub
			font.pixelSize: 15
			font.letterSpacing: 2
			color: Theme.hCyan
		}
	}
}
