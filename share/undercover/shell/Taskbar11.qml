pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking

// The Windows 11 taskbar: light acrylic, the buttons and apps in the middle,
// the status icons, clock and notifications on the right.
PanelWindow {
	id: bar
	required property var modelData
	readonly property string screenName: modelData.name

	screen: modelData
	WlrLayershell.namespace: "undercover-taskbar"
	WlrLayershell.layer: WlrLayer.Top
	anchors {
		left: true
		right: true
		bottom: true
	}
	implicitHeight: Theme.fTaskbarHeight
	exclusiveZone: Theme.fTaskbarHeight
	color: "transparent"

	Rectangle {
		anchors.fill: parent
		color: Theme.fTaskbar
		Rectangle {
			width: parent.width
			height: 1
			color: Theme.fTaskbarEdge
		}
	}

	// shared look of the taskbar's buttons
	component BarButton: HoverButton {
		radius: Theme.fRadiusSmall
		hoverColor: Theme.fTaskHover
		pressColor: "#66ffffff"
		activeColor: Theme.fTaskActive
		border.width: active || hovered ? 1 : 0
		border.color: "#0f000000"
	}

	// ---------------------------------------------------------------- the middle
	Row {
		id: middle
		anchors.centerIn: parent
		height: 40
		spacing: 4

		BarButton {
			id: startButton
			width: 40
			height: 40
			active: Desk.isOpen("start", bar.screenName)
			onClicked: Desk.toggle("start", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: "w11-start"
				size: startButton.pressed ? 20 : 22
			}
			Tooltip {
				target: startButton
				text: "Start"
				show: startButton.hovered && !startButton.active
			}
		}

		// the search box (23H2)
		Rectangle {
			id: searchBox
			readonly property bool searching: Desk.isOpen("search", bar.screenName)
			anchors.verticalCenter: parent.verticalCenter
			width: 208
			height: 34
			radius: 17
			color: searchArea.containsMouse || searchBox.searching ? "#ffffff" : "#d9ffffff"
			border.width: 1
			border.color: searchBox.searching ? Theme.fAccent : "#1a000000"

			FIcon {
				id: searchIcon
				x: 12
				anchors.verticalCenter: parent.verticalCenter
				name: "w11-search"
				size: 16
			}
			FText {
				anchors.left: searchIcon.right
				anchors.leftMargin: 10
				anchors.right: parent.right
				anchors.rightMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				text: "Search"
				color: Theme.fTextDim
			}
			MouseArea {
				id: searchArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: Desk.toggle("search", bar.screenName)
			}
		}

		BarButton {
			id: taskViewButton
			width: 40
			height: 40
			active: Desk.isOpen("taskview", bar.screenName)
			onClicked: Desk.toggle("taskview", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: "w11-taskview"
				size: 20
			}
			Tooltip {
				target: taskViewButton
				text: "Task View"
				show: taskViewButton.hovered && !taskViewButton.active
			}
		}

		Repeater {
			model: Desk.taskItems
			delegate: TaskApp11 {
				required property var modelData
				item: modelData
				bar: bar
				height: 40
			}
		}
	}

	// ---------------------------------------------------------------- the right
	Row {
		id: right
		anchors.right: parent.right
		anchors.rightMargin: 0
		height: parent.height
		spacing: 2

		BarButton {
			id: chevron
			anchors.verticalCenter: parent.verticalCenter
			width: 28
			height: 40
			active: Desk.isOpen("tray", bar.screenName)
			visible: SystemTray.items.values.length > 0
			onClicked: Desk.toggle("tray", bar.screenName)
			FIcon {
				anchors.centerIn: parent
				name: "chevron-up"
				size: 12
			}
			Tooltip {
				target: chevron
				text: "Show hidden icons"
				show: chevron.hovered && !chevron.active
			}
		}

		// A screen recording from your own shell (wf-recorder): a click stops it
		BarButton {
			id: recButton
			anchors.verticalCenter: parent.verticalCenter
			visible: Recorder.active
			width: recRow.implicitWidth + 16
			height: 40
			onClicked: Recorder.stop()
			Row {
				id: recRow
				anchors.centerIn: parent
				spacing: 6
				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: 12
					height: 12
					radius: 6
					color: "#c42b1c"
					opacity: Recorder.stopping ? 0.4 : 1
					Rectangle {
						anchors.centerIn: parent
						width: 4
						height: 4
						radius: 1
						color: "#ffffff"
					}
				}
				FText {
					anchors.verticalCenter: parent.verticalCenter
					text: Recorder.elapsed
					font.pixelSize: 12
					font.features: { "tnum": 1 }
				}
			}
			Tooltip {
				target: recButton
				show: recButton.hovered
				text: Recorder.stopping ? "Saving the recording…" : "Recording " + Recorder.elapsed + "\nSelect to stop recording"
			}
		}

		BarButton {
			id: langButton
			anchors.verticalCenter: parent.verticalCenter
			visible: Desk.layoutShort !== ""
			width: Math.max(36, langCol.implicitWidth + 14)
			height: 40
			Column {
				id: langCol
				anchors.centerIn: parent
				FText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Desk.layoutShort
					font.pixelSize: 12
				}
				FText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Desk.layoutRegion
					font.pixelSize: 12
				}
			}
			Tooltip {
				target: langButton
				show: langButton.hovered
				text: Desk.layoutName + "\nTo switch input methods, press Windows key + Space."
			}
		}

		// network, volume and battery: one button that opens Quick Settings
		BarButton {
			id: status
			readonly property var dev: {
				let best = null;
				for (const d of Networking.devices.values)
					if (d.connected && (!best || d.type === DeviceType.Wired))
						best = d;
				return best;
			}
			readonly property var wifi: {
				if (!dev || dev.type !== DeviceType.Wifi)
					return null;
				for (const n of dev.networks.values)
					if (n.connected)
						return n;
				return null;
			}
			readonly property var sink: Pipewire.defaultAudioSink
			readonly property real volume: sink?.audio?.volume ?? 0
			readonly property bool muted: sink?.audio?.muted ?? false
			readonly property var battery: UPower.displayDevice
			readonly property bool hasBattery: !!battery && battery.isLaptopBattery && battery.isPresent
			readonly property real pct: battery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0
			readonly property bool charging: !!battery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)

			anchors.verticalCenter: parent.verticalCenter
			width: statusRow.implicitWidth + 20
			height: 40
			active: Desk.isOpen("quick", bar.screenName)
			onClicked: Desk.toggle("quick", bar.screenName)
			PwObjectTracker {
				objects: [status.sink]
			}
			Row {
				id: statusRow
				anchors.centerIn: parent
				spacing: 10
				FIcon {
					size: 16
					name: {
						const d = status.dev;
						if (!d)
							return "network-off";
						if (d.type === DeviceType.Wired)
							return "ethernet";
						const s = status.wifi ? status.wifi.signalStrength : 1;
						return "wifi-" + Math.max(1, Math.min(4, Math.ceil((s > 1 ? s / 100 : s) * 4)));
					}
				}
				FIcon {
					size: 16
					name: status.muted || status.volume === 0 ? "volume-mute" : (status.volume < 0.34 ? "volume-1" : (status.volume < 0.67 ? "volume-2" : "volume-3"))
				}
				FIcon {
					visible: status.hasBattery
					size: 16
					name: status.charging ? "battery-charging" : "battery-" + Math.round(status.pct * 10) * 10
				}
			}
			MouseArea {
				anchors.fill: parent
				acceptedButtons: Qt.NoButton
				onWheel: w => {
					if (status.sink?.audio)
						status.sink.audio.volume = Math.max(0, Math.min(1, status.volume + (w.angleDelta.y > 0 ? 0.02 : -0.02)));
				}
			}
			Tooltip {
				target: status
				show: status.hovered && !status.active
				text: {
					const lines = [];
					lines.push(status.dev ? (status.wifi ? status.wifi.name : "Network") + "\nInternet access" : "Not connected");
					lines.push("Speakers: " + (status.muted ? "Muted" : Math.round(status.volume * 100) + "%"));
					if (status.hasBattery)
						lines.push("Battery status: " + Math.round(status.pct * 100) + "% " + (status.charging ? "available (plugged in)" : "remaining"));
					return lines.join("\n");
				}
			}
		}

		// clock and notifications
		BarButton {
			id: clockButton
			anchors.verticalCenter: parent.verticalCenter
			width: clockCol.implicitWidth + bell.width + 26
			height: 40
			active: Desk.isOpen("action", bar.screenName)
			onClicked: Desk.toggle("action", bar.screenName)
			Column {
				id: clockCol
				x: 10
				anchors.verticalCenter: parent.verticalCenter
				spacing: 0
				FText {
					anchors.right: parent.right
					text: Qt.formatTime(Desk.clock.date, "HH:mm")
					font.pixelSize: 12
				}
				FText {
					anchors.right: parent.right
					text: Qt.formatDate(Desk.clock.date, Qt.locale().dateFormat(Locale.ShortFormat).replace(/\byy\b/, "yyyy"))
					font.pixelSize: 12
				}
			}
			// the bell, or the number of new notifications
			Item {
				id: bell
				anchors.right: parent.right
				anchors.rightMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				width: 18
				height: 18
				FIcon {
					visible: Desk.unread === 0
					anchors.centerIn: parent
					name: Desk.focusAssist ? "focus" : "w11-bell"
					size: 16
				}
				Rectangle {
					visible: Desk.unread > 0
					anchors.centerIn: parent
					width: 18
					height: 18
					radius: 9
					color: Theme.fAccent
					FText {
						anchors.centerIn: parent
						text: Desk.unread > 9 ? "9+" : Desk.unread
						color: "#ffffff"
						font.pixelSize: 10
						font.weight: Font.DemiBold
					}
				}
			}
			Tooltip {
				target: clockButton
				show: clockButton.hovered && !clockButton.active
				text: Qt.formatDate(Desk.clock.date, "dddd, MMMM d, yyyy") + "\n" + (Desk.unread > 0 ? Desk.unread + " new notification" + (Desk.unread > 1 ? "s" : "") : "No new notifications")
			}
		}

		// show desktop: a sliver at the far right
		HoverButton {
			width: 10
			height: parent.height
			hoverColor: "transparent"
			pressColor: "transparent"
			onClicked: Desk.showDesktop()
			Rectangle {
				visible: parent.hovered
				anchors.left: parent.left
				anchors.leftMargin: 4
				anchors.verticalCenter: parent.verticalCenter
				width: 1
				height: 16
				color: "#8a8a8a"
			}
		}
	}

	// ---------------------------------------------------------------- hidden icons
	PopupWindow {
		id: tray
		readonly property int cols: Math.min(4, Math.max(1, SystemTray.items.values.length))
		anchor.item: chevron
		anchor.edges: Edges.Top
		anchor.gravity: Edges.Top
		anchor.margins.top: -10
		implicitWidth: tray.cols * 40 + 12
		implicitHeight: Math.ceil(SystemTray.items.values.length / tray.cols) * 40 + 12
		color: "transparent"
		visible: Desk.isOpen("tray", bar.screenName) && SystemTray.items.values.length > 0

		HyprlandFocusGrab {
			active: tray.visible
			windows: [tray, bar]
			onCleared: Desk.closeAll()
		}

		Rectangle {
			anchors.fill: parent
			radius: Theme.fRadius
			color: "#f7f3f3f3"
			border.width: 1
			border.color: Theme.fStroke
			Grid {
				x: 6
				y: 6
				columns: tray.cols
				Repeater {
					model: SystemTray.items.values
					delegate: FButton {
						id: cell
						required property var modelData
						width: 40
						height: 40
						acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
						onClicked: m => {
							if (m.button === Qt.RightButton || cell.modelData.onlyMenu) {
								const p = cell.mapToItem(tray.contentItem, m.x, m.y);
								cell.modelData.display(tray, p.x, p.y);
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
}
