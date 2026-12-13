import QtQuick

// Text in hackermode: monospace phosphor green.
Text {
	color: Theme.hGreen
	font.family: Theme.hFont
	font.pixelSize: 12
	elide: Text.ElideRight
	verticalAlignment: Text.AlignVCenter
	renderType: Text.NativeRendering
}
