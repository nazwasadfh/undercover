import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Base for the flyouts that open above the notification area (bottom right).
PanelWindow {
	id: root
	required property var bar
	property Item anchorItem
	property string name: ""
	property bool alignLeft: false
	default property alias content: body.data

	screen: root.bar.screen
	visible: Desk.isOpen(root.name, root.bar.screenName)
	anchors {
		right: !root.alignLeft
		left: root.alignLeft
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-flyout"
	color: "transparent"

	HyprlandFocusGrab {
		active: root.visible
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	Rectangle {
		id: body
		width: parent.width
		height: parent.height
		color: Theme.flyout
		border.width: 1
		border.color: "#2f2f2f"
		clip: true

		y: 0
		opacity: 1
		NumberAnimation on y {
			id: slide
			running: false
			from: 12
			to: 0
			duration: 180
			easing.type: Easing.OutCubic
		}
	}
	onVisibleChanged: if (visible) slide.restart()
}
