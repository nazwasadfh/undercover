import QtQuick

// Text in the Windows 11 style: Segoe UI Variable, dark on light.
Text {
	color: Theme.fText
	font.family: Theme.fFont
	font.pixelSize: 14
	elide: Text.ElideRight
	verticalAlignment: Text.AlignVCenter
	renderType: Text.NativeRendering
}
