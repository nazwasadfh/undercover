pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// hackermode's launcher (Super+E, or the session in the bar): a command
// line for the apps. Type part of a name, choose with the arrows, Enter.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("terminal", root.bar.screenName)
	property int sel: 0

	screen: root.bar.screen
	visible: root.shown
	anchors.top: true
	margins.top: Theme.hBarHeight + 80
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 720
	implicitHeight: box.height
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-terminal"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"

	readonly property var hits: {
		const q = input.text.trim();
		return q === "" ? [] : Desk.searchApps(q, 9);
	}
	onHitsChanged: root.sel = 0

	onShownChanged: {
		if (root.shown) {
			input.text = Desk.searchText;
			input.forceActiveFocus();
		}
	}

	// `undercover search TEXT` fills it in
	Connections {
		target: Desk
		function onSearchTextChanged() {
			if (root.shown && Desk.searchText !== "")
				input.text = Desk.searchText;
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	Rectangle {
		id: box
		width: parent.width
		height: column.y + column.implicitHeight + 16
		color: "#f205090c"
		border.width: 1
		border.color: Theme.hFaint

		// the title strip
		Rectangle {
			width: parent.width
			height: 24
			color: Theme.hAccentFaint
			Rectangle {
				anchors.bottom: parent.bottom
				width: parent.width
				height: 1
				color: Theme.hFaint
			}
			Rectangle {
				width: 2
				height: parent.height
				color: Theme.hAccent
			}
			HText {
				x: 12
				anchors.verticalCenter: parent.verticalCenter
				text: "LAUNCH"
				color: Theme.hAccent
				font.bold: true
				font.pixelSize: 11
				font.letterSpacing: 1.5
			}
			HText {
				anchors.right: parent.right
				anchors.rightMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				text: Desk.apps.length + " applications   ·   esc"
				color: Theme.hDim
				font.pixelSize: 11
			}
		}

		Column {
			id: column
			x: 14
			y: 32
			width: parent.width - 28
			spacing: 4

			Row {
				width: parent.width
				spacing: 8
				HText {
					text: Desk.userName + "@" + Desk.hostName + " ❯"
					color: Theme.hAccent
					font.pixelSize: 15
				}
				TextInput {
					id: input
					width: parent.width - 220
					color: Theme.hBright
					font.family: Theme.hFont
					font.pixelSize: 15
					cursorVisible: true
					cursorDelegate: Rectangle {
						width: 8
						color: Theme.hAccent
						SequentialAnimation on opacity {
							loops: Animation.Infinite
							NumberAnimation { to: 0; duration: 0 }
							PauseAnimation { duration: 500 }
							NumberAnimation { to: 1; duration: 0 }
							PauseAnimation { duration: 500 }
						}
					}
					Keys.onEscapePressed: Desk.closeAll()
					Keys.onDownPressed: root.sel = Math.min(root.hits.length - 1, root.sel + 1)
					Keys.onUpPressed: root.sel = Math.max(0, root.sel - 1)
					Keys.onTabPressed: root.sel = (root.sel + 1) % Math.max(1, root.hits.length)
					onAccepted: {
						if (root.hits.length)
							Desk.launch(root.hits[root.sel]);
					}
				}
			}

			HText {
				width: parent.width
				text: input.text.trim() === "" ? "type to search applications   ↑↓ select   ⏎ launch" : (root.hits.length ? "" : "no matching application")
				visible: text !== ""
				color: Theme.hDim
			}

			Repeater {
				model: root.hits
				delegate: Rectangle {
					id: hit
					required property var modelData
					required property int index
					readonly property bool lit: hit.index === root.sel || hitArea.containsMouse
					width: column.width
					height: 26
					color: hit.lit ? Theme.hAccentSoft : "transparent"
					Rectangle {
						visible: hit.lit
						width: 2
						height: parent.height
						color: Theme.hAccent
					}
					Row {
						x: 6
						anchors.verticalCenter: parent.verticalCenter
						spacing: 12
						HText {
							text: String(hit.index + 1).padStart(2, "0")
							color: Theme.hDim
						}
						Image {
							anchors.verticalCenter: parent.verticalCenter
							width: 16
							height: 16
							sourceSize.width: 32
							sourceSize.height: 32
							source: Theme.appIcon(hit.modelData.icon)
							opacity: 0.9
						}
						HText {
							text: hit.modelData.name
							color: hit.lit ? Theme.hBright : Theme.hText
						}
						HText {
							text: hit.modelData.genericName || ""
							color: Theme.hDim
						}
					}
					MouseArea {
						id: hitArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: Desk.launch(hit.modelData)
					}
				}
			}
		}
	}
}
