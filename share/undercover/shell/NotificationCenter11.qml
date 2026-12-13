pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The Windows 11 notification centre: notifications above, the calendar and
// Focus below, two cards on the right. Opened by the clock.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("action", root.bar.screenName) || Desk.isOpen("calendar", root.bar.screenName)
	readonly property int pad: 40
	readonly property int maxHeight: (root.bar.screen?.height ?? 1080) - Theme.fTaskbarHeight - 24
	property bool calendarOpen: true
	property date month: new Date()
	property int focusMinutes: 30

	readonly property int firstDay: Qt.locale().firstDayOfWeek
	readonly property var days: {
		const y = root.month.getFullYear(), m = root.month.getMonth();
		const first = new Date(y, m, 1);
		const offset = (first.getDay() - root.firstDay + 7) % 7;
		const out = [];
		for (let i = 0; i < 42; i++)
			out.push(new Date(y, m, 1 - offset + i));
		return out;
	}

	// notifications grouped by app, newest first
	readonly property var groups: {
		const list = Desk.notifications.values.slice().reverse();
		const out = [];
		for (const n of list) {
			const key = n.appName || "Notification";
			let g = out.find(x => x.app === key);
			if (!g) {
				g = { app: key, icon: n.appIcon || n.desktopEntry, items: [] };
				out.push(g);
			}
			g.items.push(n);
		}
		return out;
	}

	screen: root.bar.screen
	visible: root.shown
	anchors {
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 360 + root.pad + 12
	implicitHeight: Math.min(root.maxHeight, cards.implicitHeight) + root.pad + 12
	WlrLayershell.layer: WlrLayer.Top
	WlrLayershell.namespace: "undercover-notifications"
	color: "transparent"
	mask: Region {
		item: cards
	}

	onShownChanged: {
		if (root.shown) {
			root.month = new Date(Desk.clock.date.getFullYear(), Desk.clock.date.getMonth(), 1);
			slideIn.restart();
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root, root.bar]
		onCleared: Desk.closeAll()
	}

	Column {
		id: cards
		x: root.pad
		y: root.pad
		width: 360
		spacing: 12

		NumberAnimation on x {
			id: slideIn
			running: false
			from: root.pad + 380
			to: root.pad
			duration: 240
			easing.type: Easing.OutCubic
		}

		// ------------------------------------------------------------ notifications
		FPanel {
			id: notes
			readonly property int wanted: 52 + (root.groups.length ? list.contentHeight + 12 : 76)
			width: parent.width
			height: Math.max(128, Math.min(notes.wanted, root.maxHeight - calendar.height - 12))

			FText {
				x: 20
				y: 16
				text: "Notifications"
				font.weight: Font.DemiBold
			}
			HoverButton {
				visible: root.groups.length > 0
				anchors.right: parent.right
				anchors.rightMargin: 14
				y: 12
				width: clearText.implicitWidth + 20
				height: 28
				radius: Theme.fRadiusSmall
				baseColor: Theme.fCard
				hoverColor: Theme.fCardHover
				pressColor: "#80f9f9f9"
				border.width: 1
				border.color: "#14000000"
				onClicked: Desk.clearNotifications()
				FText {
					id: clearText
					anchors.centerIn: parent
					text: "Clear all"
					font.pixelSize: 12
				}
			}
			FText {
				visible: root.groups.length === 0
				anchors.horizontalCenter: parent.horizontalCenter
				y: 70
				text: "No new notifications"
				color: Theme.fTextDim
			}

			ListView {
				id: list
				x: 12
				y: 52
				width: parent.width - 24
				height: parent.height - y - 12
				clip: true
				spacing: 12
				model: root.groups
				boundsBehavior: Flickable.StopAtBounds
				ScrollBar.vertical: ScrollBar {
					policy: ScrollBar.AsNeeded
				}
				delegate: Column {
					id: group
					required property var modelData
					width: list.width
					spacing: 6
					Item {
						width: parent.width
						height: 24
						HoverHandler {
							id: groupHover
						}
						AppIcon {
							x: 6
							anchors.verticalCenter: parent.verticalCenter
							size: 16
							iconName: group.modelData.icon
						}
						FText {
							x: 32
							anchors.verticalCenter: parent.verticalCenter
							text: group.modelData.app
							font.pixelSize: 12
						}
						FButton {
							visible: groupHover.hovered
							anchors.right: parent.right
							width: 24
							height: 24
							onClicked: {
								for (const n of group.modelData.items.slice())
									n.dismiss();
							}
							FIcon {
								anchors.centerIn: parent
								name: "close"
								size: 10
							}
						}
					}
					Repeater {
						model: group.modelData.items
						delegate: NotificationCard {
							required property var modelData
							notification: modelData
							width: group.width
							inCenter: true
						}
					}
				}
			}
		}

		// ------------------------------------------------------------ calendar
		FPanel {
			id: calendar
			width: parent.width
			height: (root.calendarOpen ? 416 : 52) + 56

			FButton {
				x: 6
				y: 6
				width: parent.width - 12
				height: 40
				onClicked: root.calendarOpen = !root.calendarOpen
				FText {
					x: 14
					anchors.verticalCenter: parent.verticalCenter
					text: Qt.formatDate(Desk.clock.date, "dddd, MMMM d")
					font.weight: Font.DemiBold
				}
				FIcon {
					anchors.right: parent.right
					anchors.rightMargin: 14
					anchors.verticalCenter: parent.verticalCenter
					name: root.calendarOpen ? "w11-expand" : "w11-collapse"
					size: 12
				}
			}

			Item {
				id: monthView
				visible: root.calendarOpen
				y: 52
				width: parent.width
				height: 364
				Rectangle {
					width: parent.width
					height: 1
					color: Theme.fDivider
				}
				FText {
					x: 20
					y: 14
					text: Qt.formatDate(root.month, "MMMM yyyy")
					font.weight: Font.DemiBold
				}
				Row {
					anchors.right: parent.right
					anchors.rightMargin: 12
					y: 8
					FButton {
						width: 32
						height: 32
						onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() - 1, 1)
						FIcon {
							anchors.centerIn: parent
							name: "w11-collapse"
							size: 12
						}
					}
					FButton {
						width: 32
						height: 32
						onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() + 1, 1)
						FIcon {
							anchors.centerIn: parent
							name: "w11-expand"
							size: 12
						}
					}
				}
				Grid {
					x: 12
					y: 50
					columns: 7
					columnSpacing: 0
					Repeater {
						model: 7
						delegate: FText {
							required property int index
							width: 48
							height: 32
							horizontalAlignment: Text.AlignHCenter
							text: Qt.locale("en_US").dayName((root.firstDay + index) % 7, Locale.ShortFormat).slice(0, 2)
							font.pixelSize: 12
						}
					}
					Repeater {
						model: root.days
						delegate: Item {
							id: day
							required property var modelData
							readonly property bool today: modelData.toDateString() === Desk.clock.date.toDateString()
							readonly property bool inMonth: modelData.getMonth() === root.month.getMonth()
							width: 48
							height: 46
							Rectangle {
								anchors.centerIn: parent
								width: 38
								height: 38
								radius: 19
								color: day.today ? (dayArea.containsMouse ? Theme.fAccentHover : Theme.fAccent) : (dayArea.containsMouse ? Theme.fHover : "transparent")
							}
							FText {
								anchors.centerIn: parent
								text: day.modelData.getDate()
								color: day.today ? "#ffffff" : (day.inMonth ? Theme.fText : Theme.fTextDisabled)
								font.pixelSize: 13
							}
							MouseArea {
								id: dayArea
								anchors.fill: parent
								hoverEnabled: true
							}
						}
					}
				}
			}

			// Focus
			Rectangle {
				anchors.bottom: parent.bottom
				anchors.left: parent.left
				anchors.right: parent.right
				anchors.margins: 1
				height: 56
				color: Theme.fFooter
				bottomLeftRadius: Theme.fRadius - 1
				bottomRightRadius: Theme.fRadius - 1
				Rectangle {
					width: parent.width
					height: 1
					color: Theme.fDivider
				}
				Row {
					x: 14
					anchors.verticalCenter: parent.verticalCenter
					spacing: 4
					FButton {
						width: 30
						height: 30
						onClicked: root.focusMinutes = Math.max(5, root.focusMinutes - (root.focusMinutes > 60 ? 15 : 5))
						FIcon {
							anchors.centerIn: parent
							name: "w11-minus"
							size: 12
						}
					}
					FText {
						width: 64
						height: 30
						horizontalAlignment: Text.AlignHCenter
						text: root.focusMinutes + " mins"
						font.pixelSize: 13
					}
					FButton {
						width: 30
						height: 30
						onClicked: root.focusMinutes = Math.min(240, root.focusMinutes + (root.focusMinutes >= 60 ? 15 : 5))
						FIcon {
							anchors.centerIn: parent
							name: "w11-plus"
							size: 12
						}
					}
				}
				HoverButton {
					anchors.right: parent.right
					anchors.rightMargin: 14
					anchors.verticalCenter: parent.verticalCenter
					width: focusRow.implicitWidth + 28
					height: 32
					radius: Theme.fRadiusSmall
					baseColor: Desk.focusAssist ? Theme.fAccent : Theme.fCard
					hoverColor: Desk.focusAssist ? Theme.fAccentHover : Theme.fCardHover
					pressColor: Desk.focusAssist ? Theme.fAccentPress : "#80f9f9f9"
					border.width: Desk.focusAssist ? 0 : 1
					border.color: "#14000000"
					onClicked: {
						Desk.focusAssist = !Desk.focusAssist;
						focusTimer.restart();
					}
					Row {
						id: focusRow
						anchors.centerIn: parent
						spacing: 8
						Icon {
							anchors.verticalCenter: parent.verticalCenter
							name: Desk.focusAssist ? "close" : "w11-play"
							dark: !Desk.focusAssist
							size: 12
						}
						FText {
							text: Desk.focusAssist ? "Stop focus" : "Focus"
							color: Desk.focusAssist ? "#ffffff" : Theme.fText
							font.pixelSize: 13
						}
					}
				}
			}
		}
	}

	// a Focus session ends by itself
	Timer {
		id: focusTimer
		interval: root.focusMinutes * 60000
		running: false
		onTriggered: Desk.focusAssist = false
	}
}
