pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit

// Password prompts (polkit) styled as Windows User Account Control.
Scope {
	id: root
	property var screens: []

	PolkitAgent {
		id: agent
	}
	readonly property var flow: Desk.uacPreview ? root.fakeFlow : agent.flow
	readonly property var fakeFlow: ({ message: "Authentication is required to install software.", iconName: "system-software-install", actionId: "org.freedesktop.packagekit.package-install", isResponseRequired: true, responseVisible: false, supplementaryMessage: "", supplementaryIsError: false, isCompleted: false, selectedIdentity: null, submit: () => {}, cancelAuthenticationRequest: () => { Desk.uacPreview = false; } })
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
			visible: (Desk.uacPreview || agent.isActive) && !!root.flow && !root.flow.isCompleted
			anchors {
				top: true
				left: true
				right: true
				bottom: true
			}
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.namespace: "undercover-uac"
			WlrLayershell.keyboardFocus: visible && primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
			color: "#b3000000"

			onVisibleChanged: if (visible && primary) { pass.text = ""; pass.forceActiveFocus(); root.busy = false; }

			Rectangle {
				visible: win.primary
				anchors.centerIn: parent
				width: 456
				height: dialog.implicitHeight
				color: "#2b2b2b"
				border.width: 1
				border.color: Theme.accent

				Column {
					id: dialog
					width: parent.width

					Rectangle {
						width: parent.width
						height: header.implicitHeight + 32
						color: "#1f1f1f"
						Column {
							id: header
							x: 24
							y: 16
							width: parent.width - 48
							spacing: 14
							WText {
								text: "User Account Control"
								font.pixelSize: Theme.fontNormal
							}
							WText {
								width: parent.width
								text: "Do you want to allow this app to make changes to your device?"
								wrapMode: Text.WordWrap
								font.pixelSize: Theme.fontTitle
							}
						}
					}

					Column {
						x: 24
						width: parent.width - 48
						topPadding: 16
						bottomPadding: 16
						spacing: 10

						Row {
							spacing: 14
							AppIcon {
								size: 32
								iconName: root.flow && root.flow.iconName ? root.flow.iconName : "dialog-password"
							}
							WText {
								width: 360
								anchors.verticalCenter: parent.verticalCenter
								text: root.flow ? root.flow.message.replace(/\.$/, "") : ""
								wrapMode: Text.WordWrap
								font.pixelSize: Theme.fontBody + 1
							}
						}
						WText {
							text: "Verified publisher: " + (root.flow ? (root.flow.actionId.split(".").slice(0, 2).reverse().join(".") || "Unknown") : "")
							color: Theme.textDim
						}
						WText {
							id: details
							property bool open: false
							text: open ? "Action: " + (root.flow ? root.flow.actionId : "") : "Show more details"
							color: open ? Theme.textDim : Theme.accentLighter
							wrapMode: Text.WrapAnywhere
							width: parent.width
							MouseArea {
								anchors.fill: parent
								onClicked: details.open = !details.open
							}
						}

						Item {
							width: 1
							height: 4
						}
						WText {
							text: "To continue, enter an admin password, and then click Yes."
							visible: root.flow ? root.flow.isResponseRequired : false
							wrapMode: Text.WordWrap
							width: parent.width
						}
						Row {
							visible: root.flow ? root.flow.isResponseRequired : false
							spacing: 12
							Rectangle {
								width: 44
								height: 44
								radius: 22
								color: "#4a4a4a"
								Icon {
									anchors.centerIn: parent
									name: "user"
									size: 22
								}
							}
							Column {
								spacing: 6
								WText {
									text: (root.flow && root.flow.selectedIdentity && root.flow.selectedIdentity.displayName) ? root.flow.selectedIdentity.displayName : Desk.fullName
									font.pixelSize: Theme.fontBody
								}
								Rectangle {
									width: 320
									height: 32
									color: "#ffffff"
									border.width: 2
									border.color: pass.activeFocus ? Theme.accent : "#999999"
									TextInput {
										id: pass
										anchors.fill: parent
										anchors.margins: 8
										verticalAlignment: TextInput.AlignVCenter
										echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
										font.family: Theme.font
										font.pixelSize: Theme.fontBody
										color: "#000000"
										enabled: !root.busy
										Keys.onReturnPressed: yes.submit()
										Keys.onEnterPressed: yes.submit()
										Keys.onEscapePressed: root.flow.cancelAuthenticationRequest()
									}
									WText {
										visible: pass.text === ""
										x: 8
										anchors.verticalCenter: parent.verticalCenter
										text: "Password"
										color: "#666666"
									}
								}
							}
						}
						WText {
							visible: root.flow ? root.flow.supplementaryMessage !== "" : false
							text: root.flow ? root.flow.supplementaryMessage : ""
							color: root.flow && root.flow.supplementaryIsError ? "#ff99a4" : Theme.textDim
							wrapMode: Text.WordWrap
							width: parent.width
						}
					}

					Rectangle {
						width: parent.width
						height: 64
						color: "#1f1f1f"
						Row {
							anchors.right: parent.right
							anchors.rightMargin: 24
							anchors.verticalCenter: parent.verticalCenter
							spacing: 8
							HoverButton {
								id: yes
								width: 140
								height: 32
								baseColor: Theme.accent
								hoverColor: Theme.accentLight
								pressColor: Theme.accentDark
								function submit() {
									if (!root.flow || root.busy)
										return;
									root.busy = true;
									root.flow.submit(pass.text);
									pass.text = "";
								}
								onClicked: yes.submit()
								WText {
									anchors.centerIn: parent
									text: "Yes"
								}
							}
							HoverButton {
								width: 140
								height: 32
								baseColor: "#4a4a4a"
								hoverColor: "#5a5a5a"
								onClicked: root.flow.cancelAuthenticationRequest()
								WText {
									anchors.centerIn: parent
									text: "No"
								}
							}
						}
					}
				}
			}
		}
	}
}
