pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Networking

// The macOS menu bar: the Apple menu, the app in front and its menus on the
// left; the menu extras, Control Center, Spotlight and the clock on the right.
// As on macOS Tahoe it has no background of its own: the text is white over a
// dark wallpaper and black over a light one.
PanelWindow {
	id: bar
	required property var modelData
	readonly property string screenName: modelData.name

	screen: modelData
	WlrLayershell.namespace: "undercover-menubar"
	WlrLayershell.layer: WlrLayer.Top
	anchors {
		top: true
		left: true
		right: true
	}
	implicitHeight: Theme.mMenuBarHeight
	exclusiveZone: Theme.mMenuBarHeight
	color: "transparent"

	readonly property bool menuOpen: Desk.popup === "menu" && Desk.popupScreen === bar.screenName
	readonly property string app: Desk.activeAppName
	readonly property bool finder: bar.app === "Finder"
	readonly property var appEntry: Desk.activeToplevel && Desk.activeToplevel.activated ? DesktopEntries.heuristicLookup(Desk.activeToplevel.appId) : null
	readonly property var store: {
		for (const id of ["org.gnome.Software", "org.kde.discover", "org.manjaro.pamac.manager", "pamac-manager", "io.github.kolunmi.Bazaar", "com.github.tchx84.Flatseal"]) {
			const e = DesktopEntries.byId(id);
			if (e)
				return e;
		}
		return Desk.firstWithCategory(["PackageManager"], []);
	}

	function clickMenu(name) {
		if (bar.menuOpen && Desk.menuName === name) {
			Desk.closeAll();
			return;
		}
		Desk.menuName = name;
		Desk.open("menu", bar.screenName);
	}
	// with a menu open, moving along the bar opens the menu under the pointer
	function hoverMenu(name) {
		if (bar.menuOpen && Desk.menuName !== name)
			Desk.menuName = name;
	}

	// ---------------------------------------------------------------- menus
	readonly property var appleMenu: [
		{ text: "About This Mac", act: () => Desk.open("about", bar.screenName) },
		{ separator: true },
		{ text: "System Settings…", act: Desk.settingsApp ? () => Desk.openSettings() : null },
		{ text: "App Store…", act: bar.store ? () => Desk.launch(bar.store) : null },
		{ separator: true },
		{ text: "Recent Items", header: true },
	].concat(Desk.recent.slice(0, 4).map(r => ({ text: r.name, act: () => Desk.run(["xdg-open", r.href]) }))).concat([
		{ separator: true },
		{ text: "Force Quit " + (bar.finder ? "" : bar.app) + "…", shortcut: "⌥⌘⎋", act: bar.finder ? null : () => Desk.closeActive() },
		{ separator: true },
		{ text: "Sleep", act: () => Desk.power("suspend") },
		{ text: "Restart…", act: () => Desk.power("reboot") },
		{ text: "Shut Down…", act: () => Desk.power("poweroff") },
		{ separator: true },
		{ text: "Lock Screen", shortcut: "⌃⌘Q", act: () => Desk.power("lock") },
		{ text: "Log Out " + Desk.fullName + "…", shortcut: "⇧⌘Q", act: Quickshell.env("XDG_SESSION_ID") ? () => Desk.run(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID")]) : null }
	])

	readonly property var appMenu: [
		{ text: "About " + bar.app, act: null },
		{ separator: true },
		{ text: "Settings…", shortcut: "⌘,", act: () => Desk.sendShortcut("CTRL", "comma") },
		{ separator: true },
		{ text: "Hide " + bar.app, shortcut: "⌘H", act: bar.finder ? null : () => Desk.minimizeActive() },
		{ separator: true },
		{ text: "Quit " + bar.app, shortcut: "⌘Q", act: bar.finder ? null : () => Desk.closeActive() }
	]

	readonly property var menus: ({
		File: [
			{ text: bar.finder ? "New Finder Window" : "New Window", shortcut: "⌘N", act: () => {
					if (bar.finder)
						Desk.run(["xdg-open", Quickshell.env("HOME")]);
					else if (bar.appEntry)
						bar.appEntry.execute();
				} },
			{ text: "New Tab", shortcut: "⌘T", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "T") },
			{ text: "Open…", shortcut: "⌘O", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "O") },
			{ separator: true },
			{ text: "Close Window", shortcut: "⌘W", act: bar.finder ? null : () => Desk.closeActive() },
			{ text: "Save", shortcut: "⌘S", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "S") },
			{ separator: true },
			{ text: "Print…", shortcut: "⌘P", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "P") }
		],
		Edit: [
			{ text: "Undo", shortcut: "⌘Z", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "Z") },
			{ text: "Redo", shortcut: "⇧⌘Z", act: bar.finder ? null : () => Desk.sendShortcut("CTRL SHIFT", "Z") },
			{ separator: true },
			{ text: "Cut", shortcut: "⌘X", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "X") },
			{ text: "Copy", shortcut: "⌘C", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "C") },
			{ text: "Paste", shortcut: "⌘V", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "V") },
			{ text: "Select All", shortcut: "⌘A", act: bar.finder ? null : () => Desk.sendShortcut("CTRL", "A") },
			{ separator: true },
			{ text: "Find…", shortcut: "⌘F", act: bar.finder ? () => Desk.open("spotlight", bar.screenName) : () => Desk.sendShortcut("CTRL", "F") },
			{ separator: true },
			{ text: "Emoji & Symbols", shortcut: "fn E", act: null }
		],
		View: [
			{ text: "Show Tab Bar", act: null },
			{ text: "Show Sidebar", shortcut: "⌃⌘S", act: null },
			{ separator: true },
			{ text: "Enter Full Screen", shortcut: "fn F", act: bar.finder ? null : () => Desk.fullscreenActive() }
		],
		Go: [
			{ text: "Back", shortcut: "⌘[", act: null },
			{ text: "Forward", shortcut: "⌘]", act: null },
			{ separator: true },
			{ text: "Recents", shortcut: "⇧⌘F", act: () => Desk.run(["xdg-open", "recent:///"]) },
			{ text: "Documents", shortcut: "⇧⌘O", act: () => Desk.openPath("DOCUMENTS") },
			{ text: "Desktop", shortcut: "⇧⌘D", act: () => Desk.openPath("DESKTOP") },
			{ text: "Downloads", shortcut: "⌥⌘L", act: () => Desk.openPath("DOWNLOAD") },
			{ text: "Home", shortcut: "⇧⌘H", act: () => Desk.run(["xdg-open", Quickshell.env("HOME")]) },
			{ text: "Applications", shortcut: "⇧⌘A", act: () => Desk.open("launchpad", bar.screenName) },
			{ separator: true },
			{ text: "Go to Folder…", shortcut: "⇧⌘G", act: () => Desk.open("spotlight", bar.screenName) }
		],
		Window: [
			{ text: "Minimize", shortcut: "⌘M", act: bar.finder ? null : () => Desk.minimizeActive() },
			{ text: "Zoom", act: bar.finder ? null : () => Desk.zoomActive() },
			{ separator: true },
			{ text: "Bring All to Front", act: () => {
					for (const w of Desk.minimizedWindows)
						Desk.restore(w);
				} }
		],
		Help: [
			{ text: bar.app + " Help", act: () => Desk.webSearch(bar.app + " help") }
		]
	})
	readonly property var menuNames: bar.finder ? ["File", "Edit", "View", "Go", "Window", "Help"] : ["File", "Edit", "View", "Window", "Help"]

	// ---------------------------------------------------------------- parts
	component BarItem: Rectangle {
		id: item
		property string name: ""
		property bool lit: false
		signal clicked
		height: Theme.mMenuBarHeight - 3
		anchors.verticalCenter: parent ? parent.verticalCenter : undefined
		radius: height / 2
		color: item.lit || itemArea.pressed ? (Theme.mBarOnDark ? "#40ffffff" : "#26000000") : "transparent"
		MouseArea {
			id: itemArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: item.clicked()
			onContainsMouseChanged: {
				if (containsMouse && item.name !== "")
					bar.hoverMenu(item.name);
			}
		}
	}

	// a soft shadow keeps white text readable over a busy wallpaper
	Item {
		id: content
		anchors.fill: parent
		layer.enabled: Theme.mBarOnDark
		layer.effect: MultiEffect {
			shadowEnabled: true
			shadowColor: "#000000"
			shadowOpacity: 0.35
			shadowBlur: 0.35
			shadowVerticalOffset: 0.5
			shadowHorizontalOffset: 0
		}

	// ---------------------------------------------------------------- left
	Row {
		id: left
		x: 10
		height: parent.height
		spacing: 0

		BarItem {
			id: apple
			name: "apple"
			width: 36
			lit: bar.menuOpen && Desk.menuName === "apple"
			onClicked: bar.clickMenu("apple")
			Icon {
				anchors.centerIn: parent
				name: "m-apple" + Theme.mBarIcon
				size: 16
			}
			MMenu {
				target: apple
				open: bar.menuOpen && Desk.menuName === "apple"
				items: bar.appleMenu
				grabWindows: [bar]
				minWidth: 240
			}
		}
		BarItem {
			id: appName
			name: "app"
			width: appLabel.implicitWidth + 20
			lit: bar.menuOpen && Desk.menuName === "app"
			onClicked: bar.clickMenu("app")
			MText {
				id: appLabel
				anchors.centerIn: parent
				text: bar.app
				color: Theme.mBarText
				font.weight: Font.Bold
			}
			MMenu {
				target: appName
				open: bar.menuOpen && Desk.menuName === "app"
				items: bar.appMenu
				grabWindows: [bar]
			}
		}
		Repeater {
			model: bar.menuNames
			delegate: BarItem {
				id: menuItem
				required property string modelData
				name: menuItem.modelData
				width: menuLabel.implicitWidth + 20
				lit: bar.menuOpen && Desk.menuName === menuItem.modelData
				onClicked: bar.clickMenu(menuItem.modelData)
				MText {
					id: menuLabel
					anchors.centerIn: parent
					text: menuItem.modelData
					color: Theme.mBarText
				}
				MMenu {
					target: menuItem
					open: bar.menuOpen && Desk.menuName === menuItem.modelData
					items: bar.menus[menuItem.modelData] || []
					grabWindows: [bar]
					minWidth: 230
				}
			}
		}
	}

	// ---------------------------------------------------------------- right
	Row {
		id: right
		anchors.right: parent.right
		anchors.rightMargin: 8
		height: parent.height
		spacing: 2

		// a screen recording from your own shell (wf-recorder): the stop
		// button macOS shows while recording
		BarItem {
			id: recItem
			visible: Recorder.active
			width: recRow.implicitWidth + 14
			onClicked: Recorder.stop()
			Row {
				id: recRow
				anchors.centerIn: parent
				spacing: 5
				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: 15
					height: 15
					radius: 7.5
					color: "transparent"
					border.width: 1.5
					border.color: Theme.mBarText
					opacity: Recorder.stopping ? 0.4 : 1
					Rectangle {
						anchors.centerIn: parent
						width: 5
						height: 5
						radius: 1
						color: Theme.mBarText
					}
				}
				MText {
					anchors.verticalCenter: parent.verticalCenter
					text: Recorder.elapsed
					color: Theme.mBarText
					font.features: { "tnum": 1 }
				}
			}
		}

		// menu extras: the apps' tray icons
		Repeater {
			model: SystemTray.items.values
			delegate: BarItem {
				id: extra
				required property var modelData
				width: 28
				onClicked: {}
				Image {
					anchors.centerIn: parent
					width: 16
					height: 16
					sourceSize.width: 32
					sourceSize.height: 32
					source: extra.modelData.icon
					smooth: true
				}
				MouseArea {
					anchors.fill: parent
					acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
					onClicked: m => {
						if (m.button === Qt.RightButton || extra.modelData.onlyMenu) {
							const p = extra.mapToItem(bar.contentItem, 0, extra.height);
							extra.modelData.display(bar, p.x, p.y);
						} else if (m.button === Qt.MiddleButton) {
							extra.modelData.secondaryActivate();
						} else {
							extra.modelData.activate();
						}
					}
				}
			}
		}

		// battery: the outline, the level inside, a bolt while charging
		BarItem {
			id: batteryItem
			readonly property var battery: UPower.displayDevice
			readonly property bool present: !!battery && battery.isLaptopBattery && battery.isPresent
			readonly property real pct: battery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0
			readonly property bool charging: !!battery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)
			visible: present
			name: "battery"
			width: 38
			lit: bar.menuOpen && Desk.menuName === "battery"
			onClicked: bar.clickMenu("battery")
			Rectangle {
				id: shell
				x: 7
				anchors.verticalCenter: parent.verticalCenter
				width: 22
				height: 11
				radius: 3
				color: "transparent"
				border.width: 1
				border.color: Qt.alpha(Theme.mBarText, 0.6)
				Rectangle {
					x: 2
					y: 2
					width: Math.max(2, (parent.width - 4) * batteryItem.pct)
					height: parent.height - 4
					radius: 1.5
					color: batteryItem.pct <= 0.1 && !batteryItem.charging ? "#ff3b30" : Theme.mBarText
				}
				Icon {
					visible: batteryItem.charging
					anchors.centerIn: parent
					name: "m-bolt"
					size: 11
				}
			}
			Rectangle {
				anchors.left: shell.right
				anchors.leftMargin: 1
				anchors.verticalCenter: shell.verticalCenter
				width: 1.5
				height: 4
				radius: 1
				color: Qt.alpha(Theme.mBarText, 0.6)
			}
			MMenu {
				target: batteryItem
				open: bar.menuOpen && Desk.menuName === "battery"
				grabWindows: [bar]
				items: [
					{ text: "Battery", header: true },
					{ text: Math.round(batteryItem.pct * 100) + "%", act: null },
					{ text: "Power Source: " + (batteryItem.charging ? "Power Adapter" : "Battery"), act: null },
					{ separator: true },
					{ text: "Battery Settings…", act: Desk.settingsApp ? () => Desk.openSettings() : null }
				]
			}
		}

		// Wi-Fi: the networks, in Control Center
		BarItem {
			id: wifiItem
			readonly property var dev: {
				let best = null;
				for (const d of Networking.devices.values)
					if (d.connected && (!best || d.type === DeviceType.Wired))
						best = d;
				return best;
			}
			readonly property var net: {
				if (!dev || dev.type !== DeviceType.Wifi)
					return null;
				for (const n of dev.networks.values)
					if (n.connected)
						return n;
				return null;
			}
			width: 30
			lit: Desk.isOpen("wifi", bar.screenName)
			onClicked: Desk.toggle("wifi", bar.screenName)
			Icon {
				anchors.centerIn: parent
				size: 16
				name: {
					const d = wifiItem.dev;
					if (!d)
						return "m-wifi-off" + Theme.mBarIcon;
					if (d.type === DeviceType.Wired)
						return "m-ethernet" + Theme.mBarIcon;
					const s = wifiItem.net ? wifiItem.net.signalStrength : 1;
					return "m-wifi-" + Math.max(1, Math.min(3, Math.ceil((s > 1 ? s / 100 : s) * 3))) + Theme.mBarIcon;
				}
			}
		}

		BarItem {
			id: ccItem
			width: 30
			lit: Desk.isOpen("control", bar.screenName)
			onClicked: Desk.toggle("control", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: "m-control-center" + Theme.mBarIcon
				size: 15
			}
		}

		BarItem {
			id: spotItem
			width: 30
			lit: Desk.isOpen("spotlight", bar.screenName)
			onClicked: Desk.toggle("spotlight", bar.screenName)
			Icon {
				anchors.centerIn: parent
				name: "m-search" + Theme.mBarIcon
				size: 14
			}
		}

		// the clock: Notification Center
		BarItem {
			id: clockItem
			width: clockLabel.implicitWidth + 16
			lit: Desk.isOpen("action", bar.screenName)
			onClicked: Desk.toggle("action", bar.screenName)
			MText {
				id: clockLabel
				anchors.centerIn: parent
				color: Theme.mBarText
				text: Qt.locale("en_GB").toString(Desk.clock.date, "ddd d MMM  HH:mm")
			}
		}
	}
	}
}
