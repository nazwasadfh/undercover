import QtQuick
import QtQuick.Effects

// A macOS Control Center slider: a thick rounded track, white fill up to a
// round knob, a glyph inside the track on the left.
Item {
	id: root
	property real value: 0 // 0..1
	property string icon: ""
	signal moved(real value)
	implicitHeight: 24

	function setFrom(x) {
		root.moved(Math.max(0, Math.min(1, (x - knob.width / 2) / (root.width - knob.width))));
	}

	Rectangle {
		id: track
		anchors.fill: parent
		radius: height / 2
		color: "#1f000000"
		border.width: 1
		border.color: "#0d000000"
	}
	Rectangle {
		height: parent.height
		width: knob.x + knob.width
		radius: height / 2
		color: "#ffffff"
	}
	Icon {
		x: 7
		anchors.verticalCenter: parent.verticalCenter
		name: root.icon
		size: 13
		opacity: 0.55
	}
	RectangularShadow {
		anchors.fill: knob
		radius: knob.radius
		blur: 6
		offset.y: 1
		color: "#40000000"
	}
	Rectangle {
		id: knob
		width: root.height
		height: root.height
		radius: height / 2
		x: (root.width - width) * root.value
		color: "#ffffff"
		border.width: 1
		border.color: "#14000000"
	}
	MouseArea {
		anchors.fill: parent
		onPressed: m => root.setFrom(m.x)
		onPositionChanged: m => {
			if (pressed)
				root.setFrom(m.x);
		}
		onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.03 : -0.03))))
	}
}
