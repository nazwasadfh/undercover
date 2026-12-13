pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Launchpad: every app on pages of a big grid over the blurred desktop, a
// search field at the top, dots for the pages. A click on the empty space,
// Escape or a launch closes it.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("launchpad", root.bar.screenName)
	readonly property int cols: 7
	readonly property int rowsPerPage: 5
	readonly property int perPage: root.cols * root.rowsPerPage
	property int page: 0

	readonly property var shownApps: input.text.trim() ? Desk.searchApps(input.text, root.perPage) : Desk.apps
	readonly property int pages: Math.max(1, Math.ceil(root.shownApps.length / root.perPage))

	screen: root.bar.screen
	visible: root.shown
	anchors {
		top: true
		left: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Ignore
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-launchpad"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"

	onShownChanged: {
		if (root.shown) {
			input.text = "";
			root.page = 0;
			input.forceActiveFocus();
			openAnim.restart();
		}
	}

	function go(p) {
		root.page = Math.max(0, Math.min(root.pages - 1, p));
	}

	// the dark frost over the desktop (Hyprland blurs what is behind it)
	Rectangle {
		id: frost
		anchors.fill: parent
		color: "#66141420"
		MouseArea {
			anchors.fill: parent
			onClicked: Desk.closeAll()
			onWheel: w => root.go(root.page + (w.angleDelta.y < 0 || w.angleDelta.x < 0 ? 1 : -1))
		}
	}

	Item {
		id: content
		anchors.fill: parent
		ParallelAnimation {
			id: openAnim
			NumberAnimation {
				target: content
				property: "opacity"
				from: 0
				to: 1
				duration: 200
			}
			NumberAnimation {
				target: content
				property: "scale"
				from: 1.08
				to: 1
				duration: 260
				easing.type: Easing.OutCubic
			}
		}

		// the search field
		Rectangle {
			id: field
			anchors.horizontalCenter: parent.horizontalCenter
			y: 46
			width: 240
			height: 30
			radius: 8
			color: "#33ffffff"
			border.width: 1
			border.color: "#40ffffff"
			Icon {
				id: lens
				x: input.text === "" && !input.activeFocus ? (parent.width - width - hint.implicitWidth - 6) / 2 : 9
				anchors.verticalCenter: parent.verticalCenter
				name: "m-search-w"
				size: 13
				opacity: 0.8
			}
			TextInput {
				id: input
				anchors.left: lens.right
				anchors.leftMargin: 6
				anchors.right: parent.right
				anchors.rightMargin: 10
				height: parent.height
				verticalAlignment: TextInput.AlignVCenter
				font.family: Theme.mFont
				font.pixelSize: 14
				color: "#ffffff"
				selectionColor: "#80ffffff"
				onTextChanged: root.page = 0
				Keys.onEscapePressed: {
					if (input.text !== "")
						input.text = "";
					else
						Desk.closeAll();
				}
				Keys.onRightPressed: e => {
					if (input.text === "")
						root.go(root.page + 1);
					else
						e.accepted = false;
				}
				Keys.onLeftPressed: e => {
					if (input.text === "")
						root.go(root.page - 1);
					else
						e.accepted = false;
				}
				onAccepted: {
					if (input.text.trim() && root.shownApps.length)
						Desk.launch(root.shownApps[0]);
				}
				MText {
					id: hint
					visible: input.text === ""
					anchors.verticalCenter: parent.verticalCenter
					text: "Search"
					color: "#d9ffffff"
					font.pixelSize: 14
				}
			}
		}

		// the pages, side by side, sliding
		Item {
			id: pagesArea
			anchors.horizontalCenter: parent.horizontalCenter
			y: 120
			width: Math.min(parent.width - 160, root.cols * 160)
			height: parent.height - y - 120
			clip: true

			Row {
				id: strip
				x: -root.page * pagesArea.width
				Behavior on x {
					NumberAnimation {
						duration: 320
						easing.type: Easing.OutCubic
					}
				}
				Repeater {
					model: root.pages
					delegate: Grid {
						id: grid
						required property int index
						width: pagesArea.width
						height: pagesArea.height
						columns: root.cols
						readonly property real cellW: pagesArea.width / root.cols
						readonly property real cellH: pagesArea.height / root.rowsPerPage
						Repeater {
							model: root.shownApps.slice(grid.index * root.perPage, (grid.index + 1) * root.perPage)
							delegate: Item {
								id: app
								required property var modelData
								width: grid.cellW
								height: grid.cellH
								Image {
									id: appImage
									anchors.horizontalCenter: parent.horizontalCenter
									y: (parent.height - height - 26) / 2
									width: Math.min(84, grid.cellH - 40)
									height: width
									source: Theme.appIcon(app.modelData.icon)
									sourceSize.width: 168
									sourceSize.height: 168
									smooth: true
									mipmap: true
									asynchronous: true
									opacity: appArea.pressed ? 0.6 : 1
								}
								Text {
									anchors.top: appImage.bottom
									anchors.topMargin: 8
									anchors.horizontalCenter: parent.horizontalCenter
									width: parent.width - 16
									horizontalAlignment: Text.AlignHCenter
									text: app.modelData.name
									elide: Text.ElideRight
									color: "#ffffff"
									font.family: Theme.mFont
									font.pixelSize: 13
									style: Text.Raised
									styleColor: "#66000000"
								}
								MouseArea {
									id: appArea
									anchors.fill: appImage
									anchors.margins: -8
									onClicked: Desk.launch(app.modelData)
								}
							}
						}
					}
				}
			}
		}

		// the page dots
		Row {
			visible: root.pages > 1
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 70
			spacing: 10
			Repeater {
				model: root.pages
				delegate: Rectangle {
					required property int index
					width: 8
					height: 8
					radius: 4
					color: index === root.page ? "#ffffff" : "#66ffffff"
					MouseArea {
						anchors.fill: parent
						anchors.margins: -6
						onClicked: root.go(parent.index)
					}
				}
			}
		}
	}
}
