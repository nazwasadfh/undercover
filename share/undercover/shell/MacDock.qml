pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// The macOS Dock: a frosted plate at the bottom with the kept and the
// running apps (a dot under the running ones), Launchpad, the minimized
// windows and the Trash. An app's icon bounces while it starts.
PanelWindow {
	id: dock
	required property var bar
	readonly property string screenName: bar.screenName
	readonly property int icon: Theme.mDockIcon
	readonly property int gap: 5 // between the plate and the bottom edge
	readonly property int room: 26 // above the plate, for the bounce
	property bool trashFull: false

	screen: bar.screen
	WlrLayershell.namespace: "undercover-dock"
	WlrLayershell.layer: WlrLayer.Top
	anchors.bottom: true
	exclusiveZone: plate.height + dock.gap
	implicitWidth: plate.width + 40
	implicitHeight: plate.height + dock.gap + dock.room
	color: "transparent"
	mask: Region {
		item: plate
	}

	// is there anything in the Trash
	Process {
		id: trashCheck
		command: ["sh", "-c", 'ls -A "${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files" 2>/dev/null | head -n1']
		stdout: StdioCollector {
			onStreamFinished: dock.trashFull = this.text.trim() !== ""
		}
	}
	Timer {
		interval: 4000
		running: true
		repeat: true
		triggeredOnStart: true
		onTriggered: trashCheck.running = true
	}

	function menuFor(item) {
		const out = [];
		for (const w of item.windows) {
			const win = w;
			out.push({ text: win.title || (item.entry ? item.entry.name : item.appId), checked: win.activated, act: () => Desk.isMinimized(win) ? Desk.restore(win) : Desk.focusWindow(win) });
		}
		if (out.length)
			out.push({ separator: true });
		if (item.entry) {
			const e = item.entry;
			out.push({ text: item.windows.length ? "New Window" : "Open", act: () => e.execute() });
			for (const a of (e.actions || [])) {
				const action = a;
				out.push({ text: action.name, act: () => action.execute() });
			}
			out.push({ separator: true });
		}
		out.push({ text: "Options", header: true });
		out.push({ text: "Keep in Dock", checked: item.pinned, act: null });
		out.push({ text: "Show in Finder", act: () => Desk.run(["xdg-open", "/usr/share/applications"]) });
		if (item.windows.length) {
			out.push({ separator: true });
			out.push({ text: "Quit", act: () => Desk.quitApp(item) });
		}
		return out;
	}

	// ---------------------------------------------------------------- an icon
	component DockIcon: Item {
		id: cell
		property string source: ""
		property string label: ""
		property bool running: false
		property string menuKey: ""
		property var menuItems: []
		property bool card: false // a minimized window: the app icon on a little window
		property real bounce: 0
		readonly property bool menuOpen: Desk.popup === "dock" && Desk.dockMenuItem === cell.menuKey && Desk.popupScreen === dock.screenName
		signal activated

		function startBounce() {
			bounceAnim.restart();
		}

		width: dock.icon + 4
		height: dock.icon + 12

		SequentialAnimation {
			id: bounceAnim
			loops: 3
			NumberAnimation {
				target: cell
				property: "bounce"
				to: -20
				duration: 190
				easing.type: Easing.OutQuad
			}
			NumberAnimation {
				target: cell
				property: "bounce"
				to: 0
				duration: 190
				easing.type: Easing.InQuad
			}
		}

		Item {
			id: face
			x: 2
			y: 4 + cell.bounce
			width: dock.icon
			height: dock.icon

			Rectangle {
				visible: cell.card
				anchors.fill: parent
				anchors.margins: 4
				radius: 5
				color: "#f7f7f9"
				border.width: 1
				border.color: "#26000000"
				Rectangle {
					width: parent.width
					height: 9
					radius: 5
					color: "#e4e4e8"
				}
				Row {
					x: 4
					y: 3
					spacing: 2
					Repeater {
						model: ["#ff5f57", "#febc2e", "#28c840"]
						delegate: Rectangle {
							required property string modelData
							width: 3.5
							height: 3.5
							radius: 2
							color: modelData
						}
					}
				}
			}
			Image {
				id: img
				anchors.centerIn: parent
				anchors.verticalCenterOffset: cell.card ? 3 : 0
				width: cell.card ? parent.width * 0.55 : parent.width
				height: width
				source: cell.source
				sourceSize.width: dock.icon * 2
				sourceSize.height: dock.icon * 2
				smooth: true
				mipmap: true
				asynchronous: true
				fillMode: Image.PreserveAspectFit
				layer.enabled: area.pressed || cell.menuOpen
				layer.effect: MultiEffect {
					brightness: -0.35
				}
			}
		}
		// running
		Rectangle {
			visible: cell.running
			anchors.horizontalCenter: parent.horizontalCenter
			y: parent.height - 6
			width: 4
			height: 4
			radius: 2
			color: "#cc1d1d1f"
		}
		MouseArea {
			id: area
			anchors.fill: parent
			hoverEnabled: true
			acceptedButtons: Qt.LeftButton | Qt.RightButton
			onClicked: m => {
				if (m.button === Qt.RightButton) {
					if (cell.menuOpen) {
						Desk.closeAll();
					} else if (cell.menuItems.length) {
						Desk.dockMenuItem = cell.menuKey;
						Desk.open("dock", dock.screenName);
					}
					return;
				}
				cell.activated();
			}
		}

		// the name above the icon
		PopupWindow {
			anchor.item: face
			anchor.edges: Edges.Top
			anchor.gravity: Edges.Top
			anchor.margins.top: -8
			implicitWidth: nameLabel.implicitWidth + 22
			implicitHeight: 26
			color: "transparent"
			visible: area.containsMouse && !cell.menuOpen && cell.label !== "" && Desk.popup !== "dock"
			Rectangle {
				anchors.fill: parent
				radius: 6
				color: "#ebf0f0f2"
				border.width: 1
				border.color: Theme.mMenuStroke
				MText {
					id: nameLabel
					anchors.centerIn: parent
					text: cell.label
				}
			}
		}
		MMenu {
			target: face
			above: true
			open: cell.menuOpen
			items: cell.menuItems
			grabWindows: [dock]
		}
	}

	// ---------------------------------------------------------------- the plate
	Rectangle {
		id: plate
		anchors.horizontalCenter: parent.horizontalCenter
		y: dock.room
		width: row.implicitWidth + 12
		height: dock.icon + 14
		radius: 19
		color: Theme.mDock
		border.width: 1
		border.color: Theme.mDockStroke
		// the dark hairline around the light rim
		Rectangle {
			anchors.fill: parent
			anchors.margins: -1
			radius: parent.radius + 1
			color: "transparent"
			border.width: 1
			border.color: "#1f000000"
		}

		Row {
			id: row
			x: 6
			y: 1
			height: parent.height

			Repeater {
				model: Desk.dockItems
				delegate: Row {
					id: slot
					required property var modelData
					required property int index
					DockIcon {
						id: appIcon
						readonly property var item: slot.modelData
						readonly property bool finder: slot.index === 0 && slot.modelData.pinned && !!slot.modelData.entry && Desk.hasCategory(slot.modelData.entry, "FileManager")
						source: Theme.appIcon(item.entry ? item.entry.icon : item.appId)
						label: appIcon.finder ? "Finder" : (item.entry ? item.entry.name : (item.appId || ""))
						running: item.windows.length > 0
						menuKey: "app:" + (item.appId || slot.index)
						menuItems: dock.menuFor(item)
						onActivated: {
							if (!Desk.dockClick(appIcon.item))
								appIcon.startBounce();
						}
					}
					// Launchpad, second as on a new Mac
					DockIcon {
						visible: slot.index === 0
						width: visible ? dock.icon + 4 : 0
						source: Theme.icon("m-launchpad")
						label: "Launchpad"
						onActivated: Desk.toggle("launchpad", dock.screenName)
					}
				}
			}

			// the divider, then the minimized windows and the Trash
			Item {
				width: 13
				height: dock.icon + 12
				Rectangle {
					anchors.centerIn: parent
					width: 1
					height: dock.icon - 6
					color: "#33000000"
				}
			}
			Repeater {
				model: Desk.minimizedWindows
				delegate: DockIcon {
					id: minIcon
					required property var modelData
					readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
					card: true
					source: Theme.appIcon(minIcon.entry ? minIcon.entry.icon : minIcon.modelData.appId)
					label: minIcon.modelData.title || ""
					onActivated: Desk.restore(minIcon.modelData)
				}
			}
			DockIcon {
				source: Theme.icon(dock.trashFull ? "m-trash-full" : "m-trash")
				label: "Trash"
				menuKey: "trash"
				menuItems: [
					{ text: "Open", act: () => Desk.run(["xdg-open", "trash:///"]) },
					{ text: "Empty Trash", act: dock.trashFull ? () => Desk.run(["gio", "trash", "--empty"]) : null }
				]
				onActivated: {
					Desk.run(["xdg-open", "trash:///"]);
					Desk.closeAll();
				}
			}
		}
	}
}
