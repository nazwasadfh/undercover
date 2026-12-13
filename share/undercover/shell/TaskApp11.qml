pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// One Windows 11 taskbar button: a pinned and/or running app with its windows.
HoverButton {
	id: root
	required property var item
	required property var bar
	readonly property var windows: root.item.windows
	readonly property bool running: root.windows.length > 0
	readonly property bool focused: root.windows.some(w => w.activated)
	readonly property string label: root.item.entry ? root.item.entry.name : (root.windows[0]?.title ?? root.item.appId)

	width: 44
	radius: Theme.fRadiusSmall
	acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
	active: root.focused
	hoverColor: Theme.fTaskHover
	pressColor: "#66ffffff"
	activeColor: Theme.fTaskActive
	border.width: root.focused || root.hovered ? 1 : 0
	border.color: "#0f000000"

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
		anchors.verticalCenterOffset: -1
		size: root.pressed ? 22 : 24
		iconName: root.item.entry ? root.item.entry.icon : root.item.appId
	}

	// running indicator: a short grey pill, long and blue for the active app
	Rectangle {
		visible: root.running
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 2
		anchors.horizontalCenter: parent.horizontalCenter
		width: root.focused ? 16 : 6
		height: 3
		radius: 1.5
		color: root.focused ? Theme.fAccent : "#8a8a8a"
		Behavior on width {
			NumberAnimation {
				duration: 150
				easing.type: Easing.OutCubic
			}
		}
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
		anchor.margins.top: -10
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
			radius: Theme.fRadius
			color: "#f7f3f3f3"
			border.width: 1
			border.color: Theme.fStroke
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
						radius: Theme.fRadiusSmall
						color: cardArea.containsMouse ? Theme.fHover : "transparent"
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
							FText {
								width: parent.width - 24
								text: card.modelData.title || root.label
								font.pixelSize: 12
							}
						}
						HoverButton {
							visible: cardArea.containsMouse || hovered
							anchors.right: parent.right
							y: 0
							width: 30
							height: 28
							radius: Theme.fRadiusSmall
							hoverColor: "#c42b1c"
							pressColor: "#c84031"
							onClicked: card.modelData.close()
							Icon {
								dark: !parent.hovered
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
		anchor.edges: Edges.Top
		anchor.gravity: Edges.Top
		anchor.margins.top: -10
		implicitWidth: 260
		implicitHeight: jumpCol.implicitHeight + 12
		color: "transparent"
		visible: false

		HyprlandFocusGrab {
			active: jump.visible
			windows: [jump, root.bar]
			onCleared: jump.visible = false
		}

		Rectangle {
			anchors.fill: parent
			radius: Theme.fRadius
			color: "#f7f3f3f3"
			border.width: 1
			border.color: Theme.fStroke
			Column {
				id: jumpCol
				x: 6
				y: 6
				width: parent.width - 12
				Repeater {
					model: {
						const list = [];
						list.push({ icon: root.item.entry ? root.item.entry.icon : root.item.appId, app: true, text: root.label, act: () => root.launch() });
						if (root.windows.length > 0)
							list.push({ icon: "", glyph: "close", text: root.windows.length > 1 ? "Close all windows" : "Close window", act: () => { for (const w of root.windows.slice()) w.close(); } });
						return list;
					}
					delegate: FButton {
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
						FIcon {
							visible: !!jumpItem.modelData.glyph
							x: 12
							anchors.verticalCenter: parent.verticalCenter
							size: 14
							name: jumpItem.modelData.glyph || ""
						}
						FText {
							x: 40
							width: parent.width - 52
							anchors.verticalCenter: parent.verticalCenter
							text: jumpItem.modelData.text
							font.pixelSize: 13
						}
					}
				}
			}
		}
	}
}
