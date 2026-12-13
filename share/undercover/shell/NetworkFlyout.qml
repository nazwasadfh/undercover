pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking

Flyout {
	id: root
	name: "network"
	implicitWidth: 360
	implicitHeight: Math.min(560, list.contentHeight + 200)

	property var expanded: null
	property string password: ""

	readonly property var entries: {
		const out = [];
		for (const d of Networking.devices.values) {
			if (d.type === DeviceType.Wired && d.connected)
				out.push({ wired: true, device: d, name: "Network", connected: d.connected, strength: 1 });
			else if (d.type === DeviceType.Wifi)
				for (const n of d.networks.values)
					out.push({ wired: false, device: d, network: n, name: n.name, connected: n.connected, known: n.known, strength: n.signalStrength > 1 ? n.signalStrength / 100 : n.signalStrength, secure: n.security !== 0 });
		}
		out.sort((a, b) => (b.connected - a.connected) || (b.wired - a.wired) || (b.strength - a.strength));
		return out.filter((e, i) => e.wired || out.findIndex(o => !o.wired && o.name === e.name) === i);
	}

	ListView {
		id: list
		x: 0
		y: 0
		width: parent.width
		height: parent.height - 172
		clip: true
		model: root.entries
		boundsBehavior: Flickable.StopAtBounds
		delegate: HoverButton {
			id: row
			required property var modelData
			readonly property bool open: root.expanded === modelData.name || modelData.connected
			width: list.width
			height: open ? (modelData.connected ? 104 : (modelData.known || !modelData.secure ? 104 : 140)) : 64
			active: modelData.connected
			hoverEnabled: !open || !modelData.connected
			onClicked: {
				root.password = "";
				root.expanded = root.expanded === row.modelData.name ? null : row.modelData.name;
			}

			Icon {
				x: 16
				y: 14
				size: 20
				name: row.modelData.wired ? "ethernet" : "wifi-" + Math.max(1, Math.min(4, Math.ceil(row.modelData.strength * 4)))
			}
			WText {
				x: 52
				y: 12
				width: parent.width - 64
				text: row.modelData.name
				font.pixelSize: Theme.fontBody
			}
			WText {
				x: 52
				y: 32
				color: Theme.textDim
				text: row.modelData.connected ? (row.modelData.wired ? "Connected" : "Connected, " + (row.modelData.secure ? "secured" : "open")) : (row.modelData.secure ? "Secured" : "Open")
			}
			Row {
				visible: row.open
				anchors.right: parent.right
				anchors.rightMargin: 16
				anchors.bottom: parent.bottom
				anchors.bottomMargin: 14
				spacing: 8
				Rectangle {
					visible: !row.modelData.connected && row.modelData.secure && !row.modelData.known
					width: 200
					height: 32
					color: "#e6ffffff"
					border.color: pass.activeFocus ? Theme.accent : "#999999"
					TextInput {
						id: pass
						anchors.fill: parent
						anchors.margins: 8
						echoMode: TextInput.Password
						font.family: Theme.font
						font.pixelSize: Theme.fontNormal
						color: "#000000"
						onTextChanged: root.password = text
					}
					WText {
						visible: pass.text === ""
						x: 8
						anchors.verticalCenter: parent.verticalCenter
						text: "Enter the network security key"
						color: "#666666"
						font.pixelSize: 11
					}
				}
				Rectangle {
					width: 104
					height: 32
					color: btnArea.pressed ? "#666666" : (btnArea.containsMouse ? "#555555" : "#444444")
					WText {
						anchors.centerIn: parent
						text: row.modelData.connected ? "Disconnect" : "Connect"
					}
					MouseArea {
						id: btnArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: {
							const m = row.modelData;
							if (m.connected)
								(m.wired ? m.device : m.network).disconnect();
							else if (m.wired)
								Desk.run(["nmcli", "device", "connect", m.device.name]);
							else if (m.known || !m.secure)
								m.network.connect();
							else
								m.network.connectWithPsk(root.password);
							root.expanded = null;
						}
					}
				}
			}
		}
	}

	Rectangle {
		y: list.height
		width: parent.width
		height: 1
		color: "#333333"
	}
	WText {
		x: 16
		y: list.height + 14
		text: "Network & Internet settings"
		color: Theme.accentLighter
		font.pixelSize: Theme.fontNormal
		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: {
				Desk.closeAll();
				Desk.run(["sh", "-c", "nm-connection-editor || " + "xdg-open settings://network"]);
			}
		}
	}
	WText {
		x: 16
		y: list.height + 34
		width: parent.width - 32
		color: Theme.textDim
		font.pixelSize: Theme.fontSmall
		text: "Change settings, such as making a connection metered."
	}
	Row {
		x: 8
		y: list.height + 64
		spacing: 4
		QuickTile {
			width: 112
			height: 96
			icon: "wifi-4"
			label: "Wi-Fi"
			on: Networking.wifiEnabled
			onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
		}
		QuickTile {
			width: 112
			height: 96
			icon: "airplane"
			label: "Airplane mode"
			on: !Networking.wifiEnabled && Networking.devices.values.every(d => !d.connected)
			onClicked: {
				Networking.wifiEnabled = !Networking.wifiEnabled;
				Desk.run(["sh", "-c", "command -v rfkill >/dev/null && rfkill toggle bluetooth"]);
			}
		}
		QuickTile {
			width: 112
			height: 96
			icon: "connect"
			label: "Mobile hotspot"
			on: false
		}
	}
}
