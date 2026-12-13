pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Notification banners, top right under the menu bar, sliding in.
PanelWindow {
	id: root
	required property var bar
	readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === root.bar.screenName : true)
	readonly property int gap: 14

	screen: root.bar.screen
	visible: root.primary && Desk.toasts.length > 0 && Desk.popup !== "action"
	anchors {
		right: true
		top: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 356 + 2 * root.gap
	implicitHeight: Math.max(1, stack.implicitHeight + 2 * root.gap)
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-toast"
	color: "transparent"

	Column {
		id: stack
		x: root.gap
		y: root.gap - 4
		spacing: 10
		width: 356
		Repeater {
			model: Desk.toasts.slice(-3)
			delegate: Item {
				id: toast
				required property var modelData
				width: stack.width
				height: card.implicitHeight

				MacNotification {
					id: card
					notification: toast.modelData
					width: parent.width
					onClosed: Desk.dropToast(toast.modelData)
					NumberAnimation on x {
						from: 380
						to: 0
						duration: 300
						easing.type: Easing.OutCubic
					}
					HoverHandler {
						id: toastHover
					}
				}
				Timer {
					running: toast.modelData.urgency !== NotificationUrgency.Critical && !toastHover.hovered
					interval: toast.modelData.expireTimeout > 0 ? Math.max(3000, Math.min(25000, toast.modelData.expireTimeout)) : 5000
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
