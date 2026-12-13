import QtQuick

// A square SVG/theme icon drawn crisp at its size.
Image {
	id: root
	property string name: ""
	property real size: 16
	source: root.name ? Theme.icon(root.name) : ""
	width: root.size
	height: root.size
	sourceSize.width: root.size * 2
	sourceSize.height: root.size * 2
	fillMode: Image.PreserveAspectFit
	smooth: true
	asynchronous: false
}
