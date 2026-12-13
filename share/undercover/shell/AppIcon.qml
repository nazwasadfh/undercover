import QtQuick

// An application icon from the icon theme (or a file path).
Image {
	id: root
	property string iconName: ""
	property real size: 24
	source: Theme.appIcon(root.iconName)
	width: root.size
	height: root.size
	sourceSize.width: root.size * 2
	sourceSize.height: root.size * 2
	fillMode: Image.PreserveAspectFit
	smooth: true
	mipmap: true
	asynchronous: true
}
