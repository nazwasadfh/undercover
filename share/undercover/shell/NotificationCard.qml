pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// A notification as Windows 10 or 11 draws it, in a toast or in the
// Action Center / notification centre.
Rectangle {
	id: root
	required property var notification
	property bool inCenter: false
	readonly property bool fluent: Theme.win11
	signal closed

	readonly property string imageSource: {
		const n = root.notification;
		if (!n)
			return "";
		if (n.image)
			return n.image;
		if (n.appIcon)
			return Theme.appIcon(n.appIcon);
		return "";
	}

	implicitHeight: content.implicitHeight + 24
	color: root.fluent ? (root.inCenter ? (hover.hovered ? Theme.fCardHover : Theme.fCard) : (hover.hovered ? "#ffffff" : "#f9f9f9")) : (root.inCenter ? (hover.hovered ? "#3a3a3a" : "#2b2b2b") : (hover.hovered ? "#2b2b2b" : Theme.flyoutSolid))
	radius: root.fluent ? Theme.fRadius : 0
	border.width: root.inCenter && !root.fluent ? 0 : 1
	border.color: root.fluent ? (root.inCenter ? "#0f000000" : Theme.fStroke) : "#3a3a3a"

	HoverHandler {
		id: hover
	}
	MouseArea {
		anchors.fill: parent
		onClicked: {
			const n = root.notification;
			const def = n.actions.find(a => a.identifier === "default");
			if (def)
				def.invoke();
			else if (root.inCenter)
				n.dismiss();
			root.closed();
		}
	}

	Column {
		id: content
		x: 12
		y: 12
		width: parent.width - 24
		spacing: 8

		// toast header: app icon and name
		Row {
			visible: !root.inCenter
			spacing: 8
			height: 16
			AppIcon {
				size: 16
				iconName: root.notification.appIcon || root.notification.desktopEntry
			}
			WText {
				text: root.notification.appName || "Notification"
				color: root.fluent ? Theme.fText : Theme.textDim
				font.family: root.fluent ? Theme.fFont : Theme.font
				font.pixelSize: Theme.fontNormal
			}
		}

		Row {
			width: parent.width
			spacing: 12
			Image {
				id: img
				visible: root.imageSource !== "" && status === Image.Ready
				width: visible ? 48 : 0
				height: 48
				source: root.imageSource
				sourceSize.width: 96
				sourceSize.height: 96
				fillMode: Image.PreserveAspectFit
				asynchronous: true
			}
			Column {
				width: parent.width - (img.visible ? 60 : 0)
				spacing: 2
				WText {
					width: parent.width - 24
					text: root.notification.summary
					color: root.fluent ? Theme.fText : Theme.text
					font.family: root.fluent ? Theme.fFont : Theme.font
					font.pixelSize: root.fluent ? 14 : Theme.fontBody + 1
					font.weight: Font.DemiBold
					elide: Text.ElideRight
				}
				WText {
					visible: text !== ""
					width: parent.width
					text: root.notification.body
					color: root.fluent ? Theme.fTextDim : Theme.textDim
					font.family: root.fluent ? Theme.fFont : Theme.font
					textFormat: Text.StyledText
					font.pixelSize: Theme.fontBody - 1
					wrapMode: Text.Wrap
					maximumLineCount: root.inCenter ? 4 : 3
					elide: Text.ElideRight
					verticalAlignment: Text.AlignTop
				}
			}
		}

		Row {
			visible: root.notification.actions.filter(a => a.identifier !== "default").length > 0
			width: parent.width
			spacing: 4
			Repeater {
				model: root.notification.actions.filter(a => a.identifier !== "default")
				delegate: HoverButton {
					id: actionButton
					required property var modelData
					width: (content.width - 4 * (root.notification.actions.length - 1)) / Math.max(1, root.notification.actions.filter(a => a.identifier !== "default").length)
					height: 32
					radius: root.fluent ? Theme.fRadiusSmall : 0
					baseColor: root.fluent ? Theme.fCard : "#33ffffff"
					hoverColor: root.fluent ? Theme.fCardHover : "#4dffffff"
					border.width: root.fluent ? 1 : 0
					border.color: "#14000000"
					onClicked: {
						actionButton.modelData.invoke();
						root.closed();
					}
					WText {
						anchors.centerIn: parent
						width: parent.width - 12
						horizontalAlignment: Text.AlignHCenter
						text: actionButton.modelData.text
						color: root.fluent ? Theme.fText : Theme.text
						font.family: root.fluent ? Theme.fFont : Theme.font
					}
				}
			}
		}
	}

	HoverButton {
		visible: hover.hovered
		anchors.right: parent.right
		anchors.top: parent.top
		width: 32
		height: 32
		radius: root.fluent ? Theme.fRadiusSmall : 0
		hoverColor: root.fluent ? Theme.fHover : Theme.hover
		pressColor: root.fluent ? Theme.fPress : Theme.pressed
		anchors.margins: root.fluent ? 4 : 0
		onClicked: {
			if (root.inCenter)
				root.notification.dismiss();
			root.closed();
		}
		Icon {
			anchors.centerIn: parent
			dark: root.fluent
			name: "close"
			size: 10
		}
	}
}
