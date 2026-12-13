pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Notification Center, opened by the clock: the notifications at the top,
// the widgets under them (a calendar and a clock), sliding in from the right.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("action", root.bar.screenName)
	readonly property var en: Qt.locale("en_GB")
	readonly property var notes: Desk.notifications.values.slice().reverse()

	screen: root.bar.screen
	visible: root.shown
	anchors {
		top: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 380
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-notifications"
	color: "transparent"
	mask: Region {
		item: column
	}

	onShownChanged: {
		if (root.shown)
			slide.restart();
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	// a widget: a frosted rounded square
	component Widget: Rectangle {
		radius: 20
		color: Theme.mGlass
		border.width: 1
		border.color: "#1f000000"
		layer.enabled: true
		layer.effect: MultiEffect {
			shadowEnabled: true
			shadowBlur: 0.6
			shadowVerticalOffset: 3
			shadowColor: "#26000000"
		}
	}

	Flickable {
		id: flick
		x: 0
		width: parent.width
		height: parent.height
		contentHeight: column.implicitHeight + 20
		boundsBehavior: Flickable.StopAtBounds
		clip: true

		Column {
			id: column
			x: 12
			y: 10
			width: 344
			spacing: 12

			NumberAnimation {
				id: slide
				target: column
				property: "x"
				from: 380
				to: 12
				duration: 300
				easing.type: Easing.OutCubic
			}

			// ------------------------------------------------ notifications
			Item {
				visible: root.notes.length > 0
				width: parent.width
				height: 22
				MText {
					x: 4
					anchors.verticalCenter: parent.verticalCenter
					text: "Notifications"
					font.pixelSize: 14
					font.weight: Font.Bold
					color: "#ffffff"
					style: Text.Raised
					styleColor: "#40000000"
				}
				Rectangle {
					anchors.right: parent.right
					anchors.verticalCenter: parent.verticalCenter
					width: clearLabel.implicitWidth + 18
					height: 22
					radius: 11
					color: clearArea.containsMouse ? "#e6f4f4f6" : "#b3f4f4f6"
					MText {
						id: clearLabel
						anchors.centerIn: parent
						text: "Clear All"
						font.pixelSize: 12
					}
					MouseArea {
						id: clearArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: Desk.clearNotifications()
					}
				}
			}
			Repeater {
				model: root.notes
				delegate: MacNotification {
					required property var modelData
					width: column.width
					notification: modelData
					inCenter: true
					onClosed: modelData.dismiss()
				}
			}

			// ------------------------------------------------ widgets
			Row {
				spacing: 14
				// the calendar
				Widget {
					id: cal
					readonly property date now: Desk.clock.date
					readonly property date first: new Date(cal.now.getFullYear(), cal.now.getMonth(), 1)
					// weeks start on Monday
					readonly property int lead: (cal.first.getDay() + 6) % 7
					readonly property int days: new Date(cal.now.getFullYear(), cal.now.getMonth() + 1, 0).getDate()
					width: 165
					height: 165
					MText {
						x: 14
						y: 12
						text: root.en.toString(cal.now, "MMMM").toUpperCase()
						font.pixelSize: 11
						font.weight: Font.Bold
						color: "#ff3b30"
					}
					Grid {
						x: 10
						y: 32
						columns: 7
						Repeater {
							model: ["M", "T", "W", "T", "F", "S", "S"]
							delegate: MText {
								required property string modelData
								width: 20.7
								height: 17
								horizontalAlignment: Text.AlignHCenter
								text: modelData
								font.pixelSize: 9
								font.weight: Font.Bold
								color: Theme.mTextDim
							}
						}
						Repeater {
							model: cal.lead + cal.days
							delegate: Item {
								id: day
								required property int index
								readonly property int n: day.index - cal.lead + 1
								readonly property bool today: day.n === cal.now.getDate()
								width: 20.7
								height: 18
								Rectangle {
									visible: day.today && day.n > 0
									anchors.centerIn: parent
									width: 17
									height: 17
									radius: 8.5
									color: "#ff3b30"
								}
								MText {
									visible: day.n > 0
									anchors.centerIn: parent
									text: day.n
									font.pixelSize: 10
									font.weight: day.today ? Font.Bold : Font.Normal
									color: day.today ? "#ffffff" : ((day.index % 7) > 4 ? Theme.mTextDim : Theme.mText)
								}
							}
						}
					}
				}
				// the clock
				Widget {
					id: clock
					readonly property date now: Desk.clock.date
					width: 165
					height: 165
					Column {
						anchors.centerIn: parent
						spacing: 2
						MText {
							anchors.horizontalCenter: parent.horizontalCenter
							text: root.en.toString(clock.now, "dddd").toUpperCase()
							font.pixelSize: 11
							font.weight: Font.Bold
							color: "#ff3b30"
						}
						MText {
							anchors.horizontalCenter: parent.horizontalCenter
							text: clock.now.getDate()
							font.family: Theme.mFontDisplay
							font.pixelSize: 54
							font.weight: Font.Light
						}
						MText {
							anchors.horizontalCenter: parent.horizontalCenter
							text: Qt.formatTime(clock.now, "HH:mm")
							font.pixelSize: 15
							font.weight: Font.DemiBold
							color: Theme.mTextDim
						}
					}
				}
			}
			MText {
				visible: root.notes.length === 0
				width: parent.width
				horizontalAlignment: Text.AlignHCenter
				text: "No Notifications"
				color: "#ffffff"
				style: Text.Raised
				styleColor: "#40000000"
			}
		}
	}
}
