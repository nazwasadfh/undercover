import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop background, with the Recycle Bin icon on Windows and the widgets
// on macOS.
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
		id: picture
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

	// macOS: how light is the top of the wallpaper, under the menu bar
	Canvas {
		id: probe
		readonly property string src: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
		visible: Theme.macos && probe.src !== ""
		z: -1
		width: 48
		height: 48
		renderTarget: Canvas.Image
		renderStrategy: Canvas.Immediate
		onSrcChanged: if (probe.src) probe.loadImage(probe.src)
		Component.onCompleted: if (probe.src) probe.loadImage(probe.src)
		onImageLoaded: probe.requestPaint()
		onPaint: {
			if (!probe.isImageLoaded(probe.src))
				return;
			const ctx = probe.getContext("2d");
			ctx.drawImage(probe.src, 0, 0, 48, 48);
			const d = ctx.getImageData(0, 0, 48, 2).data;
			let sum = 0;
			for (let i = 0; i < d.length; i += 4)
				sum += (0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255;
			Theme.mBarOnDark = sum / (d.length / 4) < 0.62;
		}
	}

	MacWidgets {
		visible: Theme.macos && !Theme.macshell && Theme.mWidgets
		backdrop: picture
		x: 22
		y: Theme.mMenuBarHeight + 16
	}

	// Recycle Bin (Windows only: a Mac keeps its Trash in the Dock)
	Rectangle {
		id: bin
		property bool selected: false
		visible: !Theme.macos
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
