import QtQuick

// Windows 11 slider: a thin rounded track, accent fill, round thumb with an
// accent dot that grows on hover.
Item {
	id: root
	property real value: 0 // 0..1
	signal moved(real value)
	implicitHeight: 32

	function setFrom(x) {
		root.moved(Math.max(0, Math.min(1, (x - thumb.width / 2) / (root.width - thumb.width))));
	}

	Rectangle {
		id: track
		anchors.verticalCenter: parent.verticalCenter
		x: thumb.width / 2
		width: root.width - thumb.width
		height: 4
		radius: 2
		color: "#72000000"
	}
	Rectangle {
		anchors.verticalCenter: parent.verticalCenter
		x: track.x
		width: track.width * root.value
		height: 4
		radius: 2
		color: Theme.fAccent
	}
	Rectangle {
		id: thumb
		width: 20
		height: 20
		radius: 10
		anchors.verticalCenter: parent.verticalCenter
		x: (root.width - width) * root.value
		color: "#ffffff"
		border.width: 1
		border.color: "#1f000000"
		Rectangle {
			anchors.centerIn: parent
			width: area.pressed ? 10 : (area.containsMouse ? 14 : 12)
			height: width
			radius: width / 2
			color: Theme.fAccent
			Behavior on width {
				NumberAnimation {
					duration: 90
				}
			}
		}
	}
	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		onPressed: m => root.setFrom(m.x)
		onPositionChanged: m => {
			if (pressed)
				root.setFrom(m.x);
		}
		onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.02 : -0.02))))
	}
}
