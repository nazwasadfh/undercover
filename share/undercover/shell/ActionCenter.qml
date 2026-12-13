pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking

PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("action", root.bar.screenName)
	property bool expanded: false
	property bool nightLight: false
	property real brightness: -1

	screen: root.bar.screen
	visible: root.shown
	anchors {
		top: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 396
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-actioncenter"
	color: "transparent"

	onShownChanged: {
		if (root.shown) {
			slideIn.restart();
			brightnessRead.running = true;
			nightCheck.running = true;
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	// notifications grouped by app, newest first
	readonly property var groups: {
		const list = Desk.notifications.values.slice().reverse();
		const out = [];
		for (const n of list) {
			const key = n.appName || "Notification";
			let g = out.find(x => x.app === key);
			if (!g) {
				g = { app: key, icon: n.appIcon || n.desktopEntry, items: [] };
				out.push(g);
			}
			g.items.push(n);
		}
		return out;
	}

	// ------------------------------------------------------------ helpers
	Process {
		id: brightnessRead
		command: ["sh", "-c", "command -v brightnessctl >/dev/null && brightnessctl -m info"]
		stdout: StdioCollector {
			onStreamFinished: {
				const f = this.text.trim().split(",");
				root.brightness = f.length > 3 ? parseInt(f[3]) / 100 : -1;
			}
		}
	}
	Process {
		id: nightCheck
		command: ["pgrep", "-x", "hyprsunset"]
		onExited: code => root.nightLight = code === 0
	}

	function snip() {
		Desk.closeAll();
		Desk.run(["sh", "-c", "sleep 0.3; g=$(slurp) && grim -g \"$g\" - | wl-copy --type image/png"]);
	}
	function toggleNightLight() {
		root.nightLight = !root.nightLight;
		Desk.run(["sh", "-c", root.nightLight ? "pgrep -x hyprsunset >/dev/null || setsid -f hyprsunset -t 4500 >/dev/null 2>&1" : "pkill -x hyprsunset"]);
	}

	Rectangle {
		id: body
		width: parent.width
		height: parent.height
		color: Theme.flyout
		border.width: 1
		border.color: "#2f2f2f"

		NumberAnimation on x {
			id: slideIn
			running: false
			from: 396
			to: 0
			duration: 220
			easing.type: Easing.OutCubic
		}

		// header
		WText {
			anchors.right: parent.right
			anchors.rightMargin: 16
			y: 14
			text: "Manage notifications"
			color: Theme.accentLighter
			font.pixelSize: Theme.fontNormal
			MouseArea {
				anchors.fill: parent
				cursorShape: Qt.PointingHandCursor
				onClicked: Desk.openSettings()
			}
		}
		WText {
			visible: root.groups.length === 0
			anchors.horizontalCenter: parent.horizontalCenter
			y: 70
			text: "No new notifications"
			color: Theme.textDim
			font.pixelSize: Theme.fontBody
		}

		// notifications
		Flickable {
			id: list
			x: 0
			y: 44
			width: parent.width
			height: bottomArea.y - y - 4
			contentHeight: groupsCol.implicitHeight
			clip: true
			boundsBehavior: Flickable.StopAtBounds

			Column {
				id: groupsCol
				width: parent.width
				spacing: 12
				Repeater {
					model: root.groups
					delegate: Column {
						id: group
						required property var modelData
						width: groupsCol.width
						spacing: 2

						Item {
							width: parent.width
							height: 32
							HoverHandler {
								id: groupHover
							}
							AppIcon {
								x: 16
								anchors.verticalCenter: parent.verticalCenter
								size: 16
								iconName: group.modelData.icon
							}
							WText {
								x: 42
								anchors.verticalCenter: parent.verticalCenter
								text: group.modelData.app
								font.pixelSize: Theme.fontNormal + 1
							}
							HoverButton {
								visible: groupHover.hovered
								anchors.right: parent.right
								anchors.rightMargin: 8
								width: 32
								height: 32
								onClicked: {
									for (const n of group.modelData.items.slice())
										n.dismiss();
								}
								Icon {
									anchors.centerIn: parent
									name: "close"
									size: 10
								}
							}
						}

						Repeater {
							model: group.modelData.items
							delegate: NotificationCard {
								required property var modelData
								notification: modelData
								x: 8
								width: group.width - 16
								inCenter: true
							}
						}
					}
				}
			}
		}

		// bottom: links, quick actions, brightness
		Column {
			id: bottomArea
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 12
			width: parent.width
			spacing: 8

			Item {
				width: parent.width
				height: 24
				WText {
					x: 16
					text: root.expanded ? "Collapse" : "Expand"
					color: Theme.accentLighter
					font.pixelSize: Theme.fontNormal
					MouseArea {
						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						onClicked: root.expanded = !root.expanded
					}
				}
				WText {
					visible: root.groups.length > 0
					anchors.right: parent.right
					anchors.rightMargin: 16
					text: "Clear all notifications"
					color: Theme.accentLighter
					font.pixelSize: Theme.fontNormal
					MouseArea {
						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						onClicked: Desk.clearNotifications()
					}
				}
			}

			Grid {
				x: 8
				columns: 4
				spacing: 4
				Repeater {
					model: {
						const bt = Bluetooth.defaultAdapter;
						const net = Networking.devices.values.some(d => d.connected);
						const all = [
							{ icon: "globe", label: "Network", on: net, act: () => Desk.open("network", root.bar.screenName) },
							{ icon: "bluetooth", label: bt ? (bt.enabled ? "Bluetooth" : "Not connected") : "Bluetooth", on: !!bt && bt.enabled, act: () => { if (bt) bt.enabled = !bt.enabled; } },
							{ icon: "settings", label: "All settings", on: false, act: () => Desk.openSettings() },
							{ icon: "focus", label: "Focus assist", on: Desk.focusAssist, act: () => Desk.focusAssist = !Desk.focusAssist },
							{ icon: "location", label: "Location", on: false, act: () => {} },
							{ icon: "night-light", label: "Night light", on: root.nightLight, act: () => root.toggleNightLight() },
							{ icon: "snip", label: "Screen snip", on: false, act: () => root.snip() },
							{ icon: "battery-saver", label: "Battery saver", on: false, act: () => Desk.run(["sh", "-c", "command -v powerprofilesctl >/dev/null && powerprofilesctl set power-saver"]) },
							{ icon: "project", label: "Project", on: false, act: () => {} },
							{ icon: "vpn", label: "VPN", on: false, act: () => Desk.run(["sh", "-c", "nm-connection-editor"]) },
							{ icon: "connect", label: "Mobile hotspot", on: false, act: () => {} },
							{ icon: "tablet", label: "Tablet mode", on: false, act: () => {} }
						];
						return root.expanded ? all : all.slice(0, 4);
					}
					delegate: QuickTile {
						id: qt
						required property var modelData
						width: 92
						height: 60
						icon: modelData.icon
						label: modelData.label
						on: modelData.on
						onClicked: qt.modelData.act()
					}
				}
			}

			Row {
				visible: root.brightness >= 0
				x: 12
				spacing: 8
				height: 36
				Icon {
					anchors.verticalCenter: parent.verticalCenter
					name: "brightness"
					size: 16
				}
				Slider10 {
					width: 340
					anchors.verticalCenter: parent.verticalCenter
					value: root.brightness
					onMoved: v => {
						root.brightness = Math.max(0.01, v);
						Desk.run(["brightnessctl", "-q", "set", Math.round(root.brightness * 100) + "%"]);
					}
				}
			}
		}
	}
}
