pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// hackermode's desktop: the digital rain, scan lines, a radar that traces
// the "target" and a system log that never stops scrolling. All of it is
// theatre; nothing here touches the network.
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
	color: "#000000"

	// the user's own picture, if any, far in the back
	Image {
		anchors.fill: parent
		visible: Theme.wallpaper !== ""
		source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
		fillMode: Image.PreserveAspectCrop
		asynchronous: true
		opacity: 0.22
		sourceSize.width: root.width
		sourceSize.height: root.height
	}

	MouseArea {
		anchors.fill: parent
		onClicked: Desk.closeAll()
	}

	// ---------------------------------------------------------------- the rain
	Canvas {
		id: rain
		anchors.fill: parent
		opacity: 0.55
		renderTarget: Canvas.Image
		renderStrategy: Canvas.Cooperative
		readonly property int cell: 18
		readonly property string glyphs: "ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ0123456789ABCDEF<>/\\|=+*"
		property var drops: []
		property bool first: true
		function reset() {
			const n = Math.ceil(width / cell);
			const d = [];
			for (let i = 0; i < n; i++)
				d.push(-Math.floor(Math.random() * height / cell));
			drops = d;
			first = true;
		}
		onWidthChanged: reset()
		onHeightChanged: reset()
		Timer {
			interval: 70
			repeat: true
			running: Theme.hRain || rain.first
			onTriggered: rain.requestPaint()
		}
		onPaint: {
			const ctx = getContext("2d");
			if (first) {
				ctx.fillStyle = "#000000";
				ctx.fillRect(0, 0, width, height);
				// a still rain: fill the screen with it once
				if (!Theme.hRain)
					for (let k = 0; k < 40; k++)
						step(ctx);
				first = false;
			}
			step(ctx);
		}
		function step(ctx) {
			ctx.fillStyle = "rgba(0, 0, 0, 0.09)";
			ctx.fillRect(0, 0, width, height);
			ctx.font = (cell - 4) + "px '" + Theme.hFont + "'";
			ctx.textBaseline = "top";
			const d = drops;
			for (let i = 0; i < d.length; i++) {
				const y = d[i] * cell;
				if (y >= 0) {
					const ch = glyphs.charAt(Math.floor(Math.random() * glyphs.length));
					ctx.fillStyle = Math.random() < 0.08 ? "#d8fff0" : "#00ff9c";
					ctx.fillText(ch, i * cell, y);
				}
				d[i] = y > height && Math.random() > 0.97 ? -Math.floor(Math.random() * 20) : d[i] + 1;
			}
		}
	}

	// scan lines and a dark vignette, drawn once
	Canvas {
		anchors.fill: parent
		renderTarget: Canvas.Image
		onPaint: {
			const ctx = getContext("2d");
			ctx.reset();
			ctx.fillStyle = "rgba(0, 0, 0, 0.28)";
			for (let y = 0; y < height; y += 3)
				ctx.fillRect(0, y, width, 1);
			const g = ctx.createRadialGradient(width / 2, height / 2, height * 0.3, width / 2, height / 2, height * 0.95);
			g.addColorStop(0, "rgba(0,0,0,0)");
			g.addColorStop(1, "rgba(0,0,0,0.75)");
			ctx.fillStyle = g;
			ctx.fillRect(0, 0, width, height);
		}
	}

	// ---------------------------------------------------------------- a HUD box
	component Hud: Item {
		id: hud
		property string title: ""
		default property alias content: inner.data
		Rectangle {
			anchors.fill: parent
			color: "#b3010805"
			border.width: 1
			border.color: Theme.hFaint
		}
		// the bright corners of a sci-fi frame
		Repeater {
			model: [[0, 0, 1, 1], [1, 0, -1, 1], [0, 1, 1, -1], [1, 1, -1, -1]]
			delegate: Item {
				id: corner
				required property var modelData
				x: corner.modelData[0] * (hud.width - 1)
				y: corner.modelData[1] * (hud.height - 1)
				Rectangle { x: corner.modelData[2] < 0 ? -13 : 0; width: 14; height: 2; color: Theme.hGreen }
				Rectangle { y: corner.modelData[3] < 0 ? -13 : 0; width: 2; height: 14; color: Theme.hGreen; x: corner.modelData[2] < 0 ? -1 : 0 }
			}
		}
		Rectangle {
			x: 12
			y: -8
			width: label.implicitWidth + 12
			height: 16
			color: "#000000"
			HText {
				id: label
				anchors.centerIn: parent
				text: hud.title
				font.pixelSize: 11
				font.bold: true
				color: Theme.hCyan
			}
		}
		Item {
			id: inner
			anchors.fill: parent
			anchors.margins: 14
		}
	}

	// ---------------------------------------------------------------- radar
	Hud {
		id: radarBox
		title: "GLOBAL TRACE"
		anchors.right: parent.right
		anchors.bottom: parent.bottom
		anchors.margins: 28
		width: 300
		height: 340

		Item {
			id: radar
			width: 240
			height: 240
			anchors.horizontalCenter: parent.horizontalCenter
			y: 6
			Repeater {
				model: 4
				delegate: Rectangle {
					required property int index
					anchors.centerIn: parent
					width: radar.width * (index + 1) / 4
					height: width
					radius: width / 2
					color: "transparent"
					border.width: 1
					border.color: Theme.hFaint
				}
			}
			Rectangle { anchors.centerIn: parent; width: parent.width; height: 1; color: Theme.hFaint }
			Rectangle { anchors.centerIn: parent; width: 1; height: parent.height; color: Theme.hFaint }
			// the sweep
			Shape {
				id: sweep
				anchors.fill: parent
				preferredRendererType: Shape.CurveRenderer
				ShapePath {
					strokeWidth: 0
					strokeColor: "transparent"
					fillGradient: ConicalGradient {
						centerX: 120
						centerY: 120
						angle: 0
						GradientStop { position: 0.0; color: "#9900ff9c" }
						GradientStop { position: 0.18; color: "#0000ff9c" }
						GradientStop { position: 1.0; color: "#0000ff9c" }
					}
					startX: 120
					startY: 120
					PathAngleArc { centerX: 120; centerY: 120; radiusX: 120; radiusY: 120; startAngle: 0; sweepAngle: -70; moveToStart: false }
					PathLine { x: 120; y: 120 }
				}
				RotationAnimation on rotation {
					from: 0
					to: 360
					duration: 3200
					loops: Animation.Infinite
				}
			}
			// blips that light up and fade
			Repeater {
				model: 5
				delegate: Rectangle {
					id: blip
					required property int index
					width: 6
					height: 6
					radius: 3
					color: blip.index === 0 ? Theme.hRed : Theme.hGreen
					opacity: 0
					function move() {
						const a = Math.random() * 2 * Math.PI, r = 20 + Math.random() * 95;
						x = 120 + Math.cos(a) * r - 3;
						y = 120 + Math.sin(a) * r - 3;
					}
					SequentialAnimation on opacity {
						loops: Animation.Infinite
						PauseAnimation { duration: 400 + blip.index * 530 }
						ScriptAction { script: blip.move() }
						NumberAnimation { to: 1; duration: 80 }
						NumberAnimation { to: 0; duration: 1800 }
					}
				}
			}
		}
		Column {
			anchors.left: parent.left
			anchors.right: parent.right
			anchors.bottom: parent.bottom
			spacing: 2
			HText {
				width: parent.width
				text: "TARGET  127.0.0.1  (that's you)"
				color: Theme.hGreen
			}
			HText {
				id: traceLine
				property int pct: 0
				width: parent.width
				text: "TRACE   " + "█".repeat(Math.round(traceLine.pct / 10)) + "░".repeat(10 - Math.round(traceLine.pct / 10)) + " " + traceLine.pct + "%"
				color: traceLine.pct > 80 ? Theme.hRed : Theme.hAmber
				Timer {
					interval: 900
					repeat: true
					running: true
					// it never quite gets us
					onTriggered: traceLine.pct = traceLine.pct >= 99 ? 3 : Math.min(99, traceLine.pct + Math.floor(Math.random() * 9))
				}
			}
		}
	}

	// ---------------------------------------------------------------- the log
	Hud {
		title: "SYSTEM LOG"
		anchors.left: parent.left
		anchors.bottom: parent.bottom
		anchors.margins: 28
		width: 520
		height: 260

		ListView {
			id: log
			anchors.fill: parent
			clip: true
			interactive: false
			model: ListModel { id: lines }
			delegate: HText {
				required property string line
				required property string kind
				width: log.width
				text: line
				color: kind === "WARN" ? Theme.hAmber : (kind === "FAIL" ? Theme.hRed : (kind === "INFO" ? Theme.hCyan : Theme.hGreen))
				font.pixelSize: 11
			}
			onCountChanged: positionViewAtEnd()
		}
		Timer {
			readonly property var said: [
				["OK", "Bypassed mainframe firewall (it was set to 'password')"],
				["OK", "Downloaded 16 GB of additional RAM"],
				["INFO", "Rerouting through 7 proxies, 3 VPNs and a toaster"],
				["OK", "Decrypted 256-bit ROT13, twice for safety"],
				["WARN", "Coffee level critical: 12%"],
				["OK", "Hacked the Gibson"],
				["INFO", "Enhance... enhance... enhance..."],
				["OK", "Reversed the polarity of the neutron flow"],
				["FAIL", "Could not exit vim. Retrying"],
				["OK", "Injected SQL into the coffee machine"],
				["INFO", "Pinging localhost for moral support: 0.03 ms"],
				["OK", "Mainframe accepted all cookies"],
				["WARN", "Firewall is on fire (that is what it is for)"],
				["OK", "Compiled the Matrix with -O3"],
				["INFO", "Uploading virus to alien mothership (Mac format)"],
				["OK", "Disabled the cookie banner, permanently, everywhere"],
				["WARN", "Someone opened Task Manager. Acting natural"],
				["OK", "Two hackers, one keyboard: throughput doubled"],
				["INFO", "Installing Gentoo... estimated: 3 weeks"],
				["OK", "Recalibrated the sarcasm module"],
				["FAIL", "Hacking time failed: time is a social construct"],
				["OK", "Brute-forced the FBI van's Wi-Fi (it was 'fbivan')"],
				["INFO", "Tracing the trace that traces our trace"],
				["OK", "rm -rf / --no-preserve-root (simulated, relax)"],
			]
			property int next: 0
			interval: 1300
			repeat: true
			running: true
			triggeredOnStart: true
			onTriggered: {
				const s = said[next % said.length];
				next++;
				const hex = "0x" + Math.floor(Math.random() * 0xffffff).toString(16).padStart(6, "0").toUpperCase();
				const tag = ("[" + s[0] + "]").padEnd(7, " ");
				lines.append({ line: tag + hex + "  " + s[1], kind: s[0] });
				if (lines.count > 40)
					lines.remove(0);
			}
		}
	}

	// ---------------------------------------------------------------- the title
	Column {
		x: 34
		y: Theme.hBarHeight + 30
		spacing: 4
		HText {
			id: big
			text: "MAINFRAME // ACCESS LEVEL 9"
			font.pixelSize: 34
			font.bold: true
			color: Theme.hGreen
			opacity: 0.85
			// a glitch now and then
			SequentialAnimation on x {
				loops: Animation.Infinite
				PauseAnimation { duration: 4200 }
				NumberAnimation { to: 6; duration: 40 }
				NumberAnimation { to: -4; duration: 40 }
				NumberAnimation { to: 0; duration: 40 }
			}
		}
		HText {
			text: "operator: " + Desk.userName + "@" + Desk.hostName + "   clearance: COSMIC TOP SECRET (probably)"
			font.pixelSize: 13
			color: Theme.hDim
		}
	}
}
