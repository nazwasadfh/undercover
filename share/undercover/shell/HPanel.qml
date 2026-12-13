import QtQuick

// A panel of hackermode's console: a dark translucent box with a hairline,
// accent ticks at the corners and a small title cut into the top edge.
Item {
	id: root
	property string title: ""
	property string note: "" // right side of the title, dim
	default property alias content: inner.data

	Rectangle {
		anchors.fill: parent
		color: Theme.hBox
		border.width: 1
		border.color: Theme.hFaint
	}
	Repeater {
		model: [[0, 0], [1, 0], [0, 1], [1, 1]]
		delegate: Item {
			id: corner
			required property var modelData
			readonly property bool r: corner.modelData[0] === 1
			readonly property bool b: corner.modelData[1] === 1
			x: corner.r ? root.width - 10 : 0
			y: corner.b ? root.height - 10 : 0
			width: 10
			height: 10
			Rectangle { y: corner.b ? 9 : 0; width: 10; height: 1; color: Theme.hAccent }
			Rectangle { x: corner.r ? 9 : 0; width: 1; height: 10; color: Theme.hAccent }
		}
	}
	Row {
		x: 14
		y: 9
		spacing: 8
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: 6
			height: 6
			color: Theme.hAccent
		}
		HText {
			text: root.title
			font.pixelSize: 11
			font.bold: true
			font.letterSpacing: 1.5
			color: Theme.hAccent
		}
	}
	HText {
		anchors.right: parent.right
		anchors.rightMargin: 14
		y: 9
		text: root.note
		font.pixelSize: 11
		color: Theme.hDim
	}
	Item {
		id: inner
		anchors.fill: parent
		anchors.topMargin: 32
		anchors.leftMargin: 14
		anchors.rightMargin: 14
		anchors.bottomMargin: 12
	}
}
