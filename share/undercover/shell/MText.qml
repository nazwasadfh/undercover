import QtQuick

// Text in the macOS style: the system font, dark on light.
Text {
	color: Theme.mText
	font.family: Theme.mFont
	font.pixelSize: 13
	elide: Text.ElideRight
	verticalAlignment: Text.AlignVCenter
	renderType: Text.NativeRendering
}
