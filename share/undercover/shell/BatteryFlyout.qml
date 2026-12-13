import QtQuick
import Quickshell.Services.UPower

Flyout {
	id: root
	name: "battery"
	implicitWidth: 360
	implicitHeight: 132

	readonly property var dev: UPower.displayDevice
	readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) : 0
	readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.PendingCharge)
	readonly property bool full: dev && dev.state === UPowerDeviceState.FullyCharged

	function duration(sec) {
		if (!sec || sec <= 0)
			return "";
		const h = Math.floor(sec / 3600);
		const m = Math.round((sec % 3600) / 60);
		return (h > 0 ? h + " hr " : "") + m + " min";
	}

	Icon {
		x: 20
		y: 22
		size: 40
		name: root.charging ? "battery-charging" : "battery-" + Math.round(root.pct * 10) * 10
	}
	WText {
		x: 76
		y: 14
		text: Math.round(root.pct * 100) + "%"
		font.family: Theme.fontLight
		font.pixelSize: 40
	}
	WText {
		x: 78
		y: 64
		color: Theme.textDim
		text: root.full ? "Fully charged" : (root.charging ? (root.duration(root.dev?.timeToFull) ? root.duration(root.dev.timeToFull) + " until fully charged" : "Charging") : (root.duration(root.dev?.timeToEmpty) ? root.duration(root.dev.timeToEmpty) + " remaining" : "On battery"))
	}
	WText {
		x: 20
		y: 100
		text: "Battery settings"
		color: Theme.accentLighter
		font.pixelSize: Theme.fontNormal
		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: Desk.openSettings()
		}
	}
}
