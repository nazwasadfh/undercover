import QtQuick

// Windows 10 slider: thin track, accent fill, accent pill thumb.
Item {
	id: root
	property real value: 0 // 0..1
	signal moved(real value)
	implicitHeight: 32

	function setFrom(x) {
		const v = Math.max(0, Math.min(1, (x - thumb.width / 2) / (root.width - thumb.width)));
		root.moved(v);
	}

	Rectangle {
		id: track
		anchors.verticalCenter: parent.verticalCenter
		x: thumb.width / 2
		width: root.width - thumb.width
		height: 2
		color: "#808080"
	}
	Rectangle {
		anchors.verticalCenter: parent.verticalCenter
		x: track.x
		width: track.width * root.value
		height: 2
		color: Theme.accent
	}
	Rectangle {
		id: thumb
		width: 8
		height: 24
		radius: 4
		anchors.verticalCenter: parent.verticalCenter
		x: (root.width - width) * root.value
		color: area.pressed ? "#cccccc" : (area.containsMouse ? "#f2f2f2" : Theme.accent)
	}
	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		onPressed: m => root.setFrom(m.x)
		onPositionChanged: m => { if (pressed) root.setFrom(m.x) }
		onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.02 : -0.02))))
	}
}
