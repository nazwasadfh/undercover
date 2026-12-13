pragma ComponentBehavior: Bound

import QtQuick

Flyout {
	id: root
	name: "calendar"
	implicitWidth: 360
	implicitHeight: 590

	property date month: new Date()
	onVisibleChanged: if (visible) month = new Date(Desk.clock.date.getFullYear(), Desk.clock.date.getMonth(), 1)

	readonly property int firstDay: Qt.locale().firstDayOfWeek // 0 = Sunday
	readonly property var days: {
		const y = root.month.getFullYear(), m = root.month.getMonth();
		const first = new Date(y, m, 1);
		const offset = (first.getDay() - root.firstDay + 7) % 7;
		const start = new Date(y, m, 1 - offset);
		const out = [];
		for (let i = 0; i < 42; i++)
			out.push(new Date(start.getFullYear(), start.getMonth(), start.getDate() + i));
		return out;
	}

	WText {
		x: 24
		y: 18
		text: Qt.formatTime(Desk.clock.date, "HH:mm:ss")
		font.family: Theme.fontLight
		font.pixelSize: 44
	}
	WText {
		x: 26
		y: 76
		text: Qt.formatDate(Desk.clock.date, "dddd, d MMMM yyyy")
		color: Theme.accentLighter
		font.pixelSize: Theme.fontNormal + 1
	}
	Rectangle {
		y: 112
		width: parent.width
		height: 1
		color: "#333333"
	}

	WText {
		x: 24
		y: 126
		text: Qt.formatDate(root.month, "MMMM yyyy")
		font.pixelSize: Theme.fontBody + 1
	}
	Row {
		anchors.right: parent.right
		anchors.rightMargin: 14
		y: 118
		HoverButton {
			width: 36
			height: 36
			onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() - 1, 1)
			Icon {
				anchors.centerIn: parent
				name: "chevron-up"
				size: 12
			}
		}
		HoverButton {
			width: 36
			height: 36
			onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() + 1, 1)
			Icon {
				anchors.centerIn: parent
				name: "chevron-down"
				size: 12
			}
		}
	}

	Grid {
		id: grid
		x: 12
		y: 164
		columns: 7
		Repeater {
			model: 7
			delegate: WText {
				required property int index
				width: 48
				height: 32
				horizontalAlignment: Text.AlignHCenter
				text: Qt.locale("en_US").dayName((root.firstDay + index) % 7, Locale.ShortFormat).slice(0, 2)
				font.pixelSize: Theme.fontNormal
			}
		}
		Repeater {
			model: root.days
			delegate: Rectangle {
				id: day
				required property var modelData
				readonly property bool today: modelData.toDateString() === Desk.clock.date.toDateString()
				readonly property bool inMonth: modelData.getMonth() === root.month.getMonth()
				width: 48
				height: 44
				color: day.today ? Theme.accent : "transparent"
				border.width: dayArea.containsMouse ? 2 : 0
				border.color: day.today ? "#ffffff" : "#808080"
				Rectangle {
					visible: day.today
					anchors.fill: parent
					anchors.margins: 2
					color: "transparent"
					border.width: 1
					border.color: "#1f1f1f"
				}
				WText {
					anchors.centerIn: parent
					text: day.modelData.getDate()
					color: day.inMonth || day.today ? Theme.text : Theme.textDisabled
					font.pixelSize: Theme.fontBody - 1
				}
				MouseArea {
					id: dayArea
					anchors.fill: parent
					hoverEnabled: true
				}
			}
		}
	}

	Rectangle {
		y: grid.y + grid.height + 10
		width: parent.width
		height: 1
		color: "#333333"
	}
	WText {
		x: 24
		y: grid.y + grid.height + 22
		text: "Today"
		font.pixelSize: Theme.fontBody
		font.bold: true
	}
	WText {
		x: 24
		y: grid.y + grid.height + 48
		text: "No events"
		color: Theme.textDim
	}
	WText {
		anchors.right: parent.right
		anchors.rightMargin: 16
		y: grid.y + grid.height + 22
		text: "Hide agenda"
		color: Theme.accentLighter
	}
}
