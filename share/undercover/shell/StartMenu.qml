pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("start", root.bar.screenName)

	screen: root.bar.screen
	visible: root.shown
	anchors {
		left: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 680
	implicitHeight: 640
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-start"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"

	onShownChanged: {
		if (root.shown) {
			Desk.startLetters = false;
			Desk.startMenu = "";
			appList.positionViewAtBeginning();
			tilesFlick.contentY = 0;
			openAnim.restart();
			keys.forceActiveFocus();
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	// apps grouped by first letter
	ListModel {
		id: appModel
	}
	function rebuild() {
		appModel.clear();
		const apps = Desk.apps;
		for (let i = 0; i < apps.length; i++)
			appModel.append({ idx: i, letter: Desk.letterOf(apps[i].name) });
	}
	Connections {
		target: Desk
		function onAppsChanged() {
			root.rebuild();
		}
	}
	Component.onCompleted: root.rebuild()

	readonly property var letters: {
		const out = [];
		for (const a of Desk.apps) {
			const l = Desk.letterOf(a.name);
			if (out.indexOf(l) === -1)
				out.push(l);
		}
		return out;
	}

	function jumpTo(letter) {
		for (let i = 0; i < appModel.count; i++) {
			if (appModel.get(i).letter === letter) {
				appList.positionViewAtIndex(i, ListView.Beginning);
				appList.contentY -= 36; // show the letter header
				break;
			}
		}
		Desk.startLetters = false;
	}

	Item {
		id: keys
		anchors.fill: parent
		focus: true
		Keys.onPressed: e => {
			if (e.key === Qt.Key_Escape) {
				if (Desk.startLetters || Desk.startMenu !== "" || Desk.startExpanded) {
					Desk.startLetters = false;
					Desk.startMenu = "";
					Desk.startExpanded = false;
				} else {
					Desk.closeAll();
				}
				e.accepted = true;
			} else if (e.text && e.text.length === 1 && e.text.charCodeAt(0) >= 32 && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
				const t = e.text;
				Desk.open("search", root.bar.screenName);
				Desk.searchText = t;
				e.accepted = true;
			}
		}
	}

	Rectangle {
		id: body
		width: parent.width
		height: parent.height
		color: Theme.flyout
		clip: true

		NumberAnimation on y {
			id: openAnim
			running: false
			from: 40
			to: 0
			duration: 200
			easing.type: Easing.OutCubic
		}

		// ------------------------------------------------------------ app list
		ListView {
			id: appList
			x: 48
			y: 0
			width: 292
			height: parent.height
			clip: true
			model: appModel
			boundsBehavior: Flickable.StopAtBounds
			topMargin: 6
			bottomMargin: 6
			visible: !Desk.startLetters
			ScrollBar.vertical: ScrollBar {
				id: sb
				policy: ScrollBar.AsNeeded
				contentItem: Rectangle {
					implicitWidth: sb.hovered || sb.pressed ? 6 : 2
					radius: 3
					color: "#80ffffff"
					opacity: appListHover.hovered || sb.active ? 1 : 0
					Behavior on opacity {
						NumberAnimation {
							duration: 200
						}
					}
				}
			}
			HoverHandler {
				id: appListHover
			}

			section.property: "letter"
			section.delegate: HoverButton {
				id: header
				required property string section
				width: appList.width - 8
				height: 36
				onClicked: Desk.startLetters = true
				WText {
					x: 14
					anchors.verticalCenter: parent.verticalCenter
					text: header.section
					font.pixelSize: Theme.fontBody
				}
			}

			delegate: HoverButton {
				id: appRow
				required property int idx
				readonly property var entry: Desk.apps[idx]
				width: appList.width - 8
				height: 36
				onClicked: Desk.launch(appRow.entry)
				Rectangle {
					x: 10
					anchors.verticalCenter: parent.verticalCenter
					width: 32
					height: 32
					color: "transparent"
					AppIcon {
						anchors.centerIn: parent
						size: 24
						iconName: appRow.entry ? appRow.entry.icon : ""
					}
				}
				WText {
					x: 54
					width: parent.width - 62
					anchors.verticalCenter: parent.verticalCenter
					text: appRow.entry ? appRow.entry.name : ""
					font.pixelSize: Theme.fontBody - 1
				}
			}
		}

		// alphabet grid (click on a letter header)
		Grid {
			visible: Desk.startLetters
			x: 48 + 30
			y: 40
			columns: 4
			spacing: 4
			Repeater {
				model: ["&", "#", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
				delegate: HoverButton {
					id: cell
					required property string modelData
					readonly property bool enabledLetter: root.letters.indexOf(modelData) !== -1
					width: 52
					height: 52
					hoverEnabled: enabledLetter
					onClicked: if (enabledLetter) root.jumpTo(modelData)
					WText {
						anchors.centerIn: parent
						text: cell.modelData
						color: cell.enabledLetter ? Theme.text : Theme.textDisabled
						font.pixelSize: 20
					}
				}
			}
		}

		// ------------------------------------------------------------ tiles
		Flickable {
			id: tilesFlick
			x: 48 + 292 + 12
			y: 0
			width: parent.width - x
			height: parent.height
			contentHeight: tilesCol.implicitHeight + 24
			clip: true
			boundsBehavior: Flickable.StopAtBounds

			Column {
				id: tilesCol
				y: 8
				spacing: 4

				WText {
					height: 40
					text: "Productivity"
					font.pixelSize: Theme.fontNormal + 1
				}
				Flow {
					width: 308
					spacing: 4

					// live Calendar tile
					Tile {
						width: 204
						height: 100
						label: "Calendar"
						onClicked: {
							const cal = Desk.firstWithCategory(["Calendar"], []);
							if (cal)
								Desk.launch(cal);
							else
								Desk.open("calendar", root.bar.screenName);
						}
						Column {
							x: 10
							y: 10
							WText {
								text: Qt.formatDate(Desk.clock.date, "dddd")
								font.pixelSize: Theme.fontNormal
							}
							WText {
								text: Qt.formatDate(Desk.clock.date, "d")
								font.family: Theme.fontLight
								font.pixelSize: 40
							}
						}
					}
					Repeater {
						model: Desk.tiles.slice(0, 4)
						delegate: Tile {
							required property var modelData
							entry: modelData
						}
					}
				}

				Item {
					width: 1
					height: 8
				}
				WText {
					height: 40
					visible: Desk.tiles.length > 4
					text: "Explore"
					font.pixelSize: Theme.fontNormal + 1
				}
				Flow {
					width: 308
					spacing: 4
					Repeater {
						model: Desk.tiles.slice(4)
						delegate: Tile {
							required property var modelData
							entry: modelData
						}
					}
				}
			}
		}

		// ------------------------------------------------------------ left rail
		Rectangle {
			id: rail
			width: Desk.startExpanded ? 256 : 48
			height: parent.height
			color: Desk.startExpanded ? "#fa2b2b2b" : "transparent"
			clip: true
			Behavior on width {
				NumberAnimation {
					duration: 160
					easing.type: Easing.OutCubic
				}
			}

			RailButton {
				y: 0
				icon: "menu"
				label: "START"
				bold: true
				onClicked: Desk.startExpanded = !Desk.startExpanded
			}

			Column {
				anchors.bottom: parent.bottom
				anchors.bottomMargin: 2
				width: parent.width
				RailButton {
					icon: "user"
					label: Desk.fullName
					onClicked: Desk.startMenu = Desk.startMenu === "user" ? "" : "user"
				}
				RailButton {
					icon: "documents"
					label: "Documents"
					onClicked: Desk.openPath("DOCUMENTS")
				}
				RailButton {
					icon: "pictures"
					label: "Pictures"
					onClicked: Desk.openPath("PICTURES")
				}
				RailButton {
					icon: "settings"
					label: "Settings"
					onClicked: Desk.openSettings()
				}
				RailButton {
					id: powerButton
					icon: "power"
					label: "Power"
					onClicked: Desk.startMenu = Desk.startMenu === "power" ? "" : "power"
				}
			}
		}

		// power / account menus
		Rectangle {
			visible: Desk.startMenu !== ""
			x: 8
			y: parent.height - 48 * (Desk.startMenu === "power" ? 1 : 5) - height
			width: 220
			height: menuCol.implicitHeight + 8
			color: Theme.flyoutRaised
			border.width: 1
			border.color: "#454545"
			Column {
				id: menuCol
				y: 4
				width: parent.width
				Repeater {
					model: Desk.startMenu === "power" ? [
						{ icon: "sleep", text: "Sleep", act: () => Desk.power("suspend") },
						{ icon: "power", text: "Shut down", act: () => Desk.power("poweroff") },
						{ icon: "restart", text: "Restart", act: () => Desk.power("reboot") }
					] : [
						{ icon: "settings", text: "Change account settings", act: () => Desk.openSettings() },
						{ icon: "lock", text: "Lock", act: () => Desk.power("lock") }
					]
					delegate: HoverButton {
						id: mi
						required property var modelData
						width: menuCol.width
						height: 40
						onClicked: {
							Desk.startMenu = "";
							mi.modelData.act();
						}
						Icon {
							x: 14
							anchors.verticalCenter: parent.verticalCenter
							size: 16
							name: mi.modelData.icon
						}
						WText {
							x: 46
							anchors.verticalCenter: parent.verticalCenter
							text: mi.modelData.text
							font.pixelSize: Theme.fontBody - 1
						}
					}
				}
			}
		}
	}

	component RailButton: HoverButton {
		id: rb
		property string icon: ""
		property string label: ""
		property bool bold: false
		width: rail.width
		height: 48
		Icon {
			x: 16
			anchors.verticalCenter: parent.verticalCenter
			size: 16
			name: rb.icon
		}
		WText {
			x: 56
			width: rail.width - 64
			anchors.verticalCenter: parent.verticalCenter
			visible: Desk.startExpanded
			text: rb.label
			font.pixelSize: rb.bold ? Theme.fontNormal : Theme.fontBody - 1
			font.bold: rb.bold
		}
	}

	component Tile: Rectangle {
		id: tile
		property var entry: null
		property string label: entry ? entry.name : ""
		signal clicked
		width: 100
		height: 100
		color: tileArea.pressed ? Theme.accentDark : Theme.tile
		scale: tileArea.pressed ? 0.97 : 1
		Behavior on scale {
			NumberAnimation {
				duration: 80
			}
		}
		Rectangle {
			anchors.fill: parent
			color: "transparent"
			border.width: tileArea.containsMouse ? 2 : 0
			border.color: "#99ffffff"
			z: 2
		}
		Rectangle {
			anchors.fill: parent
			color: "#ffffff"
			opacity: tileArea.containsMouse && !tileArea.pressed ? 0.08 : 0
		}
		AppIcon {
			visible: !!tile.entry
			anchors.horizontalCenter: parent.horizontalCenter
			y: (parent.height - 32) / 2 - 8
			size: 32
			iconName: tile.entry ? tile.entry.icon : ""
		}
		WText {
			x: 8
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 6
			width: parent.width - 16
			text: tile.label
			font.pixelSize: Theme.fontSmall
		}
		MouseArea {
			id: tileArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: {
				if (tile.entry)
					Desk.launch(tile.entry);
				else
					tile.clicked();
			}
		}
	}
}
