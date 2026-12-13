pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Notifications in hackermode: INCOMING TRANSMISSION boxes at the top right,
// the text typed out letter by letter.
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
				property int typed: 0
				width: stack.width
				height: content.implicitHeight + 20
				color: "#f2010a06"
				border.width: 1
				border.color: toast.critical ? Theme.hRed : Theme.hGreen
				NumberAnimation on x {
					from: 400
					to: 0
					duration: 220
					easing.type: Easing.OutCubic
				}
				Timer {
					interval: 14
					repeat: true
					running: toast.typed < toast.body.length
					onTriggered: toast.typed += 2
				}
				Column {
					id: content
					x: 10
					y: 10
					width: parent.width - 20
					spacing: 3
					HText {
						width: parent.width
						text: (toast.critical ? "⚠ PRIORITY TRANSMISSION" : "▶ INCOMING TRANSMISSION") + " :: " + (toast.modelData.appName || "UNKNOWN").toUpperCase()
						color: toast.critical ? Theme.hRed : Theme.hCyan
						font.pixelSize: 11
						font.bold: true
					}
					HText {
						width: parent.width
						text: toast.modelData.summary || ""
						color: "#ffffff"
						font.pixelSize: 13
						font.bold: true
					}
					HText {
						width: parent.width
						visible: toast.body !== ""
						text: toast.body.slice(0, toast.typed) + (toast.typed < toast.body.length ? "█" : "")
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
								color: actArea.containsMouse ? Theme.hGreen : "transparent"
								border.width: 1
								border.color: Theme.hGreen
								HText {
									id: actText
									anchors.centerIn: parent
									text: "[" + act.modelData.text.toUpperCase() + "]"
									color: actArea.containsMouse ? "#000000" : Theme.hGreen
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
