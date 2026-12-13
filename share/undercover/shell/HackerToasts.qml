pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Notifications in hackermode: console boxes at the top right, the app and
// the time in the header, red for critical ones.
PanelWindow {
	id: root
	required property var bar
	readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === root.bar.screenName : true)

	screen: root.bar.screen
	visible: root.primary && Desk.toasts.length > 0
	anchors {
		right: true
		top: true
	}
	margins.top: 10
	margins.right: 12
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 380
	implicitHeight: Math.max(1, stack.implicitHeight)
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-toast"
	color: "transparent"

	Column {
		id: stack
		width: parent.width
		spacing: 10
		Repeater {
			model: Desk.toasts.slice(-3)
			delegate: Rectangle {
				id: toast
				required property var modelData
				readonly property bool critical: toast.modelData.urgency === NotificationUrgency.Critical
				readonly property string body: (toast.modelData.body || "").replace(/<[^>]*>/g, "")
				width: stack.width
				height: content.implicitHeight + 20
				color: "#f205090c"
				border.width: 1
				border.color: Theme.hFaint
				Rectangle {
					width: 2
					height: parent.height
					color: toast.critical ? Theme.hRed : Theme.hAccent
				}
				NumberAnimation on x {
					from: 400
					to: 0
					duration: 220
					easing.type: Easing.OutCubic
				}
				Column {
					id: content
					x: 14
					y: 10
					width: parent.width - 26
					spacing: 3
					Item {
						width: parent.width
						height: 14
						HText {
							text: (toast.critical ? "CRITICAL  ·  " : "") + (toast.modelData.appName || "notification").toUpperCase()
							color: toast.critical ? Theme.hRed : Theme.hAccent
							font.pixelSize: 11
							font.bold: true
							font.letterSpacing: 1
						}
						HText {
							anchors.right: parent.right
							text: Qt.formatDateTime(new Date(), "HH:mm:ss")
							color: Theme.hDim
							font.pixelSize: 11
						}
					}
					HText {
						width: parent.width
						text: toast.modelData.summary || ""
						color: Theme.hBright
						font.pixelSize: 13
						font.bold: true
					}
					HText {
						width: parent.width
						visible: toast.body !== ""
						text: toast.body
						color: Theme.hText
						wrapMode: Text.Wrap
						maximumLineCount: 4
						elide: Text.ElideNone
					}
					Row {
						spacing: 8
						visible: toast.modelData.actions.length > 0
						Repeater {
							model: toast.modelData.actions
							delegate: Rectangle {
								id: act
								required property var modelData
								width: actText.implicitWidth + 14
								height: 20
								color: actArea.containsMouse ? Theme.hAccentSoft : "transparent"
								border.width: 1
								border.color: actArea.containsMouse ? Theme.hAccent : Theme.hFaint
								HText {
									id: actText
									anchors.centerIn: parent
									text: act.modelData.text
									color: actArea.containsMouse ? Theme.hBright : Theme.hText
									font.pixelSize: 11
								}
								MouseArea {
									id: actArea
									anchors.fill: parent
									hoverEnabled: true
									onClicked: act.modelData.invoke()
								}
							}
						}
					}
				}
				MouseArea {
					anchors.fill: parent
					z: -1
					hoverEnabled: true
					id: toastArea
					onClicked: toast.modelData.dismiss()
				}
				Timer {
					running: !toast.critical && !toastArea.containsMouse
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
