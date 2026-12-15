pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking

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
	implicitHeight: Theme.taskbarHeight
	exclusiveZone: Theme.taskbarHeight
	color: Theme.taskbar

	// ---------------------------------------------------------------- left side
	Row {
		id: left
		anchors.left: parent.left
		height: parent.height

		// Start
		HoverButton {
			id: startButton
			width: Theme.taskButtonWidth
			height: parent.height
			active: Desk.isOpen("start", bar.screenName) || Desk.isOpen("search", bar.screenName)
			onClicked: Desk.toggle("start", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: startButton.hovered || startButton.active ? "start-hover" : "start"
				size: 16
			}
		}

		// Search box
		Rectangle {
			id: searchBox
			readonly property bool searching: Desk.isOpen("search", bar.screenName)
			width: 344
			height: parent.height
			color: searchBox.searching ? "#ffffff" : (searchArea.containsMouse ? "#ffffff" : "#f2f2f2")
			border.width: 1
			border.color: searchBox.searching ? Theme.accent : (searchArea.containsMouse ? "#ffffff" : "#e6e6e6")

			Icon {
				id: searchIcon
				anchors.left: parent.left
				anchors.leftMargin: 13
				anchors.verticalCenter: parent.verticalCenter
				name: "search-dark"
				size: 16
			}
			WText {
				id: searchLabel
				anchors.left: searchIcon.right
				anchors.leftMargin: 13
				anchors.right: parent.right
				anchors.rightMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				text: Desk.searchText !== "" ? Desk.searchText : "Type here to search"
				color: Desk.searchText !== "" ? "#000000" : "#4d4d4d"
				font.pixelSize: Theme.fontBody
			}
			// fake caret while the search pane has the keyboard
			Rectangle {
				visible: searchBox.searching && caretBlink.on
				x: Desk.searchText !== "" ? searchLabel.x + searchLabel.contentWidth + 1 : searchLabel.x
				anchors.verticalCenter: parent.verticalCenter
				width: 1
				height: 18
				color: "#000000"
			}
			Timer {
				id: caretBlink
				property bool on: true
				interval: 530
				repeat: true
				running: searchBox.searching
				onTriggered: on = !on
			}
			MouseArea {
				id: searchArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: Desk.toggle("search", bar.screenName)
			}
		}

		// Task View
		HoverButton {
			id: taskViewButton
			width: Theme.taskButtonWidth
			height: parent.height
			active: Desk.isOpen("taskview", bar.screenName)
			onClicked: Desk.toggle("taskview", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: "taskview"
				size: 18
			}
			Tooltip {
				target: taskViewButton
				text: "Task View"
				show: taskViewButton.hovered
			}
		}

		// Pinned and running apps
		Repeater {
			model: Desk.taskItems
			delegate: TaskApp {
				required property var modelData
				item: modelData
				bar: bar
				height: left.height
			}
		}
	}

	// ---------------------------------------------------------------- notification area
	Row {
		id: right
		anchors.right: parent.right
		height: parent.height

		HoverButton {
			id: chevron
			width: 24
			height: parent.height
			active: Desk.isOpen("tray", bar.screenName)
			visible: SystemTray.items.values.length > 0
			onClicked: Desk.toggle("tray", bar.screenName)
			Icon {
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
		HoverButton {
			id: recButton
			visible: Recorder.active
			width: recRow.implicitWidth + 14
			height: parent.height
			onClicked: Recorder.stop()
			Row {
				id: recRow
				anchors.centerIn: parent
				spacing: 6
				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: 10
					height: 10
					radius: 5
					color: "#e81123"
					opacity: Recorder.stopping ? 0.4 : 1
				}
				WText {
					anchors.verticalCenter: parent.verticalCenter
					text: Recorder.elapsed
					font.features: { "tnum": 1 }
				}
			}
			Tooltip {
				target: recButton
				show: recButton.hovered
				text: Recorder.stopping ? "Saving the recording…" : "Recording " + Recorder.elapsed + "\nSelect to stop recording"
			}
		}

		// Network
		HoverButton {
			id: netButton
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
			width: 26
			height: parent.height
			active: Desk.isOpen("network", bar.screenName)
			onClicked: Desk.toggle("network", bar.screenName)
			Icon {
				anchors.centerIn: parent
				size: 16
				name: {
					const d = netButton.dev;
					if (!d)
						return "network-off";
					if (d.type === DeviceType.Wired)
						return "ethernet";
					const s = netButton.wifi ? netButton.wifi.signalStrength : 1;
					return "wifi-" + Math.max(1, Math.min(4, Math.ceil((s > 1 ? s / 100 : s) * 4)));
				}
			}
			Tooltip {
				target: netButton
				show: netButton.hovered && !netButton.active
				text: {
					const d = netButton.dev;
					if (!d)
						return "Not connected\nNo connections available";
					const name = netButton.wifi ? netButton.wifi.name : "Network";
					return name + "\nInternet access";
				}
			}
		}

		// Volume
		HoverButton {
			id: volButton
			readonly property var sink: Pipewire.defaultAudioSink
			readonly property real volume: sink?.audio?.volume ?? 0
			readonly property bool muted: sink?.audio?.muted ?? false
			width: 26
			height: parent.height
			active: Desk.isOpen("volume", bar.screenName)
			onClicked: Desk.toggle("volume", bar.screenName)
			PwObjectTracker {
				objects: [volButton.sink]
			}
			Icon {
				anchors.centerIn: parent
				size: 16
				name: volButton.muted || volButton.volume === 0 ? "volume-mute" : (volButton.volume < 0.34 ? "volume-1" : (volButton.volume < 0.67 ? "volume-2" : "volume-3"))
			}
			MouseArea {
				anchors.fill: parent
				acceptedButtons: Qt.NoButton
				onWheel: w => {
					if (volButton.sink?.audio)
						volButton.sink.audio.volume = Math.max(0, Math.min(1, volButton.volume + (w.angleDelta.y > 0 ? 0.02 : -0.02)));
				}
			}
			Tooltip {
				target: volButton
				show: volButton.hovered && !volButton.active
				text: "Speakers: " + (volButton.muted ? "Muted" : Math.round(volButton.volume * 100) + "%")
			}
		}

		// Battery
		HoverButton {
			id: batButton
			readonly property var dev: UPower.displayDevice
			readonly property bool present: dev && dev.isLaptopBattery && dev.isPresent
			readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) : 0
			readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
			visible: present
			width: 26
			height: parent.height
			active: Desk.isOpen("battery", bar.screenName)
			onClicked: Desk.toggle("battery", bar.screenName)
			Icon {
				anchors.centerIn: parent
				size: 16
				name: batButton.charging ? "battery-charging" : "battery-" + Math.round(batButton.pct * 10) * 10
			}
			Tooltip {
				target: batButton
				show: batButton.hovered && !batButton.active
				text: Math.round(batButton.pct * 100) + "% " + (batButton.charging ? "available (plugged in)" : "remaining")
			}
		}

		// Keyboard layout
		HoverButton {
			id: langButton
			visible: Desk.layoutShort !== ""
			width: Math.max(34, langCol.implicitWidth + 12)
			height: parent.height
			Column {
				id: langCol
				anchors.centerIn: parent
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Desk.layoutShort
					font.pixelSize: Theme.fontNormal
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Desk.layoutRegion
					font.pixelSize: Theme.fontNormal
				}
			}
			Tooltip {
				target: langButton
				show: langButton.hovered
				text: Desk.layoutName + "\nTo switch, press Windows key+Space."
			}
		}

		// Clock
		HoverButton {
			id: clockButton
			width: clockCol.implicitWidth + 16
			height: parent.height
			active: Desk.isOpen("calendar", bar.screenName)
			onClicked: Desk.toggle("calendar", bar.screenName)
			Column {
				id: clockCol
				anchors.centerIn: parent
				spacing: 1
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Qt.formatTime(Desk.clock.date, "HH:mm")
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Qt.formatDate(Desk.clock.date, Qt.locale().dateFormat(Locale.ShortFormat).replace(/\byy\b/, "yyyy"))
				}
			}
			Tooltip {
				target: clockButton
				show: clockButton.hovered && !clockButton.active
				text: Qt.formatDate(Desk.clock.date, "dddd, d MMMM yyyy")
			}
		}

		// Action center
		HoverButton {
			id: acButton
			width: 40
			height: parent.height
			active: Desk.isOpen("action", bar.screenName)
			onClicked: Desk.toggle("action", bar.screenName)
			Icon {
				id: acIcon
				anchors.centerIn: parent
				size: 18
				name: Desk.unread > 0 ? "notifications-new" : "notifications"
			}
			Rectangle {
				visible: Desk.unread > 0
				x: acIcon.x + acIcon.width - 7
				y: acIcon.y + acIcon.height - 8
				width: Math.max(14, badge.implicitWidth + 6)
				height: 14
				radius: 7
				color: "#ffffff"
				border.color: Theme.taskbar
				WText {
					id: badge
					anchors.centerIn: parent
					text: Desk.unread > 9 ? "9+" : Desk.unread
					color: "#000000"
					font.pixelSize: 9
					font.bold: true
				}
			}
			Tooltip {
				target: acButton
				show: acButton.hovered && !acButton.active
				text: Desk.unread > 0 ? Desk.unread + " new notification" + (Desk.unread > 1 ? "s" : "") : "No new notifications"
			}
		}

		// Show desktop
		Item {
			width: 8
			height: parent.height
			Rectangle {
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				width: 1
				height: parent.height
				color: "#5a5a5a"
			}
			HoverButton {
				anchors.fill: parent
				anchors.leftMargin: 1
				onClicked: Desk.showDesktop()
			}
		}
	}

	// ---------------------------------------------------------------- small flyouts
	TrayFlyout {
		bar: bar
		anchorItem: chevron
	}
	VolumeFlyout {
		bar: bar
		anchorItem: volButton
	}
	NetworkFlyout {
		bar: bar
		anchorItem: netButton
	}
	BatteryFlyout {
		bar: bar
		anchorItem: batButton
	}
}
