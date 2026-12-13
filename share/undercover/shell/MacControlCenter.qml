pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Control Center, under the right end of the menu bar: Wi-Fi, Bluetooth and
// AirDrop; Focus; Stage Manager and Screen Mirroring; the display and sound
// sliders; Now Playing. The Wi-Fi item of the menu bar opens it on the page
// of the networks.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("control", root.bar.screenName) || Desk.isOpen("wifi", root.bar.screenName)
	readonly property int pad: 30
	property string page: "" // "", "wifi"
	property string expanded: ""
	property string password: ""
	property real brightness: -1

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property real volume: sink?.audio?.volume ?? 0
	readonly property bool muted: sink?.audio?.muted ?? false
	readonly property var player: {
		const all = Mpris.players.values;
		return all.find(p => p.isPlaying) ?? all[0] ?? null;
	}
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
		out.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.strength - a.strength));
		return out.filter((e, i) => e.name && out.findIndex(o => o.name === e.name) === i);
	}

	screen: root.bar.screen
	visible: root.shown
	anchors {
		top: true
		right: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 326 + root.pad + 8
	implicitHeight: panel.height + root.pad + 6
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-control"
	WlrLayershell.keyboardFocus: root.shown && root.expanded !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
	color: "transparent"
	mask: Region {
		item: panel
	}

	PwObjectTracker {
		objects: [root.sink]
	}

	onShownChanged: {
		if (root.shown) {
			root.page = Desk.popup === "wifi" ? "wifi" : "";
			root.expanded = "";
			brightnessRead.running = true;
			openAnim.restart();
		}
	}
	Connections {
		target: Desk
		function onPopupChanged() {
			if (Desk.popup === "wifi")
				root.page = "wifi";
			else if (Desk.popup === "control")
				root.page = "";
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

	// ---------------------------------------------------------------- parts
	// a module: a rounded, lighter frosted plate
	component Module: Rectangle {
		radius: 12
		color: Theme.mModule
		border.width: 1
		border.color: Theme.mModuleStroke
	}

	// a round button: blue when on, with a label and a state under or beside
	component Toggle: Item {
		id: tg
		property string icon
		property string label
		property string detail
		property bool on: false
		signal toggled
		width: parent ? parent.width : 140
		height: 38
		Rectangle {
			id: disc
			width: 28
			height: 28
			anchors.verticalCenter: parent.verticalCenter
			radius: 14
			color: tg.on ? Theme.mAccent : "#1f000000"
			Icon {
				anchors.centerIn: parent
				name: tg.on ? tg.icon + "-w" : tg.icon
				size: 14
			}
		}
		Column {
			anchors.left: disc.right
			anchors.leftMargin: 8
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			MText {
				width: parent.width
				text: tg.label
				font.pixelSize: 12
				font.weight: Font.DemiBold
			}
			MText {
				width: parent.width
				visible: tg.detail !== ""
				text: tg.detail
				font.pixelSize: 11
				color: Theme.mTextDim
			}
		}
		MouseArea {
			anchors.fill: parent
			onClicked: tg.toggled()
		}
	}

	// ---------------------------------------------------------------- the panel
	MPanel {
		id: panel
		x: root.pad
		y: 6
		width: 326
		height: (root.page === "" ? main.implicitHeight : wifiPage.implicitHeight) + 20
		radius: 16
		color: Theme.mGlass

		NumberAnimation {
			id: openAnim
			target: panel
			property: "opacity"
			from: 0
			to: 1
			duration: 140
		}

		// ------------------------------------------------------------ main
		Column {
			id: main
			visible: root.page === ""
			x: 10
			y: 10
			width: parent.width - 20
			spacing: 10

			Row {
				spacing: 10
				// Wi-Fi, Bluetooth, AirDrop
				Module {
					width: 153
					height: 146
					Column {
						x: 10
						y: 10
						width: parent.width - 20
						spacing: 6
						Toggle {
							icon: "m-wifi-3"
							label: "Wi-Fi"
							detail: !Networking.wifiEnabled ? "Off" : (root.wifiNow ? root.wifiNow.name : "Not Connected")
							on: Networking.wifiEnabled
							onToggled: root.page = "wifi"
						}
						Toggle {
							readonly property var bt: Bluetooth.defaultAdapter
							icon: "m-bluetooth"
							label: "Bluetooth"
							detail: bt ? (bt.enabled ? "On" : "Off") : "Unavailable"
							on: !!bt && bt.enabled
							onToggled: {
								if (bt)
									bt.enabled = !bt.enabled;
							}
						}
						Toggle {
							icon: "m-airdrop"
							label: "AirDrop"
							detail: "Contacts Only"
							on: false
						}
					}
				}
				Column {
					spacing: 10
					// Focus
					Module {
						width: 143
						height: 68
						Toggle {
							x: 10
							width: parent.width - 20
							anchors.verticalCenter: parent.verticalCenter
							icon: "m-moon"
							label: "Focus"
							detail: Desk.focusAssist ? "Do Not Disturb" : ""
							on: Desk.focusAssist
							onToggled: Desk.focusAssist = !Desk.focusAssist
						}
					}
					Row {
						spacing: 10
						Repeater {
							model: [{ icon: "m-stage", label: "Stage\nManager" }, { icon: "m-mirroring", label: "Screen\nMirroring" }]
							delegate: Module {
								id: small
								required property var modelData
								width: 66.5
								height: 68
								Column {
									anchors.centerIn: parent
									spacing: 4
									Icon {
										anchors.horizontalCenter: parent.horizontalCenter
										name: small.modelData.icon
										size: 18
									}
									MText {
										anchors.horizontalCenter: parent.horizontalCenter
										horizontalAlignment: Text.AlignHCenter
										text: small.modelData.label
										font.pixelSize: 10
										lineHeight: 0.95
									}
								}
							}
						}
					}
				}
			}

			// Display
			Module {
				visible: root.brightness >= 0
				width: parent.width
				height: 62
				MText {
					x: 12
					y: 9
					text: "Display"
					font.pixelSize: 12
					font.weight: Font.DemiBold
				}
				MSlider {
					x: 12
					y: 30
					width: parent.width - 24
					icon: "m-sun"
					value: Math.max(0, root.brightness)
					onMoved: v => {
						root.brightness = Math.max(0.01, v);
						Desk.run(["brightnessctl", "-q", "set", Math.round(root.brightness * 100) + "%"]);
					}
				}
			}

			// Sound
			Module {
				width: parent.width
				height: 62
				MText {
					x: 12
					y: 9
					text: "Sound"
					font.pixelSize: 12
					font.weight: Font.DemiBold
				}
				MSlider {
					x: 12
					y: 30
					width: parent.width - 24
					icon: root.muted || root.volume === 0 ? "m-speaker-off" : "m-speaker"
					value: root.muted ? 0 : root.volume
					onMoved: v => {
						if (root.sink?.audio) {
							root.sink.audio.volume = v;
							root.sink.audio.muted = false;
						}
					}
				}
			}

			// Now Playing
			Module {
				width: parent.width
				height: 64
				Rectangle {
					id: art
					x: 10
					anchors.verticalCenter: parent.verticalCenter
					width: 44
					height: 44
					radius: 8
					color: "#1a000000"
					clip: true
					Image {
						anchors.fill: parent
						source: root.player ? (root.player.trackArtUrl || "") : ""
						fillMode: Image.PreserveAspectCrop
						asynchronous: true
						sourceSize.width: 88
						sourceSize.height: 88
					}
					MText {
						visible: !root.player || !root.player.trackArtUrl
						anchors.centerIn: parent
						text: "♪"
						font.pixelSize: 20
						color: Theme.mTextDim
					}
				}
				Column {
					anchors.left: art.right
					anchors.leftMargin: 10
					anchors.right: controls.left
					anchors.rightMargin: 6
					anchors.verticalCenter: parent.verticalCenter
					MText {
						width: parent.width
						text: root.player ? (root.player.trackTitle || root.player.identity || "Unknown") : "Not Playing"
						font.weight: Font.DemiBold
					}
					MText {
						width: parent.width
						visible: !!root.player
						text: root.player ? (root.player.trackArtist || root.player.identity || "") : ""
						color: Theme.mTextDim
						font.pixelSize: 12
					}
				}
				Row {
					id: controls
					anchors.right: parent.right
					anchors.rightMargin: 10
					anchors.verticalCenter: parent.verticalCenter
					spacing: 4
					opacity: root.player ? 1 : 0.4
					Repeater {
						model: [
							{ icon: "m-previous", act: () => root.player && root.player.canGoPrevious && root.player.previous() },
							{ icon: root.player && root.player.isPlaying ? "m-pause" : "m-play", act: () => root.player && root.player.togglePlaying() },
							{ icon: "m-next", act: () => root.player && root.player.canGoNext && root.player.next() }
						]
						delegate: Rectangle {
							id: ctl
							required property var modelData
							width: 28
							height: 28
							radius: 14
							color: ctlArea.pressed ? "#26000000" : (ctlArea.containsMouse ? "#14000000" : "transparent")
							Icon {
								anchors.centerIn: parent
								name: ctl.modelData.icon
								size: 15
							}
							MouseArea {
								id: ctlArea
								anchors.fill: parent
								hoverEnabled: true
								onClicked: ctl.modelData.act()
							}
						}
					}
				}
			}
		}

		// ------------------------------------------------------------ Wi-Fi
		Column {
			id: wifiPage
			visible: root.page === "wifi"
			x: 10
			y: 10
			width: parent.width - 20
			spacing: 4

			Item {
				width: parent.width
				height: 34
				MText {
					x: 6
					anchors.verticalCenter: parent.verticalCenter
					text: "Wi-Fi"
					font.pixelSize: 15
					font.weight: Font.Bold
				}
				// the switch
				Rectangle {
					id: sw
					anchors.right: parent.right
					anchors.rightMargin: 6
					anchors.verticalCenter: parent.verticalCenter
					width: 38
					height: 22
					radius: 11
					color: Networking.wifiEnabled ? Theme.mAccent : "#26000000"
					Rectangle {
						x: Networking.wifiEnabled ? parent.width - width - 2 : 2
						anchors.verticalCenter: parent.verticalCenter
						width: 18
						height: 18
						radius: 9
						color: "#ffffff"
						Behavior on x {
							NumberAnimation {
								duration: 120
							}
						}
					}
					MouseArea {
						anchors.fill: parent
						onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
					}
				}
			}
			Rectangle {
				width: parent.width
				height: 1
				color: Theme.mSeparator
			}
			MText {
				x: 6
				height: 24
				text: root.networks.length ? "Networks" : (Networking.wifiEnabled ? "No networks found" : "Wi-Fi is off")
				font.pixelSize: 11
				font.weight: Font.DemiBold
				color: Theme.mTextDim
			}
			ListView {
				id: netList
				width: parent.width
				height: Math.min(330, contentHeight)
				clip: true
				model: root.networks
				boundsBehavior: Flickable.StopAtBounds
				ScrollBar.vertical: ScrollBar {
					policy: ScrollBar.AsNeeded
				}
				delegate: Rectangle {
					id: net
					required property var modelData
					readonly property bool open: root.expanded === modelData.name
					readonly property bool needsKey: !modelData.connected && modelData.secure && !modelData.known
					width: netList.width
					height: net.open && net.needsKey ? 74 : 32
					radius: 6
					color: netArea.containsMouse && !net.open ? "#14000000" : "transparent"
					Rectangle {
						x: 4
						y: 3
						width: 26
						height: 26
						radius: 13
						color: net.modelData.connected ? Theme.mAccent : "#1a000000"
						Icon {
							anchors.centerIn: parent
							size: 14
							name: "m-wifi-" + Math.max(1, Math.min(3, Math.ceil(net.modelData.strength * 3))) + (net.modelData.connected ? "-w" : "")
						}
					}
					MText {
						x: 38
						y: 0
						height: 32
						width: parent.width - 70
						text: net.modelData.name
					}
					MText {
						visible: net.modelData.secure
						anchors.right: parent.right
						anchors.rightMargin: 10
						y: 0
						height: 32
						text: "🔒︎"
						font.pixelSize: 10
						color: Theme.mTextDim
					}
					MouseArea {
						id: netArea
						width: parent.width
						height: 32
						hoverEnabled: true
						onClicked: {
							const m = net.modelData;
							if (m.connected)
								m.network.disconnect();
							else if (!net.needsKey)
								m.network.connect();
							else {
								root.password = "";
								root.expanded = net.open ? "" : m.name;
								return;
							}
							root.expanded = "";
						}
					}
					Rectangle {
						visible: net.open && net.needsKey
						x: 38
						y: 36
						width: parent.width - 48
						height: 28
						radius: 6
						color: "#ffffff"
						border.width: pass.activeFocus ? 2 : 1
						border.color: pass.activeFocus ? "#807aaeff" : "#26000000"
						TextInput {
							id: pass
							anchors.fill: parent
							anchors.leftMargin: 8
							anchors.rightMargin: 8
							verticalAlignment: TextInput.AlignVCenter
							echoMode: TextInput.Password
							font.family: Theme.mFont
							font.pixelSize: 13
							color: Theme.mText
							onTextChanged: root.password = text
							onVisibleChanged: if (visible) forceActiveFocus()
							onAccepted: {
								net.modelData.network.connectWithPsk(root.password);
								root.expanded = "";
							}
							Keys.onEscapePressed: root.expanded = ""
						}
						MText {
							visible: pass.text === ""
							x: 8
							anchors.verticalCenter: parent.verticalCenter
							text: "Password"
							color: Theme.mTextFaint
						}
					}
				}
			}
			Rectangle {
				width: parent.width
				height: 1
				color: Theme.mSeparator
			}
			Rectangle {
				width: parent.width
				height: 28
				radius: 6
				color: settingsArea.containsMouse ? "#14000000" : "transparent"
				MText {
					x: 6
					anchors.verticalCenter: parent.verticalCenter
					text: "Wi-Fi Settings…"
				}
				MouseArea {
					id: settingsArea
					anchors.fill: parent
					hoverEnabled: true
					onClicked: {
						Desk.closeAll();
						Desk.run(["sh", "-c", "command -v nm-connection-editor >/dev/null && exec nm-connection-editor"]);
					}
				}
			}
		}
	}
}
