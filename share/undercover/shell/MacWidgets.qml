pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris

// The desktop widgets of macOS Tahoe, at the top left of the wallpaper: a
// clock and a calendar, and Now Playing while something plays. Each one is
// Liquid Glass: the wallpaper under it, blurred, through a light tint.
Item {
	id: root
	property Item backdrop // the wallpaper picture
	readonly property int unit: 164 // a small widget
	readonly property int gap: 16
	readonly property var player: {
		const all = Mpris.players.values;
		return all.find(p => p.isPlaying) ?? all.find(p => p.trackTitle) ?? null;
	}

	width: 2 * root.unit + root.gap
	height: column.implicitHeight

	SystemClock {
		id: clock
		precision: SystemClock.Seconds
	}

	// ---------------------------------------------------------------- a widget
	component Widget: Item {
		id: w
		property real radius: 24
		default property alias content: inside.data
		readonly property int m: 40 // the blur reaches this far around it

		// the wallpaper under the widget, blurred and cut to its shape
		ShaderEffectSource {
			id: under
			visible: false
			sourceItem: root.backdrop
			sourceRect: {
				root.x;
				root.y;
				w.x;
				w.y;
				const p = w.mapToItem(root.backdrop, 0, 0);
				return Qt.rect(p.x - w.m, p.y - w.m, w.width + 2 * w.m, w.height + 2 * w.m);
			}
			width: w.width + 2 * w.m
			height: w.height + 2 * w.m
		}
		Item {
			id: frosted
			visible: false
			width: w.width
			height: w.height
			layer.enabled: true
			MultiEffect {
				x: -w.m
				y: -w.m
				width: under.width
				height: under.height
				source: under
				autoPaddingEnabled: false
				blurEnabled: true
				blur: 1
				blurMax: 48
				saturation: 0.35
			}
		}
		Rectangle {
			id: shape
			visible: false
			width: w.width
			height: w.height
			radius: w.radius
			layer.enabled: true
		}
		RectangularShadow {
			anchors.fill: parent
			radius: w.radius
			offset.y: 6
			blur: 22
			color: "#26000000"
		}
		MultiEffect {
			anchors.fill: parent
			source: frosted
			maskEnabled: true
			maskSource: shape
		}
		MGlass {
			anchors.fill: parent
			radius: w.radius
			color: Theme.mWidget
		}
		Item {
			id: inside
			anchors.fill: parent
		}
	}

	Column {
		id: column
		spacing: root.gap

		Row {
			spacing: root.gap

			// ------------------------------------------------------------ Clock
			Widget {
				width: root.unit
				height: root.unit
				Canvas {
					id: face
					anchors.fill: parent
					anchors.margins: 12
					renderTarget: Canvas.Image
					property int s: clock.seconds
					onSChanged: face.requestPaint()
					onPaint: {
						const ctx = face.getContext("2d");
						const r = width / 2;
						ctx.reset();
						ctx.translate(r, r);
						// the dial
						ctx.beginPath();
						ctx.arc(0, 0, r, 0, 2 * Math.PI);
						ctx.fillStyle = "#ffffff";
						ctx.fill();
						// minute ticks, longer at the hours
						for (let i = 0; i < 60; i++) {
							const a = i * Math.PI / 30;
							const hour = i % 5 === 0;
							ctx.beginPath();
							ctx.lineWidth = hour ? 1.6 : 0.8;
							ctx.strokeStyle = hour ? "#1d1d1f" : "#a1a1a6";
							ctx.moveTo(Math.sin(a) * (r - 3), -Math.cos(a) * (r - 3));
							ctx.lineTo(Math.sin(a) * (r - (hour ? 9 : 6)), -Math.cos(a) * (r - (hour ? 9 : 6)));
							ctx.stroke();
						}
						ctx.fillStyle = "#1d1d1f";
						ctx.font = "600 15px '" + Theme.mFontDisplay + "'";
						ctx.textAlign = "center";
						ctx.textBaseline = "middle";
						for (let h = 1; h <= 12; h++) {
							const a = h * Math.PI / 6;
							ctx.fillText(String(h), Math.sin(a) * (r - 21), -Math.cos(a) * (r - 21) + 1);
						}
						const d = clock.date;
						const sec = d.getSeconds(), min = d.getMinutes() + sec / 60, hr = (d.getHours() % 12) + min / 60;
						function hand(angle, len, width, color, tail) {
							ctx.save();
							ctx.rotate(angle);
							ctx.beginPath();
							ctx.lineCap = "round";
							ctx.lineWidth = width;
							ctx.strokeStyle = color;
							ctx.moveTo(0, tail);
							ctx.lineTo(0, -len);
							ctx.stroke();
							ctx.restore();
						}
						hand(hr * Math.PI / 6, r * 0.5, 4, "#1d1d1f", 0);
						hand(min * Math.PI / 30, r * 0.76, 3, "#1d1d1f", 0);
						hand(sec * Math.PI / 30, r * 0.84, 1.2, "#ff9f0a", r * 0.16);
						ctx.beginPath();
						ctx.arc(0, 0, 3.5, 0, 2 * Math.PI);
						ctx.fillStyle = "#ff9f0a";
						ctx.fill();
						ctx.beginPath();
						ctx.arc(0, 0, 1.4, 0, 2 * Math.PI);
						ctx.fillStyle = "#ffffff";
						ctx.fill();
					}
				}
			}

			// ------------------------------------------------------------ Calendar
			Widget {
				id: cal
				readonly property date today: clock.date
				readonly property int year: cal.today.getFullYear()
				readonly property int month: cal.today.getMonth()
				// Monday first, as in most of Europe
				readonly property int lead: (new Date(cal.year, cal.month, 1).getDay() + 6) % 7
				readonly property int days: new Date(cal.year, cal.month + 1, 0).getDate()
				width: root.unit
				height: root.unit
				MText {
					x: 14
					y: 12
					text: Qt.locale("en_GB").monthName(cal.month, Locale.LongFormat).toUpperCase()
					color: "#ff3b30"
					font.pixelSize: 11
					font.weight: Font.Bold
				}
				Grid {
					x: 10
					y: 32
					columns: 7
					Repeater {
						model: ["M", "T", "W", "T", "F", "S", "S"].concat(Array(cal.lead).fill("")).concat(Array.from({ length: cal.days }, (_, i) => String(i + 1)))
						delegate: Item {
							id: day
							required property string modelData
							required property int index
							readonly property bool head: day.index < 7
							readonly property bool isToday: day.modelData === String(cal.today.getDate()) && !day.head
							width: 20.5
							height: 17.5
							Rectangle {
								visible: day.isToday
								anchors.centerIn: parent
								width: 17
								height: 17
								radius: 8.5
								color: "#ff3b30"
							}
							MText {
								anchors.centerIn: parent
								text: day.modelData
								font.pixelSize: day.head ? 9 : 10
								font.weight: day.head || day.isToday ? Font.Bold : Font.DemiBold
								color: day.isToday ? "#ffffff" : (day.head ? Theme.mTextDim : ((day.index % 7) >= 5 ? Theme.mTextDim : Theme.mText))
							}
						}
					}
				}
			}
		}

		// ---------------------------------------------------------------- Now Playing
		Widget {
			visible: !!root.player
			width: root.width
			height: 92
			Rectangle {
				id: art
				x: 14
				anchors.verticalCenter: parent.verticalCenter
				width: 64
				height: 64
				radius: 12
				color: "#1a000000"
				clip: true
				Image {
					anchors.fill: parent
					source: root.player ? (root.player.trackArtUrl || "") : ""
					fillMode: Image.PreserveAspectCrop
					asynchronous: true
					sourceSize.width: 128
					sourceSize.height: 128
				}
			}
			Column {
				anchors.left: art.right
				anchors.leftMargin: 12
				anchors.right: controls.left
				anchors.rightMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				spacing: 1
				MText {
					width: parent.width
					text: root.player ? (root.player.trackTitle || root.player.identity || "") : ""
					font.pixelSize: 14
					font.weight: Font.DemiBold
				}
				MText {
					width: parent.width
					text: root.player ? (root.player.trackArtist || root.player.identity || "") : ""
					color: Theme.mTextDim
					font.pixelSize: 12
				}
			}
			Row {
				id: controls
				anchors.right: parent.right
				anchors.rightMargin: 12
				anchors.verticalCenter: parent.verticalCenter
				spacing: 2
				Repeater {
					model: [
						{ icon: "m-previous", act: () => root.player && root.player.canGoPrevious && root.player.previous() },
						{ icon: root.player && root.player.isPlaying ? "m-pause" : "m-play", act: () => root.player && root.player.togglePlaying() },
						{ icon: "m-next", act: () => root.player && root.player.canGoNext && root.player.next() }
					]
					delegate: Rectangle {
						id: ctl
						required property var modelData
						width: 32
						height: 32
						radius: 16
						color: ctlArea.pressed ? "#26000000" : (ctlArea.containsMouse ? "#14000000" : "transparent")
						Icon {
							anchors.centerIn: parent
							name: ctl.modelData.icon
							size: 16
						}
						MouseArea {
							id: ctlArea
							anchors.fill: parent
							hoverEnabled: true
							onClicked: ctl.modelData.act()
						}
					}
				}
			}
		}
	}
}
