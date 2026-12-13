import QtQuick
import Quickshell.Services.Pipewire

Flyout {
	id: root
	name: "volume"
	implicitWidth: 360
	implicitHeight: 96

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property real volume: sink?.audio?.volume ?? 0
	readonly property bool muted: sink?.audio?.muted ?? false

	PwObjectTracker {
		objects: [root.sink]
	}

	Row {
		x: 16
		y: 14
		spacing: 8
		WText {
			text: root.sink ? (root.sink.description || root.sink.nickname || root.sink.name) : "No audio output device is installed"
			font.pixelSize: Theme.fontBody
			width: 300
		}
	}

	HoverButton {
		id: mute
		x: 8
		y: 46
		width: 40
		height: 40
		onClicked: if (root.sink?.audio) root.sink.audio.muted = !root.muted
		Icon {
			anchors.centerIn: parent
			size: 20
			name: root.muted || root.volume === 0 ? "volume-mute" : (root.volume < 0.34 ? "volume-1" : (root.volume < 0.67 ? "volume-2" : "volume-3"))
		}
	}
	Slider10 {
		x: 56
		y: 50
		width: 232
		value: root.volume
		onMoved: v => { if (root.sink?.audio) { root.sink.audio.volume = v; root.sink.audio.muted = false; } }
	}
	WText {
		x: 296
		y: 46
		width: 52
		height: 40
		horizontalAlignment: Text.AlignHCenter
		text: Math.round(root.volume * 100)
		font.family: Theme.fontLight
		font.pixelSize: 26
	}
}
