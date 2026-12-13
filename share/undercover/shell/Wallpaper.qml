import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop background with the Recycle Bin icon.
PanelWindow {
	id: root
	required property var modelData

	screen: root.modelData
	anchors {
		top: true
		left: true
		right: true
		bottom: true
	}
	exclusionMode: ExclusionMode.Ignore
	WlrLayershell.layer: WlrLayer.Background
	WlrLayershell.namespace: "undercover-wallpaper"
	color: "#0a3a7a"

	Image {
		anchors.fill: parent
		source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
		fillMode: Image.PreserveAspectCrop
		asynchronous: true
		sourceSize.width: root.width
		sourceSize.height: root.height
	}

	MouseArea {
		anchors.fill: parent
		onClicked: Desk.closeAll()
	}

	// Recycle Bin
	Rectangle {
		id: bin
		property bool selected: false
		x: 6
		y: 6
		width: 76
		height: 74
		radius: Theme.win11 ? 4 : 0
		color: bin.selected ? "#664aa3df" : (binArea.containsMouse ? "#334aa3df" : "transparent")
		border.width: bin.selected || binArea.containsMouse ? 1 : 0
		border.color: "#994aa3df"
		Icon {
			anchors.horizontalCenter: parent.horizontalCenter
			y: 4
			size: 44
			name: "recycle-bin"
		}
		WText {
			anchors.horizontalCenter: parent.horizontalCenter
			y: 50
			text: "Recycle Bin"
			style: Text.Raised
			styleColor: "#80000000"
		}
		MouseArea {
			id: binArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: bin.selected = true
			onDoubleClicked: {
				bin.selected = false;
				Desk.run(["xdg-open", "trash:///"]);
			}
		}
	}
}
