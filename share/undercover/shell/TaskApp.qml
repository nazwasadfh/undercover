pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// One taskbar button: a pinned and/or running app with its windows.
HoverButton {
	id: root
	required property var item
	required property var bar
	readonly property var windows: root.item.windows
	readonly property bool running: root.windows.length > 0
	readonly property bool focused: root.windows.some(w => w.activated)
	readonly property string label: root.item.entry ? root.item.entry.name : (root.windows[0]?.title ?? root.item.appId)

	width: Theme.taskButtonWidth
	acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
	active: root.focused
	activeColor: "#33ffffff"

	function launch() {
		if (root.item.entry)
			root.item.entry.execute();
		else if (root.item.appId)
			Desk.run([root.item.appId]);
	}

	onClicked: m => {
		preview.visible = false;
		hoverTimer.stop();
		if (m.button === Qt.MiddleButton) {
			root.launch();
		} else if (m.button === Qt.RightButton) {
			jump.visible = !jump.visible;
		} else if (!root.running) {
			root.launch();
		} else if (root.windows.length === 1) {
			Desk.clickWindow(root.windows[0]);
		} else {
			preview.sticky = true;
			preview.visible = true;
		}
	}

	AppIcon {
		anchors.centerIn: parent
		size: 24
		iconName: root.item.entry ? root.item.entry.icon : root.item.appId
	}

	// running indicator
	Rectangle {
		visible: root.running
		anchors.bottom: parent.bottom
		anchors.horizontalCenter: parent.horizontalCenter
		width: root.focused || root.hovered ? parent.width : parent.width - 8
		height: 2
		color: Theme.accentLighter
	}

	// hover: thumbnails of the app's windows (or just its name)
	Timer {
		id: hoverTimer
		interval: 450
		onTriggered: {
			if (root.running && !jump.visible)
				preview.visible = true;
		}
	}
	onHoveredChanged: {
		if (root.hovered) {
			closeTimer.stop();
			hoverTimer.restart();
		} else {
			hoverTimer.stop();
			if (!preview.sticky)
				closeTimer.restart();
		}
	}
	Timer {
		id: closeTimer
		interval: 300
		onTriggered: if (!previewArea.containsMouse) preview.visible = false
	}

	Tooltip {
		target: root
		text: root.label
		show: root.hovered && !root.running && !jump.visible
	}

	PopupWindow {
		id: preview
		property bool sticky: false
		anchor.item: root
		anchor.edges: Edges.Top
		anchor.gravity: Edges.Top
		implicitWidth: previewRow.implicitWidth + 16
		implicitHeight: 172
		color: "transparent"
		visible: false
		onVisibleChanged: if (!visible) sticky = false

		HyprlandFocusGrab {
			active: preview.visible && preview.sticky
			windows: [preview, root.bar]
			onCleared: preview.visible = false
		}

		Rectangle {
			anchors.fill: parent
			color: "#f2202020"
			MouseArea {
				id: previewArea
				anchors.fill: parent
				hoverEnabled: true
				onExited: if (!preview.sticky && !root.hovered) closeTimer.restart()
			}
			Row {
				id: previewRow
				anchors.centerIn: parent
				spacing: 4
				Repeater {
					model: root.windows
					delegate: Rectangle {
						id: card
						required property var modelData
						width: 200
						height: 156
						color: cardArea.containsMouse ? "#26ffffff" : "transparent"
						MouseArea {
							id: cardArea
							anchors.fill: parent
							hoverEnabled: true
							onClicked: {
								preview.visible = false;
								if (Desk.isMinimized(card.modelData))
									Desk.restore(card.modelData);
								else
									Desk.focusWindow(card.modelData);
							}
						}
						Row {
							id: titleRow
							x: 8
							y: 6
							spacing: 8
							width: parent.width - 40
							AppIcon {
								size: 16
								iconName: root.item.entry ? root.item.entry.icon : root.item.appId
							}
							WText {
								width: parent.width - 24
								text: card.modelData.title || root.label
								font.pixelSize: Theme.fontNormal
							}
						}
						HoverButton {
							visible: cardArea.containsMouse || hovered
							anchors.right: parent.right
							y: 0
							width: 30
							height: 28
							hoverColor: "#e81123"
							pressColor: "#f1707a"
							onClicked: card.modelData.close()
							Icon {
								anchors.centerIn: parent
								name: "close"
								size: 10
							}
						}
						ScreencopyView {
							id: thumb
							readonly property real aspect: sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 16 / 9
							anchors.top: titleRow.bottom
							anchors.topMargin: 8 + (112 - height) / 2
							anchors.horizontalCenter: parent.horizontalCenter
							width: Math.min(184, 112 * aspect)
							height: width / aspect
							captureSource: preview.visible ? card.modelData : null
							live: true
						}
					}
				}
			}
		}
	}

	// right click: jump list
	PopupWindow {
		id: jump
		anchor.item: root
		anchor.edges: Edges.Top | Edges.Left
		anchor.gravity: Edges.Top | Edges.Right
		implicitWidth: 256
		implicitHeight: jumpCol.implicitHeight + 8
		color: "transparent"
		visible: false

		HyprlandFocusGrab {
			active: jump.visible
			windows: [jump, root.bar]
			onCleared: jump.visible = false
		}

		Rectangle {
			anchors.fill: parent
			color: Theme.flyout
			Column {
				id: jumpCol
				y: 4
				width: parent.width
				Repeater {
					model: {
						const list = [];
						list.push({ icon: root.item.entry ? root.item.entry.icon : root.item.appId, app: true, text: root.label, act: () => root.launch() });
						if (root.windows.length > 0)
							list.push({ icon: "", glyph: "close", text: root.windows.length > 1 ? "Close all windows" : "Close window", act: () => { for (const w of root.windows.slice()) w.close(); } });
						return list;
					}
					delegate: HoverButton {
						id: jumpItem
						required property var modelData
						width: jumpCol.width
						height: 36
						onClicked: {
							jump.visible = false;
							jumpItem.modelData.act();
						}
						AppIcon {
							visible: !!jumpItem.modelData.app
							x: 12
							anchors.verticalCenter: parent.verticalCenter
							size: 16
							iconName: jumpItem.modelData.icon
						}
						Icon {
							visible: !!jumpItem.modelData.glyph
							x: 12
							anchors.verticalCenter: parent.verticalCenter
							size: 14
							name: jumpItem.modelData.glyph || ""
						}
						WText {
							x: 40
							width: parent.width - 52
							anchors.verticalCenter: parent.verticalCenter
							text: jumpItem.modelData.text
						}
					}
				}
			}
		}
	}
}
