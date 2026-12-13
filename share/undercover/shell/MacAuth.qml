pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit

// Password prompts (polkit) as macOS asks for them: a small panel in the
// middle of the screen with a lock, "… wants to make changes", the user name
// and the password, Cancel and the blue default button.
Scope {
	id: root
	property var screens: []

	PolkitAgent {
		id: agent
	}
	readonly property var flow: agent.flow
	property bool busy: false

	Connections {
		target: agent.flow
		function onAuthenticationFailed() {
			root.busy = false;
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
			color: "#1a000000"

			Connections {
				target: agent.flow
				function onAuthenticationFailed() {
					pass.text = "";
					shake.restart();
				}
			}

			onVisibleChanged: {
				if (visible) {
					root.busy = false;
					pass.text = "";
					pass.forceActiveFocus();
				}
			}

			MPanel {
				id: dialog
				visible: win.primary
				anchors.centerIn: parent
				width: 260
				height: body.implicitHeight + 32
				radius: 12
				color: "#f2ececee"

				SequentialAnimation {
					id: shake
					loops: 2
					NumberAnimation { target: dialog; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }
					NumberAnimation { target: dialog; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }
					NumberAnimation { target: dialog; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
				}

				Column {
					id: body
					x: 16
					y: 16
					width: parent.width - 32
					spacing: 10

					Icon {
						anchors.horizontalCenter: parent.horizontalCenter
						name: "m-lock"
						size: 56
					}
					MText {
						width: parent.width
						horizontalAlignment: Text.AlignHCenter
						text: {
							const id = root.flow ? root.flow.actionId : "";
							const who = id ? id.split(".").slice(-2, -1)[0] : "";
							return (who ? who.charAt(0).toUpperCase() + who.slice(1) : "System") + " wants to make changes.";
						}
						font.pixelSize: 13
						font.weight: Font.Bold
						wrapMode: Text.Wrap
					}
					MText {
						width: parent.width
						horizontalAlignment: Text.AlignHCenter
						text: (root.flow ? root.flow.message : "") + "\nEnter your password to allow this."
						font.pixelSize: 11
						wrapMode: Text.Wrap
					}
					// the user name, then the password
					Rectangle {
						width: parent.width
						height: 24
						radius: 5
						color: "#e6e6e8"
						MText {
							x: 8
							anchors.verticalCenter: parent.verticalCenter
							width: parent.width - 16
							text: root.flow && root.flow.selectedIdentity && root.flow.selectedIdentity.displayName ? root.flow.selectedIdentity.displayName : Desk.fullName
							color: Theme.mTextDim
						}
					}
					Rectangle {
						visible: root.flow ? root.flow.isResponseRequired : false
						width: parent.width
						height: 24
						radius: 5
						color: "#ffffff"
						border.width: pass.activeFocus ? 3 : 1
						border.color: pass.activeFocus ? "#807aaeff" : "#33000000"
						TextInput {
							id: pass
							anchors.fill: parent
							anchors.leftMargin: 8
							anchors.rightMargin: 8
							verticalAlignment: TextInput.AlignVCenter
							echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
							passwordCharacter: "●"
							font.family: Theme.mFont
							font.pixelSize: 13
							color: Theme.mText
							enabled: !root.busy
							onAccepted: ok.go()
							Keys.onEscapePressed: root.flow.cancelAuthenticationRequest()
						}
						MText {
							visible: pass.text === ""
							x: 8
							anchors.verticalCenter: parent.verticalCenter
							text: "Password"
							color: Theme.mTextFaint
						}
					}
					MText {
						visible: root.flow ? root.flow.supplementaryMessage !== "" : false
						width: parent.width
						horizontalAlignment: Text.AlignHCenter
						text: root.flow ? root.flow.supplementaryMessage : ""
						color: root.flow && root.flow.supplementaryIsError ? "#ff3b30" : Theme.mTextDim
						font.pixelSize: 11
						wrapMode: Text.Wrap
					}
					Row {
						width: parent.width
						spacing: 8
						Rectangle {
							width: (parent.width - 8) / 2
							height: 24
							radius: 6
							color: cancelArea.pressed ? "#d0d0d4" : "#ffffff"
							border.width: 1
							border.color: "#26000000"
							MText {
								anchors.centerIn: parent
								text: "Cancel"
							}
							MouseArea {
								id: cancelArea
								anchors.fill: parent
								onClicked: root.flow.cancelAuthenticationRequest()
							}
						}
						Rectangle {
							id: ok
							function go() {
								if (root.busy || !root.flow)
									return;
								root.busy = true;
								root.flow.submit(pass.text);
							}
							width: (parent.width - 8) / 2
							height: 24
							radius: 6
							color: okArea.pressed ? Theme.mAccentPress : Theme.mAccent
							MText {
								anchors.centerIn: parent
								text: "OK"
								color: "#ffffff"
							}
							MouseArea {
								id: okArea
								anchors.fill: parent
								onClicked: ok.go()
							}
						}
					}
				}
			}
		}
	}
}
