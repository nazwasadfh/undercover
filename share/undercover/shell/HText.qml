import QtQuick

// Text in hackermode: monospace, light grey.
Text {
	color: Theme.hText
	font.family: Theme.hFont
	font.pixelSize: 12
	elide: Text.ElideRight
	verticalAlignment: Text.AlignVCenter
	renderType: Text.NativeRendering
}
