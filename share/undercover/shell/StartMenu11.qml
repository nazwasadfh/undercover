pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The Windows 11 start menu: centred above the taskbar, a search box, pinned
// apps, recommended files, the user and the power button. "All apps" and the
// search results replace the middle part. Also opened by the search box.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("start", root.bar.screenName) || Desk.isOpen("search", root.bar.screenName)
	readonly property int pad: 40 // room for the shadow
	property string view: "pinned" // pinned, all
	property int selected: 0
	property string menu: "" // "", "power", "user"

	readonly property bool searching: Desk.popup === "search" || Desk.searchText !== ""
	readonly property var results: Desk.searchApps(Desk.searchText, 9)
	readonly property var current: root.selected < root.results.length ? root.results[root.selected] : null

	screen: root.bar.screen
	visible: root.shown
	anchors.bottom: true
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 642 + 2 * root.pad
	implicitHeight: 726 + root.pad + 12
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-start"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"
	mask: Region {
		item: panel
	}

	onShownChanged: {
		if (root.shown) {
			root.view = "pinned";
			root.menu = "";
			root.selected = 0;
			input.text = Desk.searchText;
			input.cursorPosition = input.text.length;
			input.forceActiveFocus();
			allList.positionViewAtBeginning();
			openAnim.restart();
		}
	}
	Connections {
		target: Desk
		function onSearchTextChanged() {
			if (input.text !== Desk.searchText)
				input.text = Desk.searchText;
			root.selected = 0;
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	function activate(i) {
		if (i < root.results.length)
			Desk.launch(root.results[i]);
		else if (Desk.searchText.trim())
			Desk.webSearch(Desk.searchText);
	}

	// all apps, with letter sections
	ListModel {
		id: allModel
	}
	function rebuild() {
		allModel.clear();
		const apps = Desk.apps;
		for (let i = 0; i < apps.length; i++)
			allModel.append({ idx: i, letter: Desk.letterOf(apps[i].name) });
	}
	Connections {
		target: Desk
		function onAppsChanged() {
			root.rebuild();
		}
	}
	Component.onCompleted: root.rebuild()

	component SectionHeader: Item {
		id: sh
		property string title
		property string button
		signal clicked
		width: parent ? parent.width : 0
		height: 28
		FText {
			x: 52
			anchors.verticalCenter: parent.verticalCenter
			text: sh.title
			font.weight: Font.DemiBold
		}
		HoverButton {
			id: shb
			visible: sh.button !== ""
			anchors.right: parent.right
			anchors.rightMargin: 52
			anchors.verticalCenter: parent.verticalCenter
			width: shbRow.implicitWidth + 20
			height: 24
			radius: Theme.fRadiusSmall
			baseColor: Theme.fCard
			hoverColor: Theme.fCardHover
			pressColor: "#80f9f9f9"
			border.width: 1
			border.color: "#0f000000"
			onClicked: sh.clicked()
			Row {
				id: shbRow
				anchors.centerIn: parent
				spacing: 8
				FText {
					text: sh.button
					font.pixelSize: 12
				}
				FIcon {
					anchors.verticalCenter: parent.verticalCenter
					name: sh.button === "Back" ? "chevron-left" : "chevron-right"
					size: 8
				}
			}
		}
	}

	FPanel {
		id: panel
		x: root.pad
		y: root.pad
		width: 642
		height: 726
		opacity: 1

		ParallelAnimation {
			id: openAnim
			NumberAnimation {
				target: panel
				property: "y"
				from: root.pad + 60
				to: root.pad
				duration: 260
				easing.type: Easing.OutCubic
			}
			NumberAnimation {
				target: panel
				property: "opacity"
				from: 0
				to: 1
				duration: 160
			}
		}

		// ------------------------------------------------------------ search box
		Rectangle {
			id: searchField
			x: 32
			y: 32
			width: parent.width - 64
			height: 36
			radius: 18
			color: input.activeFocus ? "#ffffff" : Theme.fControl
			border.width: 1
			border.color: Theme.fControlStroke
			clip: true

			FIcon {
				id: glass
				x: 16
				anchors.verticalCenter: parent.verticalCenter
				name: "w11-search"
				size: 16
			}
			TextInput {
				id: input
				anchors.left: glass.right
				anchors.leftMargin: 12
				anchors.right: parent.right
				anchors.rightMargin: 16
				anchors.verticalCenter: parent.verticalCenter
				color: Theme.fText
				selectionColor: Theme.fAccent
				font.family: Theme.fFont
				font.pixelSize: 14
				clip: true
				onTextChanged: {
					if (Desk.searchText !== text)
						Desk.searchText = text;
				}
				Keys.onPressed: e => {
					if (e.key === Qt.Key_Escape) {
						if (root.menu !== "")
							root.menu = "";
						else if (input.text !== "")
							input.text = "";
						else if (root.view !== "pinned")
							root.view = "pinned";
						else
							Desk.closeAll();
						e.accepted = true;
					} else if (root.searching && e.key === Qt.Key_Down) {
						root.selected = Math.min(root.results.length, root.selected + 1);
						e.accepted = true;
					} else if (root.searching && e.key === Qt.Key_Up) {
						root.selected = Math.max(0, root.selected - 1);
						e.accepted = true;
					} else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
						if (input.text.trim())
							root.activate(root.selected);
						e.accepted = true;
					}
				}
			}
			FText {
				visible: input.text === ""
				anchors.left: input.left
				anchors.verticalCenter: parent.verticalCenter
				text: "Search for apps, settings, and documents"
				color: Theme.fTextDim
			}
			// the accent line under a focused field
			Rectangle {
				visible: input.activeFocus
				anchors.bottom: parent.bottom
				anchors.horizontalCenter: parent.horizontalCenter
				width: parent.width - 2 * parent.radius
				height: 2
				color: Theme.fAccent
			}
		}

		// ------------------------------------------------------------ pinned + recommended
		Column {
			id: home
			visible: !root.searching && root.view === "pinned"
			y: 88
			width: parent.width
			spacing: 0

			SectionHeader {
				title: "Pinned"
				button: "All apps"
				onClicked: root.view = "all"
			}
			Item {
				width: 1
				height: 12
			}
			Grid {
				id: pinnedGrid
				x: 33
				columns: 6
				rowSpacing: 4
				Repeater {
					model: Desk.startPinned
					delegate: FButton {
						id: pin
						required property var modelData
						width: 96
						height: 84
						onClicked: Desk.launch(pin.modelData)
						AppIcon {
							anchors.horizontalCenter: parent.horizontalCenter
							y: 14
							size: 32
							iconName: pin.modelData.icon
						}
						FText {
							anchors.horizontalCenter: parent.horizontalCenter
							y: 54
							width: parent.width - 8
							horizontalAlignment: Text.AlignHCenter
							text: pin.modelData.name
							font.pixelSize: 12
						}
						Tooltip {
							target: pin
							text: pin.modelData.comment || pin.modelData.name
							show: pin.hovered
						}
					}
				}
			}
			Item {
				width: 1
				height: Math.max(20, 3 * 88 - pinnedGrid.height + 20)
			}
			SectionHeader {
				title: "Recommended"
				button: "More"
				onClicked: Desk.openPath("DOCUMENTS")
			}
			Item {
				width: 1
				height: 12
			}
			Grid {
				x: 36
				columns: 2
				columnSpacing: 8
				rowSpacing: 2
				visible: Desk.recent.length > 0
				Repeater {
					model: Desk.recent
					delegate: FButton {
						id: rec
						required property var modelData
						width: 281
						height: 56
						onClicked: {
							Desk.run(["xdg-open", rec.modelData.href]);
							Desk.closeAll();
						}
						FIcon {
							x: 14
							anchors.verticalCenter: parent.verticalCenter
							name: "w11-file"
							size: 30
						}
						Column {
							x: 56
							anchors.verticalCenter: parent.verticalCenter
							width: parent.width - 66
							FText {
								width: parent.width
								text: rec.modelData.name
								font.pixelSize: 12
								font.weight: Font.DemiBold
							}
							FText {
								width: parent.width
								text: Desk.when(rec.modelData.time)
								color: Theme.fTextDim
								font.pixelSize: 12
							}
						}
					}
				}
			}
			FText {
				visible: Desk.recent.length === 0
				x: 52
				width: parent.width - 104
				wrapMode: Text.WordWrap
				text: "The more you use your device, the more we'll show your new apps and files here."
				color: Theme.fTextDim
				font.pixelSize: 12
			}
		}

		// ------------------------------------------------------------ all apps
		Item {
			visible: !root.searching && root.view === "all"
			y: 88
			width: parent.width
			height: footer.y - y

			SectionHeader {
				id: allHeader
				title: "All apps"
				button: "Back"
				onClicked: root.view = "pinned"
			}
			ListView {
				id: allList
				x: 36
				y: allHeader.height + 8
				width: parent.width - 72
				height: parent.height - y
				clip: true
				model: allModel
				boundsBehavior: Flickable.StopAtBounds
				section.property: "letter"
				section.delegate: Item {
					required property string section
					width: allList.width
					height: 36
					FText {
						x: 16
						anchors.verticalCenter: parent.verticalCenter
						text: parent.section
						font.weight: Font.DemiBold
					}
				}
				ScrollBar.vertical: ScrollBar {
					policy: ScrollBar.AsNeeded
					contentItem: Rectangle {
						implicitWidth: 3
						radius: 1.5
						color: "#8a000000"
					}
				}
				delegate: FButton {
					id: app
					required property int idx
					readonly property var entry: Desk.apps[app.idx]
					width: allList.width - 12
					height: 40
					onClicked: Desk.launch(app.entry)
					AppIcon {
						x: 16
						anchors.verticalCenter: parent.verticalCenter
						size: 24
						iconName: app.entry ? app.entry.icon : ""
					}
					FText {
						x: 54
						width: parent.width - 64
						anchors.verticalCenter: parent.verticalCenter
						text: app.entry ? app.entry.name : ""
						font.pixelSize: 13
					}
				}
			}
		}

		// ------------------------------------------------------------ search
		Item {
			id: search
			visible: root.searching
			y: 84
			width: parent.width
			height: footer.y - y

			// nothing typed yet: top apps and recent files
			Column {
				visible: Desk.searchText.trim() === ""
				width: parent.width
				spacing: 10
				FText {
					x: 36
					text: "Top apps"
					font.weight: Font.DemiBold
				}
				Grid {
					x: 32
					columns: 6
					Repeater {
						model: Desk.startPinned.slice(0, 6)
						delegate: FButton {
							id: top
							required property var modelData
							width: 96
							height: 84
							onClicked: Desk.launch(top.modelData)
							AppIcon {
								anchors.horizontalCenter: parent.horizontalCenter
								y: 14
								size: 32
								iconName: top.modelData.icon
							}
							FText {
								anchors.horizontalCenter: parent.horizontalCenter
								y: 54
								width: parent.width - 8
								horizontalAlignment: Text.AlignHCenter
								text: top.modelData.name
								font.pixelSize: 12
							}
						}
					}
				}
				FText {
					x: 36
					visible: Desk.recent.length > 0
					text: "Recent"
					font.weight: Font.DemiBold
				}
				Repeater {
					model: Desk.recent
					delegate: FButton {
						id: rr
						required property var modelData
						x: 28
						width: search.width - 56
						height: 40
						onClicked: {
							Desk.run(["xdg-open", rr.modelData.href]);
							Desk.closeAll();
						}
						FIcon {
							x: 10
							anchors.verticalCenter: parent.verticalCenter
							name: "w11-file"
							size: 20
						}
						FText {
							x: 42
							width: parent.width - 52
							anchors.verticalCenter: parent.verticalCenter
							text: rr.modelData.name
							font.pixelSize: 13
						}
					}
				}
			}

			// results on the left, the selected one on the right
			Item {
				visible: Desk.searchText.trim() !== ""
				anchors.fill: parent

				Column {
					id: resultCol
					x: 28
					width: 300
					spacing: 2
					FText {
						x: 8
						height: 28
						text: root.results.length ? "Best match" : "Search the web"
						font.weight: Font.DemiBold
					}
					Repeater {
						model: root.results
						delegate: Column {
							id: res
							required property var modelData
							required property int index
							width: resultCol.width
							FText {
								visible: res.index === 1
								x: 8
								height: 32
								text: "Apps"
								font.weight: Font.DemiBold
							}
							FButton {
								width: parent.width
								height: res.index === 0 ? 64 : 40
								active: root.selected === res.index
								activeColor: "#14000000"
								onClicked: Desk.launch(res.modelData)
								Rectangle {
									visible: root.selected === res.index
									x: 0
									anchors.verticalCenter: parent.verticalCenter
									width: 3
									height: 16
									radius: 1.5
									color: Theme.fAccent
								}
								AppIcon {
									x: 14
									anchors.verticalCenter: parent.verticalCenter
									size: res.index === 0 ? 32 : 24
									iconName: res.modelData.icon
								}
								Column {
									x: res.index === 0 ? 58 : 50
									anchors.verticalCenter: parent.verticalCenter
									width: parent.width - x - 10
									FText {
										width: parent.width
										text: res.modelData.name
										font.pixelSize: res.index === 0 ? 14 : 13
										font.weight: res.index === 0 ? Font.DemiBold : Font.Normal
									}
									FText {
										visible: res.index === 0
										text: "App"
										color: Theme.fTextDim
										font.pixelSize: 12
									}
								}
							}
						}
					}
					FText {
						x: 8
						visible: root.results.length > 0
						height: 32
						text: "Search the web"
						font.weight: Font.DemiBold
					}
					FButton {
						width: parent.width
						height: 40
						active: root.selected === root.results.length
						activeColor: "#14000000"
						onClicked: Desk.webSearch(Desk.searchText)
						FIcon {
							x: 16
							anchors.verticalCenter: parent.verticalCenter
							name: "w11-search"
							size: 16
						}
						FText {
							x: 50
							width: parent.width - 60
							anchors.verticalCenter: parent.verticalCenter
							text: Desk.searchText.trim() + " - See web results"
							font.pixelSize: 13
						}
					}
				}

				// the details of the selected result
				Rectangle {
					x: 340
					y: 4
					width: parent.width - x - 28
					height: parent.height - 24
					radius: Theme.fRadius
					color: Theme.fCard
					border.width: 1
					border.color: "#0f000000"

					Column {
						width: parent.width
						y: 32
						spacing: 6
						Item {
							width: parent.width
							height: 64
							AppIcon {
								visible: !!root.current
								anchors.centerIn: parent
								size: 64
								iconName: root.current ? root.current.icon : ""
							}
							FIcon {
								visible: !root.current
								anchors.centerIn: parent
								name: "w11-search"
								size: 48
							}
						}
						Item {
							width: 1
							height: 6
						}
						FText {
							width: parent.width - 32
							anchors.horizontalCenter: parent.horizontalCenter
							horizontalAlignment: Text.AlignHCenter
							text: root.current ? root.current.name : Desk.searchText.trim()
							font.family: Theme.fFontDisplay
							font.pixelSize: 20
						}
						FText {
							anchors.horizontalCenter: parent.horizontalCenter
							text: root.current ? "App" : "See web results"
							color: Theme.fTextDim
							font.pixelSize: 12
						}
						Item {
							width: 1
							height: 14
						}
						Rectangle {
							x: 16
							width: parent.width - 32
							height: 1
							color: Theme.fDivider
						}
						Item {
							width: 1
							height: 6
						}
						FButton {
							x: 12
							width: parent.width - 24
							height: 36
							onClicked: root.activate(root.selected)
							FIcon {
								x: 12
								anchors.verticalCenter: parent.verticalCenter
								name: root.current ? "arrow-right" : "globe"
								size: 14
							}
							FText {
								x: 40
								anchors.verticalCenter: parent.verticalCenter
								text: root.current ? "Open" : "Open results in browser"
								font.pixelSize: 13
							}
						}
					}
				}
			}
		}

		// ------------------------------------------------------------ the user and power
		Rectangle {
			id: footer
			anchors.bottom: parent.bottom
			anchors.left: parent.left
			anchors.right: parent.right
			anchors.margins: 1
			height: 64
			color: Theme.fFooter
			bottomLeftRadius: Theme.fRadius - 1
			bottomRightRadius: Theme.fRadius - 1
			Rectangle {
				width: parent.width
				height: 1
				color: Theme.fDivider
			}

			FButton {
				id: userButton
				x: 40
				anchors.verticalCenter: parent.verticalCenter
				width: userRow.implicitWidth + 24
				height: 40
				active: root.menu === "user"
				onClicked: root.menu = root.menu === "user" ? "" : "user"
				Row {
					id: userRow
					x: 12
					anchors.verticalCenter: parent.verticalCenter
					spacing: 12
					Icon {
						name: "w11-user"
						size: 32
					}
					FText {
						anchors.verticalCenter: parent.verticalCenter
						text: Desk.fullName
						font.pixelSize: 12
					}
				}
			}
			FButton {
				id: powerButton
				anchors.right: parent.right
				anchors.rightMargin: 48
				anchors.verticalCenter: parent.verticalCenter
				width: 40
				height: 40
				active: root.menu === "power"
				onClicked: root.menu = root.menu === "power" ? "" : "power"
				FIcon {
					anchors.centerIn: parent
					name: "w11-power"
					size: 16
				}
				Tooltip {
					target: powerButton
					text: "Power"
					show: powerButton.hovered && root.menu === ""
				}
			}
		}

		// ------------------------------------------------------------ menus
		MouseArea {
			visible: root.menu !== ""
			anchors.fill: parent
			onClicked: root.menu = ""
		}
		Rectangle {
			id: menuBox
			visible: root.menu !== ""
			readonly property var items: root.menu === "power" ? [
				{ icon: "lock", text: "Lock", act: () => Desk.power("lock") },
				{ icon: "sleep", text: "Sleep", act: () => Desk.power("suspend") },
				{ icon: "power", text: "Shut down", act: () => Desk.power("poweroff") },
				{ icon: "restart", text: "Restart", act: () => Desk.power("reboot") }
			] : [
				{ icon: "settings", text: "Change account settings", act: () => Desk.openSettings() },
				{ icon: "lock", text: "Lock", act: () => Desk.power("lock") },
			].concat(Quickshell.env("XDG_SESSION_ID") ? [
				{ icon: "user", text: "Sign out", act: () => Desk.run(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID")]) }
			] : [])
			x: root.menu === "power" ? powerButton.x + powerButton.width - width + 8 : userButton.x
			y: footer.y + 6 - height
			width: root.menu === "power" ? 200 : 256
			height: menuCol.implicitHeight + 8
			radius: Theme.fRadius
			color: "#f9f9f9"
			border.width: 1
			border.color: Theme.fStroke
			Column {
				id: menuCol
				x: 4
				y: 4
				width: parent.width - 8
				Repeater {
					model: menuBox.items
					delegate: FButton {
						id: mi
						required property var modelData
						width: menuCol.width
						height: 36
						onClicked: {
							root.menu = "";
							mi.modelData.act();
						}
						FIcon {
							x: 12
							anchors.verticalCenter: parent.verticalCenter
							name: mi.modelData.icon
							size: 16
						}
						FText {
							x: 42
							anchors.verticalCenter: parent.verticalCenter
							text: mi.modelData.text
							font.pixelSize: 13
						}
					}
				}
			}
		}
	}
}
