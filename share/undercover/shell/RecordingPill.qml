pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// macOS with MacShell, whose menu bar is not ours: a screen recording from
// your own shell (wf-recorder) shows as a small glass pill under the menu
// bar, with a stop button.
PanelWindow {
	id: root
	required property var modelData
	readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === root.modelData.name : true)

	screen: root.modelData
	visible: root.primary && Recorder.active
	anchors.top: true
	// below MacShell's menu bar, which keeps its own exclusive zone
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	margins.top: 8
	implicitWidth: row.implicitWidth + 28
	implicitHeight: 34
	WlrLayershell.layer: WlrLayer.Overlay
	// blurred like the banners
	WlrLayershell.namespace: "undercover-toast"
	color: "transparent"

	MGlass {
		anchors.fill: parent
		radius: height / 2

		Row {
			id: row
			anchors.centerIn: parent
			spacing: 10
			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: 9
				height: 9
				radius: 4.5
				color: "#ff3b30"
				SequentialAnimation on opacity {
					running: root.visible && !Recorder.stopping
					loops: Animation.Infinite
					NumberAnimation { to: 0.35; duration: 700 }
					NumberAnimation { to: 1; duration: 700 }
				}
			}
			MText {
				anchors.verticalCenter: parent.verticalCenter
				text: Recorder.stopping ? "Saving…" : "Recording  " + Recorder.elapsed
				font.features: { "tnum": 1 }
			}
			// the stop button
			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: 22
				height: 22
				radius: 11
				color: stopArea.pressed ? "#33000000" : (stopArea.containsMouse ? "#1f000000" : "#12000000")
				Rectangle {
					anchors.centerIn: parent
					width: 8
					height: 8
					radius: 1.5
					color: Theme.mText
				}
				MouseArea {
					id: stopArea
					anchors.fill: parent
					hoverEnabled: true
					onClicked: Recorder.stop()
				}
			}
		}
	}
}
