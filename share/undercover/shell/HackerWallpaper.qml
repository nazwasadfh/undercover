pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// hackermode's desktop: an operations console on a dark grid. Every number
// is live (HackerStats): CPU and its cores, memory, the busiest processes,
// the network with its throughput, the open connections.
PanelWindow {
	id: root
	required property var modelData
	readonly property int pad: 32
	readonly property int gap: 16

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
	color: "#04080b"

	// the user's own picture, if any, far in the back
	Image {
		anchors.fill: parent
		visible: Theme.wallpaper !== ""
		source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
		fillMode: Image.PreserveAspectCrop
		asynchronous: true
		opacity: 0.18
		sourceSize.width: root.width
		sourceSize.height: root.height
	}

	// the grid and the vignette, drawn once
	Canvas {
		anchors.fill: parent
		renderTarget: Canvas.Image
		onPaint: {
			const ctx = getContext("2d");
			ctx.reset();
			ctx.strokeStyle = "rgba(76, 194, 255, 0.045)";
			ctx.lineWidth = 1;
			for (let x = 0.5; x < width; x += 48) {
				ctx.beginPath();
				ctx.moveTo(x, 0);
				ctx.lineTo(x, height);
				ctx.stroke();
			}
			for (let y = 0.5; y < height; y += 48) {
				ctx.beginPath();
				ctx.moveTo(0, y);
				ctx.lineTo(width, y);
				ctx.stroke();
			}
			// small crosses where every fourth line meets
			ctx.strokeStyle = "rgba(76, 194, 255, 0.16)";
			for (let x = 0.5; x < width; x += 192)
				for (let y = 0.5; y < height; y += 192) {
					ctx.beginPath();
					ctx.moveTo(x - 4, y);
					ctx.lineTo(x + 5, y);
					ctx.moveTo(x, y - 4);
					ctx.lineTo(x, y + 5);
					ctx.stroke();
				}
			const g = ctx.createRadialGradient(width / 2, height / 2, height * 0.35, width / 2, height / 2, height);
			g.addColorStop(0, "rgba(0,0,0,0)");
			g.addColorStop(1, "rgba(0,0,0,0.7)");
			ctx.fillStyle = g;
			ctx.fillRect(0, 0, width, height);
		}
	}

	// a faint line sweeping down the screen
	Rectangle {
		width: parent.width
		height: 120
		gradient: Gradient {
			GradientStop { position: 0.0; color: "#004cc2ff" }
			GradientStop { position: 1.0; color: "#0d4cc2ff" }
		}
		NumberAnimation on y {
			from: -120
			to: root.height
			duration: 14000
			loops: Animation.Infinite
		}
	}

	MouseArea {
		anchors.fill: parent
		onClicked: Desk.closeAll()
	}

	// ---------------------------------------------------------------- parts
	// a labelled meter: NAME [████░░░░] 42%
	component Meter: Item {
		id: meter
		property string label: ""
		property real value: 0
		property string detail: Math.round(meter.value * 100) + "%"
		property int labelWidth: 46
		width: parent ? parent.width : 200
		height: 16
		readonly property color tone: meter.value > 0.9 ? Theme.hRed : (meter.value > 0.7 ? Theme.hAmber : Theme.hGreen)
		HText {
			width: meter.labelWidth
			height: parent.height
			text: meter.label
			color: Theme.hDim
			font.pixelSize: 11
		}
		Rectangle {
			x: meter.labelWidth
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width - meter.labelWidth - 74
			height: 6
			color: Theme.hFaint
			Rectangle {
				width: parent.width * Math.max(0, Math.min(1, meter.value))
				height: parent.height
				color: meter.tone
				Behavior on width {
					NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
				}
			}
		}
		HText {
			anchors.right: parent.right
			width: 66
			height: parent.height
			horizontalAlignment: Text.AlignRight
			text: meter.detail
			font.pixelSize: 11
		}
	}

	// ---------------------------------------------------------------- header
	Column {
		id: header
		x: root.pad
		y: Theme.hBarHeight + 24
		spacing: 2
		HText {
			text: Desk.hostName.toUpperCase()
			font.pixelSize: 30
			font.bold: true
			font.letterSpacing: 4
			color: "#e8f1f6"
		}
		HText {
			text: Desk.userName + "@" + Desk.hostName + "   ·   linux " + HackerStats.kernel + "   ·   up " + HackerStats.fmtUptime(HackerStats.uptime) + "   ·   load " + HackerStats.load
			color: Theme.hDim
		}
	}
	Column {
		anchors.right: parent.right
		anchors.rightMargin: root.pad
		y: header.y
		spacing: 2
		HText {
			anchors.right: parent.right
			text: Qt.formatDateTime(Desk.clock.date, "HH:mm:ss")
			font.pixelSize: 30
			font.bold: true
			color: "#e8f1f6"
		}
		HText {
			anchors.right: parent.right
			text: Qt.locale("en_GB").toString(Desk.clock.date, "ddd d MMM yyyy").toUpperCase() + "   ·   " + Qt.formatDateTime(Desk.clock.date, "t")
			color: Theme.hDim
		}
	}

	// ---------------------------------------------------------------- left
	Column {
		id: leftCol
		x: root.pad
		y: header.y + header.height + 26
		width: 470
		spacing: root.gap

		HPanel {
			id: cpuPanel
			title: "CPU"
			note: HackerStats.cpuModel
			width: parent.width
			height: 32 + 12 + 26 + Math.ceil(HackerStats.cores.length / 2) * 18
			Column {
				anchors.fill: parent
				spacing: 8
				Meter {
					label: "ALL"
					value: HackerStats.cpu
				}
				Grid {
					width: parent.width
					columns: 2
					columnSpacing: 20
					rowSpacing: 2
					Repeater {
						model: HackerStats.cores
						delegate: Meter {
							required property real modelData
							required property int index
							width: (parent.width - 20) / 2
							label: "C" + String(index).padStart(2, "0")
							labelWidth: 36
							value: modelData
						}
					}
				}
			}
		}

		HPanel {
			title: "MEMORY"
			note: HackerStats.memUsedGiB.toFixed(1) + " / " + HackerStats.memTotalGiB.toFixed(1) + " GiB"
			width: parent.width
			height: 32 + 12 + 40
			Column {
				anchors.fill: parent
				spacing: 6
				Meter {
					label: "RAM"
					value: HackerStats.mem
				}
				Meter {
					label: "SWAP"
					value: HackerStats.swap
				}
			}
		}

		HPanel {
			title: "PROCESSES"
			note: "by cpu"
			width: parent.width
			height: Math.max(120, root.height - leftCol.y - y - root.pad)
			Column {
				anchors.fill: parent
				spacing: 3
				Row {
					HText { width: 80; text: "PID"; color: Theme.hDim; font.pixelSize: 11 }
					HText { width: 230; text: "NAME"; color: Theme.hDim; font.pixelSize: 11 }
					HText { width: 66; text: "CPU%"; color: Theme.hDim; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
					HText { width: 66; text: "MEM%"; color: Theme.hDim; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
				}
				Repeater {
					model: HackerStats.processes
					delegate: Row {
						id: proc
						required property var modelData
						required property int index
						visible: (proc.index + 2) * 18 < parent.height
						HText { width: 80; text: proc.modelData.pid; color: Theme.hDim }
						HText { width: 230; text: proc.modelData.name }
						HText {
							width: 66
							horizontalAlignment: Text.AlignRight
							text: proc.modelData.cpu.toFixed(1)
							color: proc.modelData.cpu > 50 ? Theme.hAmber : Theme.hGreen
						}
						HText { width: 66; horizontalAlignment: Text.AlignRight; text: proc.modelData.mem.toFixed(1) }
					}
				}
			}
		}
	}

	// ---------------------------------------------------------------- right
	Column {
		id: rightCol
		anchors.right: parent.right
		anchors.rightMargin: root.pad
		y: leftCol.y
		width: 560
		spacing: root.gap

		HPanel {
			title: "NETWORK"
			note: "↓ " + HackerStats.fmtRate(HackerStats.rx) + "   ↑ " + HackerStats.fmtRate(HackerStats.tx)
			width: parent.width
			height: 32 + 12 + HackerStats.addresses.length * 18 + 10 + 130
			Column {
				anchors.fill: parent
				spacing: 10
				Column {
					width: parent.width
					spacing: 2
					Repeater {
						model: HackerStats.addresses
						delegate: Row {
							id: ifc
							required property var modelData
							HText { width: 150; text: ifc.modelData.dev }
							HText {
								width: 70
								text: ifc.modelData.state
								color: ifc.modelData.state === "UP" ? Theme.hGreen : Theme.hDim
							}
							HText { text: ifc.modelData.addr; color: Theme.hCyan }
						}
					}
				}
				// throughput over the last minute and a half
				Canvas {
					id: graph
					width: parent.width
					height: 120
					renderTarget: Canvas.Image
					property var rxs: HackerStats.rxHistory
					onRxsChanged: requestPaint()
					onPaint: {
						const ctx = getContext("2d");
						ctx.reset();
						ctx.strokeStyle = "rgba(76, 194, 255, 0.12)";
						for (let i = 1; i < 4; i++) {
							ctx.beginPath();
							ctx.moveTo(0, Math.round(height * i / 4) + 0.5);
							ctx.lineTo(width, Math.round(height * i / 4) + 0.5);
							ctx.stroke();
						}
						const rx = HackerStats.rxHistory, tx = HackerStats.txHistory, n = HackerStats.historyLength;
						const top = Math.max(65536, ...rx, ...tx) * 1.15;
						function line(data, color, fill) {
							if (data.length < 2)
								return;
							const step = width / (n - 1), x0 = width - (data.length - 1) * step;
							ctx.beginPath();
							ctx.moveTo(x0, height);
							for (let i = 0; i < data.length; i++)
								ctx.lineTo(x0 + i * step, height - data[i] / top * height);
							ctx.lineTo(width, height);
							ctx.closePath();
							ctx.fillStyle = fill;
							ctx.fill();
							ctx.beginPath();
							for (let i = 0; i < data.length; i++)
								(i ? ctx.lineTo : ctx.moveTo).call(ctx, x0 + i * step, height - data[i] / top * height);
							ctx.strokeStyle = color;
							ctx.lineWidth = 1.5;
							ctx.stroke();
						}
						line(rx, "#4cc2ff", "rgba(76, 194, 255, 0.12)");
						line(tx, "#3ef0b0", "rgba(62, 240, 176, 0.10)");
					}
					HText {
						anchors.right: parent.right
						y: 2
						text: "▬ rx   "
						color: Theme.hCyan
						font.pixelSize: 10
						HText {
							anchors.left: parent.right
							text: "▬ tx"
							color: Theme.hGreen
							font.pixelSize: 10
						}
					}
				}
			}
		}

		HPanel {
			title: "CONNECTIONS"
			note: HackerStats.connectionCount + " established"
			width: parent.width
			height: Math.max(120, root.height - rightCol.y - y - root.pad)
			Column {
				anchors.fill: parent
				spacing: 3
				Row {
					HText { width: 60; text: "PROTO"; color: Theme.hDim; font.pixelSize: 11 }
					HText { width: 230; text: "LOCAL"; color: Theme.hDim; font.pixelSize: 11 }
					HText { width: 230; text: "PEER"; color: Theme.hDim; font.pixelSize: 11 }
				}
				Repeater {
					model: HackerStats.connections
					delegate: Row {
						id: conn
						required property var modelData
						required property int index
						visible: (conn.index + 2) * 18 < parent.height
						HText { width: 60; text: conn.modelData.proto; color: Theme.hDim }
						HText { width: 230; text: conn.modelData.local }
						HText { width: 230; text: conn.modelData.peer; color: Theme.hCyan }
					}
				}
			}
		}
	}
}
