pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// hackermode's launcher, opened by the Super key or the prompt in the bar:
// a terminal-looking box. Type part of an app's name and press Enter; the
// app starts with an ACCESS GRANTED. A few commands answer back.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("terminal", root.bar.screenName)
	property string reply: ""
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
		if (q === "" || q.indexOf(" ") > 0 && root.command(q, true))
			return [];
		return Desk.searchApps(q, 8);
	}
	onHitsChanged: root.sel = 0

	onShownChanged: {
		if (root.shown) {
			input.text = Desk.searchText;
			root.reply = "";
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

	// a few commands of our own; dry: only say whether it is one
	function command(text, dry) {
		const t = text.trim().toLowerCase();
		const answers = {
			"help": "commands: hack <anything>, sudo <anything>, whoami, exit. Anything else starts an app.",
			"whoami": "root (in our hearts)",
			"ls": "mainframe.db  secrets.txt  definitely_not_a_virus.exe",
			"cat secrets.txt": "the cake is a lie",
			"exit": "",
		};
		if (t in answers || t.startsWith("hack ") || t.startsWith("sudo ") || t === "hack" || t === "sudo")
			return dry ? true : (t === "exit" ? (Desk.closeAll(), true) : root.answer(t, answers));
		return false;
	}
	function answer(t, answers) {
		if (t.startsWith("sudo"))
			root.reply = "[sudo] nice try. this incident will be reported.";
		else if (t.startsWith("hack")) {
			const what = text => text.slice(5).trim() || "the planet";
			root.reply = "hacking " + what(t) + "... done. you are now in.";
			Desk.accessGranted(what(t));
		} else
			root.reply = answers[t];
		input.text = "";
		return true;
	}

	Rectangle {
		id: box
		width: parent.width
		height: column.y + column.implicitHeight + 16
		color: "#f2010a06"
		border.width: 1
		border.color: Theme.hGreen

		// the title strip
		Rectangle {
			width: parent.width
			height: 22
			color: Theme.hGreen
			HText {
				x: 10
				anchors.verticalCenter: parent.verticalCenter
				text: "root@" + Desk.hostName + ": ~ // REMOTE SHELL // ENCRYPTED"
				color: "#000000"
				font.bold: true
			}
			HText {
				anchors.right: parent.right
				anchors.rightMargin: 10
				anchors.verticalCenter: parent.verticalCenter
				text: "[ESC] ABORT"
				color: "#000000"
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
					text: Desk.userName + "@" + Desk.hostName + ":~#"
					color: Theme.hCyan
					font.pixelSize: 15
					font.bold: true
				}
				TextInput {
					id: input
					width: parent.width - 220
					color: Theme.hGreen
					font.family: Theme.hFont
					font.pixelSize: 15
					cursorVisible: true
					cursorDelegate: Rectangle {
						width: 9
						color: Theme.hGreen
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
						if (root.command(text, false))
							return;
						if (root.hits.length)
							Desk.launch(root.hits[root.sel]);
						else if (text.trim() !== "") {
							root.reply = "zsh: command not found: " + text.trim() + "   (try 'help')";
							text = "";
						}
					}
				}
			}

			HText {
				visible: root.reply !== ""
				width: parent.width
				text: root.reply
				color: Theme.hAmber
				wrapMode: Text.Wrap
			}
			HText {
				visible: input.text === "" && root.reply === ""
				width: parent.width
				text: "type an app to breach it, or 'help'. ↑↓ choose, ⏎ execute."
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
					height: 24
					color: hit.lit ? "#3300ff9c" : "transparent"
					Row {
						x: 6
						anchors.verticalCenter: parent.verticalCenter
						spacing: 12
						HText {
							text: (hit.lit ? "▶ " : "  ") + "[0x" + (hit.index + 1).toString(16).padStart(2, "0").toUpperCase() + "]"
							color: Theme.hCyan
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
							text: hit.modelData.name.toLowerCase().replace(/\s+/g, "_")
							font.bold: hit.lit
							color: hit.lit ? "#ffffff" : Theme.hGreen
						}
						HText {
							text: hit.modelData.genericName ? "// " + hit.modelData.genericName : ""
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
