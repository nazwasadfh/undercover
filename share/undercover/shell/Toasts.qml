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
	// Windows 11 toasts float with a margin and a shadow
	readonly property int gap: Theme.win11 ? 12 : 8
	anchors {
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 364 + 2 * root.gap
	implicitHeight: Math.max(1, stack.implicitHeight + 2 * root.gap)
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-toast"
	color: "transparent"

	Column {
		id: stack
		x: root.gap
		y: root.gap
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
