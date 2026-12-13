pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Windows 11 Quick Settings: toggle tiles, brightness and volume, and pages
// for the Wi-Fi networks and the sound output. Opened by the status icons.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("quick", root.bar.screenName)
	readonly property int pad: 40
	property string page: "" // "", "wifi", "sound"
	property bool nightLight: false
	property bool saver: false
	property real brightness: -1
	property string expanded: ""
	property string password: ""

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property real volume: sink?.audio?.volume ?? 0
	readonly property bool muted: sink?.audio?.muted ?? false
	readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
	readonly property var battery: UPower.displayDevice
	readonly property bool hasBattery: !!battery && battery.isLaptopBattery && battery.isPresent
	readonly property real pct: battery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0
	readonly property bool charging: !!battery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)
	readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
	readonly property var wifiNow: {
		if (!root.wifiDevice)
			return null;
		for (const n of root.wifiDevice.networks.values)
			if (n.connected)
				return n;
		return null;
	}
	readonly property var networks: {
		if (!root.wifiDevice)
			return [];
		const out = [];
		for (const n of root.wifiDevice.networks.values)
			out.push({ network: n, name: n.name, connected: n.connected, known: n.known, strength: n.signalStrength > 1 ? n.signalStrength / 100 : n.signalStrength, secure: n.security !== 0 });
		out.sort((a, b) => (b.connected - a.connected) || (b.strength - a.strength));
		return out.filter((e, i) => e.name && out.findIndex(o => o.name === e.name) === i);
	}

	screen: root.bar.screen
	visible: root.shown
	anchors {
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 360 + root.pad + 12
	implicitHeight: panel.height + root.pad + 12
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-quick"
	WlrLayershell.keyboardFocus: root.shown && root.expanded !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
	color: "transparent"
	mask: Region {
		item: panel
	}

	PwObjectTracker {
		objects: [root.sink].concat(root.sinks)
	}

	onShownChanged: {
		if (root.shown) {
			root.page = "";
			root.expanded = "";
			brightnessRead.running = true;
			nightCheck.running = true;
			saverCheck.running = true;
			openAnim.restart();
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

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
	Process {
		id: saverCheck
		command: ["sh", "-c", "command -v powerprofilesctl >/dev/null && powerprofilesctl get"]
		stdout: StdioCollector {
			onStreamFinished: root.saver = this.text.trim() === "power-saver"
		}
	}

	function toggleNightLight() {
		root.nightLight = !root.nightLight;
		Desk.run(["sh", "-c", root.nightLight ? "pgrep -x hyprsunset >/dev/null || setsid -f hyprsunset -t 4500 >/dev/null 2>&1" : "pkill -x hyprsunset"]);
	}
	function toggleSaver() {
		root.saver = !root.saver;
		Desk.run(["sh", "-c", "command -v powerprofilesctl >/dev/null && powerprofilesctl set " + (root.saver ? "power-saver" : "balanced")]);
	}

	// ---------------------------------------------------------------- parts
	// A quick settings tile: a rounded button (split when it has a page),
	// its label under it.
	component Tile: Item {
		id: tile
		property string icon
		property string label
		property bool on: false
		property bool hasPage: false
		signal toggled
		signal opened
		width: 96
		height: 74

		Rectangle {
			id: face
			width: parent.width
			height: 48
			radius: Theme.fRadiusSmall
			color: tile.on ? (mainArea.pressed ? Theme.fAccentPress : (mainArea.containsMouse || pageArea.containsMouse ? Theme.fAccentHover : Theme.fAccent)) : (mainArea.pressed ? "#80f9f9f9" : (mainArea.containsMouse || pageArea.containsMouse ? Theme.fCardHover : Theme.fCard))
			border.width: tile.on ? 0 : 1
			border.color: "#14000000"

			Icon {
				anchors.centerIn: parent
				anchors.horizontalCenterOffset: tile.hasPage ? -14 : 0
				name: tile.icon
				dark: !tile.on
				size: 16
			}
			MouseArea {
				id: mainArea
				width: tile.hasPage ? parent.width - 32 : parent.width
				height: parent.height
				hoverEnabled: true
				onClicked: tile.toggled()
			}
			Rectangle {
				visible: tile.hasPage
				x: parent.width - 32
				y: 12
				width: 1
				height: 24
				color: tile.on ? "#33ffffff" : "#14000000"
			}
			MouseArea {
				id: pageArea
				visible: tile.hasPage
				x: parent.width - 32
				width: 32
				height: parent.height
				hoverEnabled: true
				onClicked: tile.opened()
				Icon {
					anchors.centerIn: parent
					name: "chevron-right"
					dark: !tile.on
					size: 10
				}
			}
		}
		FText {
			anchors.top: face.bottom
			anchors.topMargin: 6
			anchors.horizontalCenter: parent.horizontalCenter
			width: parent.width + 8
			horizontalAlignment: Text.AlignHCenter
			text: tile.label
			font.pixelSize: 12
		}
	}

	component Toggle: Rectangle {
		id: sw
		property bool on: false
		signal toggled
		width: 40
		height: 20
		radius: 10
		color: sw.on ? Theme.fAccent : (swArea.containsMouse ? "#0f000000" : "#05000000")
		border.width: sw.on ? 0 : 1
		border.color: "#8a000000"
		Rectangle {
			x: sw.on ? sw.width - width - 4 : 4
			anchors.verticalCenter: parent.verticalCenter
			width: swArea.containsMouse ? 14 : 12
			height: width
			radius: width / 2
			color: sw.on ? "#ffffff" : "#5f5f5f"
			Behavior on x {
				NumberAnimation {
					duration: 120
					easing.type: Easing.OutCubic
				}
			}
		}
		MouseArea {
			id: swArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: sw.toggled()
		}
	}

	component PageHeader: Item {
		id: ph
		property string title
		width: parent ? parent.width : 0
		height: 48
		FButton {
			id: back
			x: 12
			anchors.verticalCenter: parent.verticalCenter
			width: 32
			height: 32
			onClicked: {
				root.page = "";
				root.expanded = "";
			}
			FIcon {
				anchors.centerIn: parent
				name: "w11-back"
				size: 14
			}
		}
		FText {
			anchors.left: back.right
			anchors.leftMargin: 8
			anchors.verticalCenter: parent.verticalCenter
			text: ph.title
			font.weight: Font.DemiBold
		}
	}

	// ---------------------------------------------------------------- the panel
	FPanel {
		id: panel
		x: root.pad
		y: root.pad
		width: 360
		height: (root.page === "" ? main.implicitHeight : (root.page === "wifi" ? wifiPage.implicitHeight : soundPage.implicitHeight)) + footer.height

		NumberAnimation {
			id: openAnim
			target: panel
			property: "y"
			from: root.pad + 40
			to: root.pad
			duration: 220
			easing.type: Easing.OutCubic
		}

		// ------------------------------------------------------------ main page
		Column {
			id: main
			visible: root.page === ""
			width: parent.width
			topPadding: 24
			bottomPadding: 18
			spacing: 14

			Grid {
				x: 24
				columns: 3
				columnSpacing: 12
				rowSpacing: 8
				Tile {
					icon: root.wifiNow || !root.wifiDevice ? "wifi-4" : "wifi-0"
					label: root.wifiNow ? root.wifiNow.name : "Wi-Fi"
					on: Networking.wifiEnabled
					hasPage: !!root.wifiDevice
					onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
					onOpened: root.page = "wifi"
				}
				Tile {
					readonly property var bt: Bluetooth.defaultAdapter
					icon: "bluetooth"
					label: "Bluetooth"
					on: !!bt && bt.enabled
					onToggled: {
						if (bt)
							bt.enabled = !bt.enabled;
					}
				}
				Tile {
					icon: "airplane"
					label: "Airplane mode"
					on: !Networking.wifiEnabled && Networking.devices.values.every(d => !d.connected)
					onToggled: {
						Networking.wifiEnabled = !Networking.wifiEnabled;
						Desk.run(["sh", "-c", "command -v rfkill >/dev/null && rfkill toggle bluetooth"]);
					}
				}
				Tile {
					icon: "battery-saver"
					label: "Energy saver"
					on: root.saver
					onToggled: root.toggleSaver()
				}
				Tile {
					icon: "night-light"
					label: "Night light"
					on: root.nightLight
					onToggled: root.toggleNightLight()
				}
				Tile {
					icon: "w11-focus"
					label: "Do not disturb"
					on: Desk.focusAssist
					onToggled: Desk.focusAssist = !Desk.focusAssist
				}
			}

			Item {
				width: 1
				height: 2
			}

			// brightness
			Row {
				visible: root.brightness >= 0
				x: 20
				spacing: 10
				height: 32
				Item {
					width: 32
					height: 32
					FIcon {
						anchors.centerIn: parent
						name: "brightness"
						size: 16
					}
				}
				FSlider {
					width: 268
					anchors.verticalCenter: parent.verticalCenter
					value: root.brightness
					onMoved: v => {
						root.brightness = Math.max(0.01, v);
						Desk.run(["brightnessctl", "-q", "set", Math.round(root.brightness * 100) + "%"]);
					}
				}
			}

			// volume
			Row {
				x: 20
				spacing: 10
				height: 32
				FButton {
					width: 32
					height: 32
					onClicked: {
						if (root.sink?.audio)
							root.sink.audio.muted = !root.muted;
					}
					FIcon {
						anchors.centerIn: parent
						size: 16
						name: root.muted || root.volume === 0 ? "volume-mute" : (root.volume < 0.34 ? "volume-1" : (root.volume < 0.67 ? "volume-2" : "volume-3"))
					}
				}
				FSlider {
					width: 226
					anchors.verticalCenter: parent.verticalCenter
					value: root.volume
					onMoved: v => {
						if (root.sink?.audio) {
							root.sink.audio.volume = v;
							root.sink.audio.muted = false;
						}
					}
				}
				FButton {
					id: soundButton
					width: 32
					height: 32
					onClicked: root.page = "sound"
					FIcon {
						anchors.centerIn: parent
						name: "chevron-right"
						size: 10
					}
					Tooltip {
						target: soundButton
						text: "Select a sound output"
						show: soundButton.hovered
					}
				}
			}
		}

		// ------------------------------------------------------------ Wi-Fi page
		Column {
			id: wifiPage
			visible: root.page === "wifi"
			width: parent.width
			topPadding: 8
			bottomPadding: 12

			Item {
				width: parent.width
				height: 48
				PageHeader {
					title: "Wi-Fi"
				}
				Toggle {
					anchors.right: parent.right
					anchors.rightMargin: 20
					anchors.verticalCenter: parent.verticalCenter
					on: Networking.wifiEnabled
					onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
				}
			}
			ListView {
				id: netList
				x: 8
				width: parent.width - 16
				height: Math.min(360, contentHeight)
				clip: true
				model: root.networks
				boundsBehavior: Flickable.StopAtBounds
				spacing: 2
				ScrollBar.vertical: ScrollBar {
					policy: ScrollBar.AsNeeded
				}
				delegate: FButton {
					id: net
					required property var modelData
					readonly property bool open: root.expanded === modelData.name
					readonly property bool needsKey: !modelData.connected && modelData.secure && !modelData.known
					width: netList.width
					height: open ? (needsKey ? 132 : 92) : 52
					active: modelData.connected
					onClicked: {
						root.password = "";
						root.expanded = net.open ? "" : net.modelData.name;
					}
					FIcon {
						x: 14
						y: 16
						size: 18
						name: "wifi-" + Math.max(1, Math.min(4, Math.ceil(net.modelData.strength * 4)))
					}
					Column {
						x: 46
						y: 8
						width: parent.width - 58
						FText {
							width: parent.width
							text: net.modelData.name
							font.pixelSize: 13
						}
						FText {
							width: parent.width
							text: net.modelData.connected ? "Connected, " + (net.modelData.secure ? "secured" : "open") : (net.modelData.secure ? "Secured" : "Open")
							color: Theme.fTextDim
							font.pixelSize: 12
						}
					}
					Rectangle {
						visible: net.open && net.needsKey
						x: 46
						y: 54
						width: parent.width - 58
						height: 32
						radius: Theme.fRadiusSmall
						color: "#ffffff"
						border.width: 1
						border.color: pass.activeFocus ? Theme.fAccent : Theme.fControlStroke
						TextInput {
							id: pass
							anchors.fill: parent
							anchors.leftMargin: 10
							anchors.rightMargin: 10
							verticalAlignment: TextInput.AlignVCenter
							echoMode: TextInput.Password
							font.family: Theme.fFont
							font.pixelSize: 13
							color: Theme.fText
							onTextChanged: root.password = text
							onAccepted: connect.clicked(null)
						}
						FText {
							visible: pass.text === ""
							x: 10
							anchors.verticalCenter: parent.verticalCenter
							text: "Enter the network security key"
							color: Theme.fTextDim
							font.pixelSize: 13
						}
					}
					HoverButton {
						id: connect
						visible: net.open
						anchors.right: parent.right
						anchors.rightMargin: 12
						anchors.bottom: parent.bottom
						anchors.bottomMargin: 10
						width: 120
						height: 30
						radius: Theme.fRadiusSmall
						baseColor: net.modelData.connected ? Theme.fCard : Theme.fAccent
						hoverColor: net.modelData.connected ? Theme.fCardHover : Theme.fAccentHover
						pressColor: net.modelData.connected ? "#80f9f9f9" : Theme.fAccentPress
						border.width: net.modelData.connected ? 1 : 0
						border.color: "#14000000"
						onClicked: {
							const m = net.modelData;
							if (m.connected)
								m.network.disconnect();
							else if (!net.needsKey)
								m.network.connect();
							else
								m.network.connectWithPsk(root.password);
							root.expanded = "";
						}
						FText {
							anchors.centerIn: parent
							text: net.modelData.connected ? "Disconnect" : "Connect"
							color: net.modelData.connected ? Theme.fText : "#ffffff"
							font.pixelSize: 13
						}
					}
				}
			}
			FText {
				visible: root.networks.length === 0
				x: 24
				height: 40
				text: Networking.wifiEnabled ? "No Wi-Fi networks found" : "Wi-Fi is turned off"
				color: Theme.fTextDim
				font.pixelSize: 13
			}
			Item {
				width: 1
				height: 8
			}
			FButton {
				x: 12
				width: parent.width - 24
				height: 32
				onClicked: {
					Desk.closeAll();
					Desk.run(["sh", "-c", "nm-connection-editor || xdg-open settings://network"]);
				}
				FText {
					x: 12
					anchors.verticalCenter: parent.verticalCenter
					text: "More Wi-Fi settings"
					color: Theme.fAccentText
					font.pixelSize: 13
				}
			}
		}

		// ------------------------------------------------------------ sound page
		Column {
			id: soundPage
			visible: root.page === "sound"
			width: parent.width
			topPadding: 8
			bottomPadding: 12
			spacing: 2

			PageHeader {
				title: "Sound output"
			}
			Repeater {
				model: root.sinks
				delegate: FButton {
					id: out
					required property var modelData
					readonly property bool current: root.sink === modelData
					x: 8
					width: soundPage.width - 16
					height: 44
					active: out.current
					onClicked: Pipewire.preferredDefaultAudioSink = out.modelData
					Rectangle {
						visible: out.current
						x: 0
						anchors.verticalCenter: parent.verticalCenter
						width: 3
						height: 16
						radius: 1.5
						color: Theme.fAccent
					}
					FIcon {
						x: 16
						anchors.verticalCenter: parent.verticalCenter
						name: "volume-3"
						size: 16
					}
					FText {
						x: 46
						width: parent.width - 56
						anchors.verticalCenter: parent.verticalCenter
						text: out.modelData.description || out.modelData.nickname || out.modelData.name
						font.pixelSize: 13
					}
				}
			}
			FText {
				visible: root.sinks.length === 0
				x: 24
				height: 40
				text: "No audio output device is installed"
				color: Theme.fTextDim
				font.pixelSize: 13
			}
		}

		// ------------------------------------------------------------ footer
		Rectangle {
			id: footer
			anchors.bottom: parent.bottom
			anchors.left: parent.left
			anchors.right: parent.right
			anchors.margins: 1
			height: 48
			color: Theme.fFooter
			bottomLeftRadius: Theme.fRadius - 1
			bottomRightRadius: Theme.fRadius - 1
			Rectangle {
				width: parent.width
				height: 1
				color: Theme.fDivider
			}
			Row {
				visible: root.hasBattery
				x: 20
				anchors.verticalCenter: parent.verticalCenter
				spacing: 8
				FIcon {
					anchors.verticalCenter: parent.verticalCenter
					size: 16
					name: root.charging ? "battery-charging" : "battery-" + Math.round(root.pct * 10) * 10
				}
				FText {
					anchors.verticalCenter: parent.verticalCenter
					text: Math.round(root.pct * 100) + "%"
					font.pixelSize: 12
				}
			}
			Row {
				anchors.right: parent.right
				anchors.rightMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				spacing: 4
				FButton {
					width: 32
					height: 32
					FIcon {
						anchors.centerIn: parent
						name: "w11-edit"
						size: 14
					}
				}
				FButton {
					id: settingsButton
					width: 32
					height: 32
					onClicked: Desk.openSettings()
					FIcon {
						anchors.centerIn: parent
						name: "w11-settings"
						size: 16
					}
					Tooltip {
						target: settingsButton
						text: "All settings"
						show: settingsButton.hovered
					}
				}
			}
		}
	}
}
