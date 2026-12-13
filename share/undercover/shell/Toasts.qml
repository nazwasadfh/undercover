pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Toast notifications, bottom right above the taskbar.
PanelWindow {
	id: root
	required property var bar
	readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === root.bar.screenName : true)

	screen: root.bar.screen
	visible: root.primary && Desk.toasts.length > 0 && Desk.popup !== "action"
	anchors {
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 364 + 16
	implicitHeight: Math.max(1, stack.implicitHeight + 16)
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-toast"
	color: "transparent"

	Column {
		id: stack
		x: 8
		y: 8
		spacing: 8
		width: 364
		Repeater {
			model: Desk.toasts.slice(-3)
			delegate: Item {
				id: toast
				required property var modelData
				width: stack.width
				height: card.implicitHeight

				NotificationCard {
					id: card
					notification: toast.modelData
					width: parent.width
					onClosed: Desk.dropToast(toast.modelData)
					NumberAnimation on x {
						from: 380
						to: 0
						duration: 260
						easing.type: Easing.OutCubic
					}
					HoverHandler {
						id: toastHover
					}
				}
				Timer {
					running: toast.modelData.urgency !== NotificationUrgency.Critical && !toastHover.hovered
					interval: toast.modelData.expireTimeout > 0 ? Math.max(3000, Math.min(25000, toast.modelData.expireTimeout)) : 6000
					onTriggered: Desk.dropToast(toast.modelData)
				}
				Connections {
					target: toast.modelData
					function onClosed() {
						Desk.dropToast(toast.modelData);
					}
				}
			}
		}
	}
}
