pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications

// A notification as macOS draws it: a rounded frosted card, the app icon on
// the left, the title in bold, the time on the right, a close button on the
// corner while the pointer is over it.
Item {
	id: root
	required property var notification
	property bool inCenter: false
	signal closed

	readonly property string appIconSource: {
		const n = root.notification;
		if (!n)
			return "";
		if (n.appIcon)
			return Theme.appIcon(n.appIcon);
		if (n.desktopEntry)
			return Theme.appIcon(DesktopEntries.heuristicLookup(n.desktopEntry)?.icon ?? n.desktopEntry);
		return Theme.appIcon("");
	}
	readonly property var buttons: root.notification ? Array.from(root.notification.actions || []).filter(a => a.identifier !== "default").slice(0, 2) : []

	implicitHeight: card.height

	RectangularShadow {
		anchors.fill: card
		radius: card.radius
		offset.y: 4
		blur: 18
		color: root.inCenter ? "#1f000000" : "#33000000"
	}
	Rectangle {
		id: card
		width: parent.width
		height: Math.max(64, content.implicitHeight + 22) + (root.buttons.length ? 34 : 0)
		radius: 16
		color: hover.hovered ? "#ebf6f6f8" : "#d9f4f4f6"
		border.width: 1
		border.color: "#1f000000"
		clip: true

		MouseArea {
			anchors.fill: parent
			onClicked: {
				const n = root.notification;
				const def = Array.from(n.actions || []).find(a => a.identifier === "default");
				if (def)
					def.invoke();
				root.closed();
			}
		}

		Image {
			id: appIcon
			x: 12
			y: 12
			width: 34
			height: 34
			source: root.appIconSource
			sourceSize.width: 68
			sourceSize.height: 68
			smooth: true
			mipmap: true
			asynchronous: true
		}

		Column {
			id: content
			anchors.left: appIcon.right
			anchors.leftMargin: 10
			anchors.right: parent.right
			anchors.rightMargin: 12
			y: 11
			spacing: 1
			Item {
				width: parent.width
				height: title.implicitHeight
				MText {
					id: title
					anchors.left: parent.left
					anchors.right: when.left
					anchors.rightMargin: 8
					text: root.notification ? (root.notification.summary || root.notification.appName) : ""
					font.weight: Font.Bold
				}
				MText {
					id: when
					anchors.right: parent.right
					text: "now"
					color: Theme.mTextDim
					font.pixelSize: 12
				}
			}
			MText {
				width: parent.width
				text: root.notification ? root.notification.body : ""
				textFormat: Text.StyledText
				wrapMode: Text.Wrap
				maximumLineCount: root.inCenter ? 4 : 3
				visible: text !== ""
			}
		}

		// actions, side by side at the bottom
		Row {
			visible: root.buttons.length > 0
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 8
			anchors.right: parent.right
			anchors.rightMargin: 10
			spacing: 6
			Repeater {
				model: root.buttons
				delegate: Rectangle {
					id: act
					required property var modelData
					width: Math.max(80, actLabel.implicitWidth + 20)
					height: 24
					radius: 6
					color: actArea.pressed ? "#33000000" : (actArea.containsMouse ? "#26000000" : "#1a000000")
					MText {
						id: actLabel
						anchors.centerIn: parent
						text: act.modelData.text
						font.pixelSize: 12
					}
					MouseArea {
						id: actArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: {
							act.modelData.invoke();
							root.closed();
						}
					}
				}
			}
		}
	}

	// close: a round button on the top left corner
	Rectangle {
		visible: hover.hovered
		x: -6
		y: -6
		width: 20
		height: 20
		radius: 10
		color: closeArea.containsMouse ? "#f4f4f6" : "#e6e6e8"
		border.width: 1
		border.color: "#26000000"
		Icon {
			anchors.centerIn: parent
			name: "m-close"
			size: 10
		}
		MouseArea {
			id: closeArea
			anchors.fill: parent
			anchors.margins: -2
			hoverEnabled: true
			onClicked: {
				root.notification.dismiss();
				root.closed();
			}
		}
	}

	HoverHandler {
		id: hover
	}
}
