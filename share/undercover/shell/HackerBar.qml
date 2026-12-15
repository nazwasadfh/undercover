pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray

// hackermode's top bar: the session and the workspaces on the left, the
// window in front in the middle, live CPU / memory / network / battery and
// the clock on the right.
PanelWindow {
	id: bar
	required property var modelData
	readonly property string screenName: modelData.name

	screen: modelData
	WlrLayershell.namespace: "undercover-hackbar"
	WlrLayershell.layer: WlrLayer.Top
	anchors {
		top: true
		left: true
		right: true
	}
	implicitHeight: Theme.hBarHeight
	exclusiveZone: Theme.hBarHeight
	color: Theme.hPanel

	Rectangle {
		anchors.bottom: parent.bottom
		width: parent.width
		height: 1
		color: Theme.hFaint
	}

	// a small label and a value: "CPU 12%"
	component Stat: Row {
		id: stat
		property string label
		property string value
		property color tone: Theme.hText
		anchors.verticalCenter: parent ? parent.verticalCenter : undefined
		spacing: 6
		HText {
			text: stat.label
			color: Theme.hDim
			font.pixelSize: 11
		}
		HText {
			text: stat.value
			color: stat.tone
		}
	}
	function tone(v) {
		return v > 0.9 ? Theme.hRed : (v > 0.7 ? Theme.hAmber : Theme.hText);
	}

	// ---------------------------------------------------------------- left
	Row {
		x: 10
		height: parent.height - 1
		spacing: 14

		// the session: opens the launcher (Super+E)
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: session.implicitWidth + 18
			height: 20
			color: sessionArea.containsMouse || Desk.isOpen("terminal", bar.screenName) ? Theme.hAccentSoft : "transparent"
			border.width: 1
			border.color: Desk.isOpen("terminal", bar.screenName) ? Theme.hAccent : Theme.hFaint
			Row {
				id: session
				anchors.centerIn: parent
				spacing: 7
				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: 6
					height: 6
					color: Theme.hAccent
				}
				HText {
					text: Desk.userName + "@" + Desk.hostName
					font.bold: true
				}
			}
			MouseArea {
				id: sessionArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: Desk.toggle("terminal", bar.screenName)
			}
		}

		Row {
			anchors.verticalCenter: parent.verticalCenter
			spacing: 2
			Repeater {
				model: Hyprland.workspaces.values.filter(w => w.id > 0).sort((a, b) => a.id - b.id)
				delegate: Item {
					id: ws
					required property var modelData
					readonly property bool active: Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace && Hyprland.focusedMonitor.activeWorkspace.id === ws.modelData.id
					width: 28
					height: 20
					HText {
						anchors.centerIn: parent
						text: String(ws.modelData.id).padStart(2, "0")
						color: ws.active ? Theme.hBright : (wsArea.containsMouse ? Theme.hText : Theme.hDim)
						font.bold: ws.active
					}
					Rectangle {
						anchors.bottom: parent.bottom
						anchors.horizontalCenter: parent.horizontalCenter
						width: ws.active ? 18 : 0
						height: 2
						color: Theme.hAccent
						Behavior on width {
							NumberAnimation { duration: 150 }
						}
					}
					MouseArea {
						id: wsArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: Desk.dispatch(`hl.dsp.focus({ workspace = ${ws.modelData.id} })`, `workspace ${ws.modelData.id}`)
					}
				}
			}
		}
	}

	// ---------------------------------------------------------------- centre
	HText {
		readonly property var t: Desk.activeToplevel
		anchors.centerIn: parent
		width: Math.min(620, bar.width - 2 * 640)
		horizontalAlignment: Text.AlignHCenter
		text: t && t.activated ? (t.appId ? t.appId + "  ·  " : "") + (t.title || "") : ""
		color: Theme.hDim
	}

	// ---------------------------------------------------------------- right
	Row {
		anchors.right: parent.right
		anchors.rightMargin: 12
		height: parent.height - 1
		spacing: 18

		Repeater {
			model: SystemTray.items.values
			delegate: Image {
				id: extra
				required property var modelData
				anchors.verticalCenter: parent.verticalCenter
				width: 14
				height: 14
				sourceSize.width: 28
				sourceSize.height: 28
				source: extra.modelData.icon
				opacity: 0.75
				MouseArea {
					anchors.fill: parent
					acceptedButtons: Qt.LeftButton | Qt.RightButton
					onClicked: m => {
						if (m.button === Qt.RightButton || extra.modelData.onlyMenu) {
							const p = extra.mapToItem(bar.contentItem, 0, extra.height);
							extra.modelData.display(bar, p.x, p.y);
						} else {
							extra.modelData.activate();
						}
					}
				}
			}
		}
		// a screen recording from your own shell (wf-recorder): a click stops it
		Rectangle {
			id: rec
			visible: Recorder.active
			anchors.verticalCenter: parent.verticalCenter
			width: recRow.implicitWidth + 16
			height: 20
			color: recArea.containsMouse ? Theme.hAccentSoft : Theme.hAccentFaint
			border.width: 1
			border.color: Theme.hRed
			Row {
				id: recRow
				anchors.centerIn: parent
				spacing: 7
				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: 6
					height: 6
					color: Theme.hRed
					SequentialAnimation on opacity {
						running: rec.visible && !Recorder.stopping
						loops: Animation.Infinite
						NumberAnimation { to: 0.2; duration: 600 }
						NumberAnimation { to: 1; duration: 600 }
					}
				}
				HText {
					text: Recorder.stopping ? "SAVING" : (recArea.containsMouse ? "STOP " : "REC  ") + Recorder.elapsed
					color: Theme.hBright
					font.bold: true
				}
			}
			MouseArea {
				id: recArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: Recorder.stop()
			}
		}
		Stat {
			label: "CPU"
			value: String(Math.round(HackerStats.cpu * 100)).padStart(2, " ") + "%"
			tone: bar.tone(HackerStats.cpu)
		}
		Stat {
			label: "MEM"
			value: String(Math.round(HackerStats.mem * 100)).padStart(2, " ") + "%"
			tone: bar.tone(HackerStats.mem)
		}
		Stat {
			label: "NET"
			value: "↓" + HackerStats.fmtRate(HackerStats.rx).padStart(9, " ") + "  ↑" + HackerStats.fmtRate(HackerStats.tx).padStart(9, " ")
		}
		Stat {
			readonly property var battery: UPower.displayDevice
			readonly property real pct: battery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0
			visible: !!battery && battery.isLaptopBattery && battery.isPresent
			label: battery && battery.state === UPowerDeviceState.Charging ? "AC" : "BAT"
			value: Math.round(pct * 100) + "%"
			tone: pct < 0.15 ? Theme.hRed : Theme.hText
		}
		HText {
			anchors.verticalCenter: parent.verticalCenter
			text: Qt.formatDateTime(Desk.clock.date, "HH:mm:ss")
			font.bold: true
			color: Theme.hBright
		}
	}
}
