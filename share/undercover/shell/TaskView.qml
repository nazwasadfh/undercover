pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Task View: every open window as a thumbnail over a dimmed desktop.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("taskview", root.bar.screenName)
	readonly property var windows: ToplevelManager.toplevels.values.filter(t => t.title || t.appId)

	screen: root.bar.screen
	visible: root.shown
	anchors {
		top: true
		left: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-taskview"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"

	onShownChanged: if (shown) keys.forceActiveFocus()

	Rectangle {
		anchors.fill: parent
		color: "#d9101010"
		MouseArea {
			anchors.fill: parent
			onClicked: Desk.closeAll()
		}
	}

	Item {
		id: keys
		focus: true
		Keys.onEscapePressed: Desk.closeAll()
	}

	HoverButton {
		x: 24
		y: 20
		width: 160
		height: 40
		baseColor: "#33ffffff"
		Row {
			anchors.centerIn: parent
			spacing: 10
			WText {
				text: "+"
				font.pixelSize: 20
			}
			WText {
				text: "New desktop"
				font.pixelSize: Theme.fontBody - 1
				anchors.verticalCenter: parent.verticalCenter
			}
		}
	}

	WText {
		visible: root.windows.length === 0
		anchors.centerIn: parent
		text: "No open windows"
		color: Theme.textDim
		font.pixelSize: Theme.fontTitle
	}

	readonly property int cols: Math.max(1, Math.min(4, Math.ceil(Math.sqrt(root.windows.length))))
	readonly property real cellW: Math.min(420, (root.width - 160) / root.cols)
	readonly property real cellH: root.cellW * 0.66

	Flow {
		anchors.centerIn: parent
		width: root.cols * (root.cellW + 24)
		spacing: 24
		Repeater {
			model: root.windows
			delegate: Item {
				id: cell
				required property var modelData
				readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
				width: root.cellW
				height: root.cellH + 36

				Rectangle {
					anchors.fill: parent
					anchors.margins: -6
					color: "transparent"
					border.width: 3
					border.color: cellArea.containsMouse ? "#99ffffff" : "transparent"
				}
				Row {
					spacing: 8
					height: 28
					AppIcon {
						anchors.verticalCenter: parent.verticalCenter
						size: 20
						iconName: cell.entry ? cell.entry.icon : cell.modelData.appId
					}
					WText {
						anchors.verticalCenter: parent.verticalCenter
						width: root.cellW - 70
						text: cell.modelData.title || cell.modelData.appId
						font.pixelSize: Theme.fontNormal + 1
					}
				}
				ScreencopyView {
					id: shot
					readonly property real aspect: sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 16 / 9
					y: 36
					anchors.horizontalCenter: parent.horizontalCenter
					width: Math.min(parent.width, root.cellH * aspect)
					height: width / aspect
					captureSource: root.shown ? cell.modelData : null
					live: true
				}
				MouseArea {
					id: cellArea
					anchors.fill: parent
					hoverEnabled: true
					onClicked: {
						Desk.closeAll();
						if (Desk.isMinimized(cell.modelData))
							Desk.restore(cell.modelData);
						else
							Desk.focusWindow(cell.modelData);
					}
				}
				HoverButton {
					visible: cellArea.containsMouse || hovered
					anchors.right: parent.right
					width: 32
					height: 28
					hoverColor: "#e81123"
					onClicked: cell.modelData.close()
					Icon {
						anchors.centerIn: parent
						name: "close"
						size: 10
					}
				}
			}
		}
	}
}
