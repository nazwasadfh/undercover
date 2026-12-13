import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// "About This Mac": a small window with the Mac's name and its real chip,
// memory and serial-like host name, read from /proc.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("about", root.bar.screenName)
	property string chip: ""
	property string memory: ""
	property string host: ""

	screen: root.bar.screen
	visible: root.shown
	exclusionMode: ExclusionMode.Normal
	implicitWidth: 340
	implicitHeight: 400
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-about"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
	color: "transparent"

	onShownChanged: if (root.shown) info.running = true

	Process {
		id: info
		command: ["sh", "-c", "sed -n 's/^model name[^:]*: *//p' /proc/cpuinfo | head -n1; awk '/MemTotal/ { printf \"%d GB\\n\", ($2 / 1048576) + 0.5 }' /proc/meminfo; cat /proc/sys/kernel/hostname"]
		stdout: StdioCollector {
			onStreamFinished: {
				const l = this.text.split("\n");
				root.chip = (l[0] || "").replace(/\(R\)|\(TM\)|CPU|Processor|\d+(st|nd|rd|th) Gen /g, "").replace(/\s+@.*$/, "").replace(/\s+/g, " ").trim();
				root.memory = l[1] || "";
				root.host = (l[2] || "").trim();
			}
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root]
		onCleared: Desk.closeAll()
	}

	MPanel {
		x: 10
		y: 10
		width: parent.width - 20
		height: parent.height - 20
		radius: 12
		color: "#f5ececee"

		// the window's traffic lights
		Row {
			x: 12
			y: 12
			spacing: 8
			Repeater {
				model: ["#ff5f57", "#d0d0d0", "#d0d0d0"]
				delegate: Rectangle {
					required property string modelData
					required property int index
					width: 12
					height: 12
					radius: 6
					color: modelData
					border.width: 1
					border.color: "#1f000000"
					MouseArea {
						anchors.fill: parent
						enabled: parent.index === 0
						onClicked: Desk.closeAll()
					}
				}
			}
		}

		Column {
			anchors.horizontalCenter: parent.horizontalCenter
			y: 44
			width: parent.width - 40
			spacing: 6
			Icon {
				anchors.horizontalCenter: parent.horizontalCenter
				name: "m-apple"
				size: 84
				opacity: 0.85
			}
			Item {
				width: 1
				height: 8
			}
			MText {
				anchors.horizontalCenter: parent.horizontalCenter
				text: root.host || "Mac"
				font.family: Theme.mFontDisplay
				font.pixelSize: 22
				font.weight: Font.Bold
			}
			MText {
				anchors.horizontalCenter: parent.horizontalCenter
				text: "macOS Sonoma"
				color: Theme.mTextDim
				font.pixelSize: 12
			}
			Item {
				width: 1
				height: 12
			}
			Repeater {
				model: [["Chip", root.chip], ["Memory", root.memory], ["Host", root.host]]
				delegate: Row {
					required property var modelData
					anchors.horizontalCenter: parent.horizontalCenter
					spacing: 8
					MText {
						width: 90
						horizontalAlignment: Text.AlignRight
						text: parent.modelData[0]
						font.pixelSize: 12
						font.weight: Font.DemiBold
					}
					MText {
						width: 180
						text: parent.modelData[1]
						font.pixelSize: 12
						color: Theme.mTextDim
					}
				}
			}
			Item {
				width: 1
				height: 14
			}
			Rectangle {
				anchors.horizontalCenter: parent.horizontalCenter
				width: 120
				height: 24
				radius: 6
				color: moreArea.pressed ? "#d0d0d4" : "#ffffff"
				border.width: 1
				border.color: "#26000000"
				MText {
					anchors.centerIn: parent
					text: "More Info…"
				}
				MouseArea {
					id: moreArea
					anchors.fill: parent
					onClicked: Desk.openSettings()
				}
			}
		}
	}
}
