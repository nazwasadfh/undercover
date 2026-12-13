pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("search", root.bar.screenName)
	property int selected: 0
	property string tab: "All"

	screen: root.bar.screen
	visible: root.shown
	anchors {
		left: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 760
	implicitHeight: 640
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-search"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"

	onShownChanged: {
		if (root.shown) {
			input.text = Desk.searchText;
			input.cursorPosition = input.text.length;
			input.forceActiveFocus();
			root.selected = 0;
			root.tab = "All";
			openAnim.restart();
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	readonly property string query: Desk.searchText.trim().toLowerCase()

	readonly property var results: {
		const q = root.query;
		if (!q)
			return [];
		const scored = [];
		for (const e of Desk.apps) {
			const name = e.name.toLowerCase();
			const extra = ((e.genericName || "") + " " + (e.keywords || "") + " " + (e.comment || "") + " " + (e.id || "")).toLowerCase();
			let s = -1;
			if (name.startsWith(q))
				s = 0;
			else if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
				s = 1;
			else if (name.indexOf(q) !== -1)
				s = 2;
			else if (extra.split(/[\s\-_.;,]+/).some(w => w.startsWith(q)))
				s = 3;
			if (s >= 0)
				scored.push({ s: s, e: e });
		}
		scored.sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name));
		return scored.slice(0, 8).map(x => x.e);
	}

	// list rows: best match, apps, then "search the web"
	readonly property int rowCount: root.results.length + (root.query ? 1 : 0)
	readonly property var current: root.selected < root.results.length ? root.results[root.selected] : null

	function activate(i) {
		if (i < root.results.length)
			Desk.launch(root.results[i]);
		else if (root.query)
			root.webSearch();
	}
	function webSearch() {
		Desk.run(["xdg-open", "https://www.bing.com/search?q=" + encodeURIComponent(Desk.searchText.trim())]);
		Desk.closeAll();
	}

	// the real text field (the taskbar box only mirrors it)
	TextInput {
		id: input
		width: 0
		height: 0
		opacity: 0
		onTextChanged: {
			Desk.searchText = text;
			root.selected = 0;
		}
		Keys.onPressed: e => {
			if (e.key === Qt.Key_Escape) {
				Desk.closeAll();
				e.accepted = true;
			} else if (e.key === Qt.Key_Down) {
				root.selected = Math.min(root.rowCount - 1, root.selected + 1);
				e.accepted = true;
			} else if (e.key === Qt.Key_Up) {
				root.selected = Math.max(0, root.selected - 1);
				e.accepted = true;
			} else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
				root.activate(root.selected);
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

		// tabs
		Row {
			id: tabs
			x: 12
			height: 48
			spacing: 0
			Repeater {
				model: ["All", "Apps", "Documents", "Web", "More"]
				delegate: HoverButton {
					id: tabButton
					required property string modelData
					width: tabLabel.implicitWidth + (modelData === "More" ? 40 : 24)
					height: 48
					hoverColor: "transparent"
					pressColor: "transparent"
					onClicked: root.tab = modelData
					WText {
						id: tabLabel
						x: 12
						anchors.verticalCenter: parent.verticalCenter
						text: tabButton.modelData
						font.pixelSize: Theme.fontNormal + 1
						color: root.tab === tabButton.modelData || tabButton.hovered ? Theme.text : Theme.textDim
					}
					Icon {
						visible: tabButton.modelData === "More"
						x: tabLabel.x + tabLabel.implicitWidth + 6
						anchors.verticalCenter: parent.verticalCenter
						name: "chevron-down"
						size: 10
					}
					Rectangle {
						visible: root.tab === tabButton.modelData
						anchors.bottom: parent.bottom
						x: 8
						width: parent.width - 16
						height: 2
						color: Theme.text
					}
				}
			}
		}
		HoverButton {
			anchors.right: parent.right
			width: 48
			height: 48
			Icon {
				anchors.centerIn: parent
				name: "more"
				size: 16
			}
		}
		Rectangle {
			y: 48
			width: parent.width
			height: 1
			color: "#333333"
		}

		// ---------------------------------------------------------- empty query
		Item {
			visible: !root.query
			x: 0
			y: 49
			width: parent.width
			height: parent.height - 49

			WText {
				x: 24
				y: 20
				text: "Top apps"
				font.pixelSize: Theme.fontBody
				font.bold: true
			}
			Row {
				x: 18
				y: 52
				spacing: 4
				Repeater {
					model: Desk.tiles.slice(0, 6)
					delegate: HoverButton {
						id: top
						required property var modelData
						width: 116
						height: 112
						baseColor: "#0dffffff"
						onClicked: Desk.launch(modelData)
						AppIcon {
							anchors.horizontalCenter: parent.horizontalCenter
							y: 22
							size: 40
							iconName: top.modelData.icon
						}
						WText {
							anchors.horizontalCenter: parent.horizontalCenter
							y: 76
							width: parent.width - 12
							horizontalAlignment: Text.AlignHCenter
							text: top.modelData.name
						}
					}
				}
			}

			WText {
				x: 24
				y: 196
				text: "Quick searches"
				font.pixelSize: Theme.fontBody
				font.bold: true
			}
			Column {
				x: 12
				y: 228
				width: parent.width - 24
				Repeater {
					model: ["Weather", "Top news", "Today in history", "New movies"]
					delegate: HoverButton {
						id: quick
						required property string modelData
						width: parent.width
						height: 40
						onClicked: {
							Desk.searchText = modelData;
							root.webSearch();
						}
						Icon {
							x: 12
							anchors.verticalCenter: parent.verticalCenter
							name: "search"
							size: 16
						}
						WText {
							x: 44
							anchors.verticalCenter: parent.verticalCenter
							text: quick.modelData
							font.pixelSize: Theme.fontBody - 1
						}
					}
				}
			}
		}

		// ---------------------------------------------------------- results
		Flickable {
			id: resultsList
			visible: !!root.query
			x: 0
			y: 49
			width: 380
			height: parent.height - 49
			contentHeight: resCol.implicitHeight + 12
			clip: true
			boundsBehavior: Flickable.StopAtBounds

			Column {
				id: resCol
				width: parent.width
				topPadding: 8

				WText {
					visible: root.results.length > 0
					x: 16
					height: 32
					text: "Best match"
					font.pixelSize: Theme.fontBody - 1
					font.bold: true
				}
				Repeater {
					model: root.results
					delegate: Column {
						id: resItem
						required property var modelData
						required property int index
						width: resCol.width

						WText {
							visible: resItem.index === 1
							x: 16
							height: 40
							text: "Apps"
							font.pixelSize: Theme.fontBody - 1
							font.bold: true
						}
						HoverButton {
							width: parent.width - 12
							x: 6
							height: resItem.index === 0 ? 64 : 40
							active: root.selected === resItem.index
							activeColor: resItem.index === 0 ? "#26ffffff" : Theme.selected
							onClicked: root.activate(resItem.index)
							Rectangle {
								visible: root.selected === resItem.index && resItem.index === 0
								anchors.fill: parent
								color: "transparent"
								border.width: 1
								border.color: "#555555"
							}
							AppIcon {
								x: resItem.index === 0 ? 14 : 12
								anchors.verticalCenter: parent.verticalCenter
								size: resItem.index === 0 ? 32 : 24
								iconName: resItem.modelData.icon
							}
							Column {
								x: resItem.index === 0 ? 62 : 48
								anchors.verticalCenter: parent.verticalCenter
								width: parent.width - x - 40
								WText {
									width: parent.width
									text: resItem.modelData.name
									font.pixelSize: resItem.index === 0 ? Theme.fontBody + 1 : Theme.fontBody - 1
								}
								WText {
									visible: resItem.index === 0
									text: "App"
									color: Theme.textDim
									font.pixelSize: Theme.fontNormal
								}
							}
							Icon {
								visible: resItem.index > 0
								anchors.right: parent.right
								anchors.rightMargin: 14
								anchors.verticalCenter: parent.verticalCenter
								name: "chevron-right"
								size: 10
							}
						}
					}
				}

				WText {
					x: 16
					height: 40
					text: "Search the web"
					font.pixelSize: Theme.fontBody - 1
					font.bold: true
				}
				HoverButton {
					x: 6
					width: parent.width - 12
					height: 40
					active: root.selected === root.results.length
					onClicked: root.webSearch()
					Icon {
						x: 14
						anchors.verticalCenter: parent.verticalCenter
						name: "search"
						size: 16
					}
					WText {
						x: 48
						width: parent.width - 90
						anchors.verticalCenter: parent.verticalCenter
						textFormat: Text.StyledText
						text: "<b>" + Desk.searchText.trim().replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b><font color='#a6a6a6'> - See web results</font>"
						font.pixelSize: Theme.fontBody - 1
					}
					Icon {
						anchors.right: parent.right
						anchors.rightMargin: 14
						anchors.verticalCenter: parent.verticalCenter
						name: "chevron-right"
						size: 10
					}
				}
			}
		}

		// ---------------------------------------------------------- details pane
		Rectangle {
			visible: !!root.query
			x: 380
			y: 49
			width: parent.width - 380
			height: parent.height - 49
			color: "#0dffffff"

			Item {
				anchors.fill: parent
				visible: !!root.current

				AppIcon {
					anchors.horizontalCenter: parent.horizontalCenter
					y: 40
					size: 64
					iconName: root.current ? root.current.icon : ""
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					y: 120
					width: parent.width - 40
					horizontalAlignment: Text.AlignHCenter
					text: root.current ? root.current.name : ""
					font.pixelSize: Theme.fontTitle
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					y: 152
					text: "App"
					color: Theme.textDim
				}
				Rectangle {
					x: 24
					y: 188
					width: parent.width - 48
					height: 1
					color: "#3d3d3d"
				}
				Column {
					x: 12
					y: 200
					width: parent.width - 24
					HoverButton {
						width: parent.width
						height: 40
						onClicked: Desk.launch(root.current)
						Icon {
							x: 14
							anchors.verticalCenter: parent.verticalCenter
							name: "arrow-right"
							size: 16
						}
						WText {
							x: 48
							anchors.verticalCenter: parent.verticalCenter
							text: "Open"
							font.pixelSize: Theme.fontBody - 1
						}
					}
					Repeater {
						model: root.current ? root.current.actions : []
						delegate: HoverButton {
							id: act
							required property var modelData
							width: parent.width
							height: 40
							onClicked: {
								act.modelData.execute();
								Desk.closeAll();
							}
							AppIcon {
								x: 14
								anchors.verticalCenter: parent.verticalCenter
								size: 16
								iconName: act.modelData.icon || (root.current ? root.current.icon : "")
							}
							WText {
								x: 48
								width: parent.width - 56
								anchors.verticalCenter: parent.verticalCenter
								text: act.modelData.name
								font.pixelSize: Theme.fontBody - 1
							}
						}
					}
				}
			}

			// web result selected
			Column {
				anchors.centerIn: parent
				visible: !root.current
				spacing: 12
				Icon {
					anchors.horizontalCenter: parent.horizontalCenter
					name: "search"
					size: 48
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Desk.searchText.trim()
					font.pixelSize: Theme.fontTitle
				}
				WText {
					anchors.horizontalCenter: parent.horizontalCenter
					text: "See web results"
					color: Theme.textDim
				}
			}
		}
	}
}
