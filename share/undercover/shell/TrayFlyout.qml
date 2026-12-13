pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

// "Show hidden icons": the system tray in a small box above the chevron.
PopupWindow {
	id: root
	required property var bar
	property Item anchorItem
	readonly property int cols: Math.min(4, Math.max(1, SystemTray.items.values.length))

	anchor.item: root.anchorItem
	anchor.edges: Edges.Top
	anchor.gravity: Edges.Top
	anchor.margins.top: -8
	implicitWidth: root.cols * 40 + 8
	implicitHeight: Math.ceil(SystemTray.items.values.length / root.cols) * 40 + 8
	color: "transparent"
	visible: Desk.isOpen("tray", root.bar.screenName) && SystemTray.items.values.length > 0

	HyprlandFocusGrab {
		active: root.visible
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	Rectangle {
		anchors.fill: parent
		color: Theme.flyout
		border.width: 1
		border.color: "#2f2f2f"
		Grid {
			x: 4
			y: 4
			columns: root.cols
			Repeater {
				model: SystemTray.items.values
				delegate: HoverButton {
					id: cell
					required property var modelData
					width: 40
					height: 40
					acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
					onClicked: m => {
						if (m.button === Qt.RightButton || cell.modelData.onlyMenu) {
							const p = cell.mapToItem(root.contentItem, m.x, m.y);
							cell.modelData.display(root, p.x, p.y);
						} else if (m.button === Qt.MiddleButton) {
							cell.modelData.secondaryActivate();
						} else {
							cell.modelData.activate();
							Desk.closeAll();
						}
					}
					Image {
						anchors.centerIn: parent
						width: 16
						height: 16
						sourceSize.width: 32
						sourceSize.height: 32
						source: cell.modelData.icon
						smooth: true
					}
					Tooltip {
						target: cell
						show: cell.hovered
						text: cell.modelData.tooltipTitle || cell.modelData.title || cell.modelData.id
					}
				}
			}
		}
	}
}
