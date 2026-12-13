pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

// A macOS menu, under an item of the menu bar or above a Dock icon.
// items: { text, shortcut, act, enabled (default true), checked, separator,
// header } objects.
PopupWindow {
	id: root
	property Item target
	property bool open: false
	property var items: []
	property bool above: false // above the target, centred (the Dock)
	property var grabWindows: []
	property int minWidth: 200
	readonly property int pad: 22 // room for the shadow

	anchor.item: root.target
	anchor.rect.x: root.above ? root.target.width / 2 : -root.pad + 4
	anchor.rect.y: root.above ? root.pad - 10 : root.target.height - root.pad + 1
	anchor.edges: root.above ? Edges.Top : (Edges.Top | Edges.Left)
	anchor.gravity: root.above ? Edges.Top : (Edges.Bottom | Edges.Right)
	implicitWidth: panel.width + 2 * root.pad
	implicitHeight: panel.height + 2 * root.pad
	color: "transparent"
	visible: root.open
	mask: Region {
		item: panel
	}

	HyprlandFocusGrab {
		active: root.visible
		windows: [root].concat(root.grabWindows)
		onCleared: Desk.closeAll()
	}

	readonly property real widest: {
		let w = 0;
		for (let i = 0; i < rows.count; i++) {
			const it = rows.itemAt(i);
			if (it)
				w = Math.max(w, it.implicitWidth);
		}
		return w;
	}

	MPanel {
		id: panel
		x: root.pad
		y: root.pad
		width: Math.max(root.minWidth, root.widest)
		height: column.implicitHeight + 12
		radius: 13

		Column {
			id: column
			y: 6
			width: parent.width
			Repeater {
				id: rows
				model: root.items
				delegate: Item {
					id: row
					required property var modelData
					readonly property bool enabled: row.modelData.enabled !== false && !row.modelData.header && !!row.modelData.act
					readonly property bool lit: area.containsMouse && row.enabled
					implicitWidth: label.implicitWidth + (keys.text ? keys.implicitWidth + 40 : 0) + 52
					width: column.width
					height: row.modelData.separator ? 11 : 24

					Rectangle {
						visible: !!row.modelData.separator
						x: 14
						width: parent.width - 28
						height: 1
						anchors.verticalCenter: parent.verticalCenter
						color: Theme.mSeparator
					}
					Rectangle {
						visible: row.lit
						x: 6
						width: parent.width - 12
						height: parent.height
						radius: 7
						color: Theme.mHighlight
					}
					MText {
						visible: !!row.modelData.checked
						x: 12
						anchors.verticalCenter: parent.verticalCenter
						text: "✓"
						color: row.lit ? "#ffffff" : Theme.mText
					}
					MText {
						id: label
						visible: !row.modelData.separator
						x: 26
						anchors.verticalCenter: parent.verticalCenter
						width: parent.width - x - (keys.text ? keys.implicitWidth + 24 : 14)
						text: row.modelData.text || ""
						color: row.lit ? "#ffffff" : (row.modelData.header ? Theme.mTextDim : (row.enabled ? Theme.mText : Theme.mTextFaint))
						font.pixelSize: row.modelData.header ? 11 : 13
						font.weight: row.modelData.header ? Font.DemiBold : Font.Normal
					}
					MText {
						id: keys
						visible: !row.modelData.separator
						anchors.right: parent.right
						anchors.rightMargin: 16
						anchors.verticalCenter: parent.verticalCenter
						text: row.modelData.shortcut || ""
						color: row.lit ? "#ffffff" : Theme.mTextFaint
					}
					MouseArea {
						id: area
						anchors.fill: parent
						hoverEnabled: true
						onClicked: {
							if (!row.enabled)
								return;
							const act = row.modelData.act;
							Desk.closeAll();
							act();
						}
					}
				}
			}
		}
	}
}
