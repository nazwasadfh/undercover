pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Spotlight: a search field in the upper middle of the screen; the results
// (the top hit, apps, a sum worked out, the web) open below it.
PanelWindow {
	id: root
	required property var bar
	readonly property bool shown: Desk.isOpen("spotlight", root.bar.screenName)
	readonly property int pad: 40
	property int selected: 0

	readonly property string query: input.text.trim()
	// a sum, worked out as you type, as Spotlight does
	readonly property string sum: {
		const q = root.query.replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, ".");
		if (!/^[0-9+\-*/().%^ ]+$/.test(q) || !/[0-9]/.test(q) || !/[+\-*/%^]/.test(q))
			return "";
		try {
			const v = Function('"use strict"; return (' + q.replace(/\^/g, "**") + ");")();
			if (typeof v !== "number" || !isFinite(v))
				return "";
			return String(Math.round(v * 1e10) / 1e10);
		} catch (e) {
			return "";
		}
	}
	readonly property var apps: Desk.searchApps(root.query, 8)
	// the rows: { kind, title, subtitle, icon, act, section }
	readonly property var rows: {
		const out = [];
		if (!root.query)
			return out;
		if (root.sum !== "")
			out.push({ section: "Calculator", title: root.query + " = " + root.sum, subtitle: "Copy to clipboard", icon: "", glyph: "=", act: () => Desk.run(["sh", "-c", 'command -v wl-copy >/dev/null && printf %s "$0" | wl-copy', root.sum]) });
		root.apps.forEach((e, i) => {
			const entry = e;
			out.push({ section: i === 0 ? "Top Hit" : (i === 1 ? "Applications" : ""), title: entry.name, subtitle: i === 0 ? "Application" : (entry.genericName || ""), icon: Theme.appIcon(entry.icon), act: () => Desk.launch(entry) });
		});
		const q = root.query;
		out.push({ section: "Search the Web", title: "Search the web for “" + q + "”", subtitle: "", icon: "", glyph: "🔍", act: () => Desk.webSearch(q) });
		return out;
	}
	readonly property var current: root.selected < root.rows.length ? root.rows[root.selected] : null

	screen: root.bar.screen
	visible: root.shown
	anchors.top: true
	margins.top: Math.round((root.screen ? root.screen.height : 1080) * 0.2) - root.pad
	exclusionMode: ExclusionMode.Ignore
	implicitWidth: 680 + 2 * root.pad
	implicitHeight: 600 + 2 * root.pad
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "undercover-spotlight"
	WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	color: "transparent"
	mask: Region {
		item: panel
	}

	onShownChanged: {
		if (root.shown) {
			input.text = Desk.searchText;
			input.selectAll();
			input.forceActiveFocus();
			root.selected = 0;
			openAnim.restart();
		}
	}
	Connections {
		target: Desk
		function onSearchTextChanged() {
			if (Desk.popup === "spotlight" && Desk.searchText !== "" && input.text !== Desk.searchText)
				input.text = Desk.searchText;
		}
	}

	HyprlandFocusGrab {
		active: root.shown
		windows: [root]
		onCleared: Desk.closeAll()
	}

	MPanel {
		id: panel
		x: root.pad
		y: root.pad
		width: 680
		height: 54 + (root.rows.length ? list.height + 9 : 0)
		radius: 14
		color: "#d9f2f2f4"

		NumberAnimation {
			id: openAnim
			target: panel
			property: "opacity"
			from: 0
			to: 1
			duration: 140
		}

		Icon {
			x: 18
			y: 16
			name: "m-search"
			size: 22
			opacity: 0.6
		}
		TextInput {
			id: input
			x: 54
			y: 0
			width: parent.width - 70
			height: 54
			verticalAlignment: TextInput.AlignVCenter
			font.family: Theme.mFontDisplay
			font.pixelSize: 23
			font.weight: Font.Light
			color: Theme.mText
			selectionColor: "#b3d7ff"
			selectedTextColor: Theme.mText
			onTextChanged: root.selected = 0
			Keys.onEscapePressed: Desk.closeAll()
			Keys.onDownPressed: root.selected = Math.min(root.rows.length - 1, root.selected + 1)
			Keys.onUpPressed: root.selected = Math.max(0, root.selected - 1)
			Keys.onTabPressed: root.selected = (root.selected + 1) % Math.max(1, root.rows.length)
			onAccepted: {
				if (root.current)
					root.current.act();
			}
			MText {
				visible: input.text === ""
				anchors.verticalCenter: parent.verticalCenter
				text: "Spotlight Search"
				font.family: Theme.mFontDisplay
				font.pixelSize: 23
				font.weight: Font.Light
				color: Theme.mTextFaint
			}
		}

		Rectangle {
			visible: root.rows.length > 0
			y: 54
			x: 0
			width: parent.width
			height: 1
			color: Theme.mSeparator
		}

		// the results on the left, the selected one in detail on the right
		Item {
			id: list
			visible: root.rows.length > 0
			y: 58
			width: parent.width
			height: Math.min(440, Math.max(column.implicitHeight + 6, preview.implicitHeight + 24))

			Column {
				id: column
				x: 8
				width: 300
				Repeater {
					model: root.rows
					delegate: Column {
						id: rowItem
						required property var modelData
						required property int index
						width: column.width
						MText {
							visible: rowItem.modelData.section !== ""
							x: 10
							height: 24
							text: rowItem.modelData.section
							font.pixelSize: 11
							font.weight: Font.DemiBold
							color: Theme.mTextDim
						}
						Rectangle {
							width: column.width
							height: 30
							radius: 6
							color: root.selected === rowItem.index ? Theme.mHighlight : (rowArea.containsMouse ? "#14000000" : "transparent")
							Image {
								visible: rowItem.modelData.icon !== ""
								x: 8
								anchors.verticalCenter: parent.verticalCenter
								width: 22
								height: 22
								sourceSize.width: 44
								sourceSize.height: 44
								source: rowItem.modelData.icon
								smooth: true
								mipmap: true
							}
							MText {
								visible: rowItem.modelData.icon === ""
								x: 8
								width: 22
								anchors.verticalCenter: parent.verticalCenter
								horizontalAlignment: Text.AlignHCenter
								text: rowItem.modelData.glyph || ""
								font.pixelSize: 15
								font.weight: Font.DemiBold
								color: root.selected === rowItem.index ? "#ffffff" : Theme.mTextDim
							}
							MText {
								x: 38
								width: parent.width - 46
								anchors.verticalCenter: parent.verticalCenter
								text: rowItem.modelData.title
								color: root.selected === rowItem.index ? "#ffffff" : Theme.mText
							}
							MouseArea {
								id: rowArea
								anchors.fill: parent
								hoverEnabled: true
								onClicked: rowItem.modelData.act()
								onContainsMouseChanged: {
									if (containsMouse)
										root.selected = rowItem.index;
								}
							}
						}
					}
				}
			}

			Rectangle {
				x: 316
				width: 1
				height: parent.height
				color: Theme.mSeparator
			}

			// the preview of the selected result
			Column {
				id: preview
				x: 317
				width: parent.width - 317
				anchors.verticalCenter: parent.verticalCenter
				spacing: 10
				Image {
					visible: !!root.current && root.current.icon !== ""
					anchors.horizontalCenter: parent.horizontalCenter
					width: 96
					height: 96
					sourceSize.width: 192
					sourceSize.height: 192
					source: root.current ? root.current.icon : ""
					smooth: true
					mipmap: true
				}
				MText {
					visible: !!root.current && root.current.icon === ""
					anchors.horizontalCenter: parent.horizontalCenter
					text: root.current ? (root.current.section === "Calculator" ? root.sum : root.current.glyph || "") : ""
					font.family: Theme.mFontDisplay
					font.pixelSize: root.current && root.current.section === "Calculator" ? 40 : 48
					font.weight: Font.Light
				}
				MText {
					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 40
					horizontalAlignment: Text.AlignHCenter
					text: root.current ? (root.current.section === "Calculator" ? root.query : root.current.title) : ""
					font.pixelSize: 17
					font.weight: Font.DemiBold
					wrapMode: Text.Wrap
					maximumLineCount: 2
				}
				MText {
					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 40
					horizontalAlignment: Text.AlignHCenter
					text: root.current ? root.current.subtitle : ""
					color: Theme.mTextDim
					wrapMode: Text.Wrap
					maximumLineCount: 3
				}
			}
		}
	}
}
