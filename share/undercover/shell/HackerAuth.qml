pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit

// Password prompts (polkit) in hackermode: AUTHORIZATION REQUIRED, the
// passphrase as asterisks, a red ACCESS DENIED when it is wrong. It is the
// real system prompt: the password goes to polkit and nowhere else.
Scope {
	id: root
	property var screens: []

	PolkitAgent {
		id: agent
	}
	readonly property var flow: agent.flow
	property bool busy: false
	property bool denied: false

	Connections {
		target: agent.flow
		function onAuthenticationFailed() {
			root.busy = false;
			root.denied = true;
		}
	}

	Variants {
		model: root.screens
		delegate: PanelWindow {
			id: win
			required property var modelData
			readonly property bool primary: Theme.screenFilter !== "" || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name === modelData.name : true)
			screen: modelData
			visible: agent.isActive && !!root.flow && !root.flow.isCompleted
			anchors {
				top: true
				left: true
				right: true
				bottom: true
			}
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.namespace: "undercover-auth"
			WlrLayershell.keyboardFocus: win.visible && win.primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
			color: "#99000000"

			Connections {
				target: agent.flow
				function onAuthenticationFailed() {
					pass.text = "";
				}
			}
			onVisibleChanged: {
				if (visible) {
					root.busy = false;
					root.denied = false;
					pass.text = "";
					pass.forceActiveFocus();
				}
			}

			Rectangle {
				id: dialog
				visible: win.primary
				anchors.centerIn: parent
				width: 520
				height: body.implicitHeight + 50
				color: "#f2010a06"
				border.width: 2
				border.color: root.denied ? Theme.hRed : Theme.hGreen

				Rectangle {
					width: parent.width
					height: 24
					color: root.denied ? Theme.hRed : Theme.hGreen
					HText {
						x: 10
						anchors.verticalCenter: parent.verticalCenter
						text: root.denied ? "!! ACCESS DENIED !!" : "AUTHORIZATION REQUIRED // LEVEL: ROOT"
						color: "#000000"
						font.bold: true
					}
				}

				Column {
					id: body
					x: 18
					y: 38
					width: parent.width - 36
					spacing: 8

					HText {
						width: parent.width
						text: "> " + (root.flow ? root.flow.message : "")
						wrapMode: Text.Wrap
						color: Theme.hCyan
					}
					HText {
						width: parent.width
						text: "> identity: " + (root.flow && root.flow.selectedIdentity && root.flow.selectedIdentity.displayName ? root.flow.selectedIdentity.displayName : Desk.userName)
						color: Theme.hDim
					}
					Row {
						visible: root.flow ? root.flow.isResponseRequired : false
						width: parent.width
						spacing: 8
						HText {
							text: "> passphrase:"
							font.pixelSize: 14
						}
						TextInput {
							id: pass
							width: parent.width - 140
							echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
							passwordCharacter: "*"
							font.family: Theme.hFont
							font.pixelSize: 14
							color: Theme.hGreen
							enabled: !root.busy
							onTextChanged: if (text !== "") root.denied = false
							onAccepted: {
								if (root.busy || !root.flow)
									return;
								root.busy = true;
								root.flow.submit(pass.text);
							}
							Keys.onEscapePressed: root.flow.cancelAuthenticationRequest()
						}
					}
					HText {
						visible: root.busy || (root.flow ? root.flow.supplementaryMessage !== "" : false)
						width: parent.width
						text: root.busy ? "> verifying... cracking our own password, please wait" : "> " + (root.flow ? root.flow.supplementaryMessage : "")
						color: root.flow && root.flow.supplementaryIsError ? Theme.hRed : Theme.hAmber
						wrapMode: Text.Wrap
					}
					HText {
						text: "[⏎] AUTHENTICATE    [ESC] ABORT MISSION"
						color: Theme.hDim
					}
				}
				MouseArea {
					anchors.fill: parent
					z: -1
					onClicked: pass.forceActiveFocus()
				}
			}
		}
	}
}
