pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray

// hackermode's top bar, a HUD: the prompt (opens the terminal launcher) and
// the workspaces on the left, an "operation" that is always almost done in
// the middle, real CPU / memory / network / battery and the clock on the right.
PanelWindow {
	id: bar
	required property var modelData
	readonly property string screenName: modelData.name

	screen: modelData
	WlrLayershell.namespace: "undercover-hackbar"
	WlrLayershell.layer: WlrLayer.Top
	anchors {
		top: true
		left: true
		right: true
	}
	implicitHeight: Theme.hBarHeight
	exclusiveZone: Theme.hBarHeight
	color: Theme.hPanel

	// the green line under the bar
	Rectangle {
		anchors.bottom: parent.bottom
		width: parent.width
		height: 1
		gradient: Gradient {
			orientation: Gradient.Horizontal
			GradientStop { position: 0.0; color: Theme.hGreen }
			GradientStop { position: 0.5; color: Theme.hCyan }
			GradientStop { position: 1.0; color: Theme.hGreen }
		}
		opacity: 0.8
	}

	// ---------------------------------------------------------------- numbers
	property real cpu: 0
	property real mem: 0
	property real rx: 0 // bytes per second
	property real tx: 0
	property var lastCpu: null
	property var lastNet: null
	property real lastTime: 0

	FileView { id: statFile; path: "/proc/stat"; printErrors: false }
	FileView { id: memFile; path: "/proc/meminfo"; printErrors: false }
	FileView { id: netFile; path: "/proc/net/dev"; printErrors: false }
	Timer {
		interval: 1500
		repeat: true
		running: true
		triggeredOnStart: true
		onTriggered: {
			statFile.reload();
			memFile.reload();
			netFile.reload();
			const now = Date.now();
			// cpu: busy share since the last look
			const f = (statFile.text().split("\n")[0] || "").trim().split(/\s+/).slice(1).map(Number);
			if (f.length > 4) {
				const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
				if (bar.lastCpu)
					bar.cpu = Math.max(0, Math.min(1, 1 - (idle - bar.lastCpu[0]) / Math.max(1, total - bar.lastCpu[1])));
				bar.lastCpu = [idle, total];
			}
			const m = memFile.text();
			const tot = parseInt((m.match(/MemTotal:\s+(\d+)/) || [0, 0])[1]), av = parseInt((m.match(/MemAvailable:\s+(\d+)/) || [0, 0])[1]);
			if (tot)
				bar.mem = 1 - av / tot;
			let r = 0, t = 0;
			for (const line of netFile.text().split("\n").slice(2)) {
				const p = line.trim().split(/[:\s]+/);
				if (p.length > 9 && p[0] !== "lo") {
					r += Number(p[1]);
					t += Number(p[9]);
				}
			}
			if (bar.lastNet && now > bar.lastTime) {
				const dt = (now - bar.lastTime) / 1000;
				bar.rx = Math.max(0, (r - bar.lastNet[0]) / dt);
				bar.tx = Math.max(0, (t - bar.lastNet[1]) / dt);
			}
			bar.lastNet = [r, t];
			bar.lastTime = now;
		}
	}
	function meter(v) {
		const n = Math.round(Math.max(0, Math.min(1, v)) * 8);
		return "▮".repeat(n) + "▯".repeat(8 - n);
	}
	function rate(b) {
		if (b > 1048576)
			return (b / 1048576).toFixed(1) + "M";
		if (b > 1024)
			return Math.round(b / 1024) + "K";
		return Math.round(b) + "B";
	}

	// ---------------------------------------------------------------- left
	Row {
		id: left
		x: 8
		height: parent.height - 1
		spacing: 10

		Rectangle {
			id: prompt
			anchors.verticalCenter: parent.verticalCenter
			width: promptText.implicitWidth + 16
			height: 20
			color: promptArea.containsMouse || Desk.isOpen("terminal", bar.screenName) ? Theme.hGreen : "transparent"
			border.width: 1
			border.color: Theme.hGreen
			HText {
				id: promptText
				anchors.centerIn: parent
				property bool blink: true
				text: "⌬ " + Desk.userName.toUpperCase() + "@" + Desk.hostName.toUpperCase() + (promptText.blink ? " █" : "  ")
				font.bold: true
				color: promptArea.containsMouse || Desk.isOpen("terminal", bar.screenName) ? "#000000" : Theme.hGreen
				Timer {
					interval: 530
					repeat: true
					running: true
					onTriggered: promptText.blink = !promptText.blink
				}
			}
			MouseArea {
				id: promptArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: Desk.toggle("terminal", bar.screenName)
			}
		}

		// the workspaces: [01] [02] ...
		Row {
			anchors.verticalCenter: parent.verticalCenter
			spacing: 4
			Repeater {
				model: Hyprland.workspaces.values.filter(w => w.id > 0).sort((a, b) => a.id - b.id)
				delegate: Rectangle {
					id: ws
					required property var modelData
					readonly property bool active: Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace && Hyprland.focusedMonitor.activeWorkspace.id === ws.modelData.id
					width: 30
					height: 18
					color: ws.active ? Theme.hCyan : (wsArea.containsMouse ? "#2600d9ff" : "transparent")
					border.width: 1
					border.color: ws.active ? Theme.hCyan : Theme.hFaint
					HText {
						anchors.centerIn: parent
						text: String(ws.modelData.id).padStart(2, "0")
						color: ws.active ? "#000000" : Theme.hCyan
						font.bold: ws.active
						font.pixelSize: 11
					}
					MouseArea {
						id: wsArea
						anchors.fill: parent
						hoverEnabled: true
						onClicked: Desk.dispatch(`hl.dsp.focus({ workspace = ${ws.modelData.id} })`, `workspace ${ws.modelData.id}`)
					}
				}
			}
		}

		// the window in front, as a "process"
		HText {
			anchors.verticalCenter: parent.verticalCenter
			width: Math.max(0, Math.min(360, center.x - x - 30))
			readonly property var t: Desk.activeToplevel
			text: t && t.activated ? "PID 0x" + (Qt.md5(t.appId || "x").slice(0, 4)).toUpperCase() + " :: " + (t.title || t.appId) : ""
			color: Theme.hDim
		}
	}

	// ---------------------------------------------------------------- centre
	// an "operation" in progress: it fills up, says DONE, and the next begins
	Item {
		id: center
		anchors.centerIn: parent
		width: 470
		height: parent.height
		readonly property var ops: [
			"BYPASSING MAINFRAME FIREWALL", "DOWNLOADING MORE RAM", "DECRYPTING ROT13 (TWICE)", "REVERSING THE POLARITY",
			"HACKING THE GIBSON", "ENHANCING... ENHANCING...", "REROUTING THROUGH THE TOASTER", "COMPILING THE MATRIX",
			"BRUTE-FORCING THE COFFEE MACHINE", "UPLOADING VIRUS TO MOTHERSHIP", "TRIANGULATING THE CLOUD", "DEFRAGMENTING THE INTERNET",
			"CALIBRATING THE FLUX CAPACITOR", "CONVINCING THE AI WE ARE HUMAN", "OVERCLOCKING THE MOUSE", "SOLVING CAPTCHA BY FORCE"
		]
		property int op: Math.floor(Math.random() * 16)
		property real pct: 0
		Timer {
			interval: 120
			repeat: true
			running: true
			onTriggered: {
				if (center.pct >= 1.25) {
					center.pct = 0;
					center.op = (center.op + 1 + Math.floor(Math.random() * 3)) % center.ops.length;
				} else {
					// fast, then stuck at 99% for a while, as tradition demands
					center.pct += center.pct < 0.9 ? Math.random() * 0.05 : (center.pct < 0.99 ? 0.004 : 0.02);
				}
			}
		}
		Row {
			anchors.centerIn: parent
			spacing: 10
			HText {
				anchors.verticalCenter: parent.verticalCenter
				width: 270
				horizontalAlignment: Text.AlignRight
				text: center.pct >= 1 ? "✔ " + center.ops[center.op] : "► " + center.ops[center.op]
				color: center.pct >= 1 ? Theme.hGreen : Theme.hCyan
				font.bold: true
			}
			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: 120
				height: 10
				color: "transparent"
				border.width: 1
				border.color: Theme.hDim
				Rectangle {
					x: 2
					y: 2
					height: parent.height - 4
					width: (parent.width - 4) * Math.min(1, center.pct)
					color: center.pct >= 1 ? Theme.hGreen : Theme.hCyan
				}
			}
			HText {
				anchors.verticalCenter: parent.verticalCenter
				width: 44
				text: center.pct >= 1 ? "DONE" : Math.min(99, Math.floor(center.pct * 100)) + "%"
				color: center.pct >= 1 ? Theme.hGreen : Theme.hCyan
			}
		}
	}

	// ---------------------------------------------------------------- right
	Row {
		anchors.right: parent.right
		anchors.rightMargin: 10
		height: parent.height - 1
		spacing: 16

		Repeater {
			model: SystemTray.items.values
			delegate: Image {
				id: extra
				required property var modelData
				anchors.verticalCenter: parent.verticalCenter
				width: 15
				height: 15
				sourceSize.width: 30
				sourceSize.height: 30
				source: extra.modelData.icon
				opacity: 0.8
				MouseArea {
					anchors.fill: parent
					acceptedButtons: Qt.LeftButton | Qt.RightButton
					onClicked: m => {
						if (m.button === Qt.RightButton || extra.modelData.onlyMenu) {
							const p = extra.mapToItem(bar.contentItem, 0, extra.height);
							extra.modelData.display(bar, p.x, p.y);
						} else {
							extra.modelData.activate();
						}
					}
				}
			}
		}
		HText {
			anchors.verticalCenter: parent.verticalCenter
			text: "CPU " + bar.meter(bar.cpu) + " " + String(Math.round(bar.cpu * 100)).padStart(2, "0") + "%"
			color: bar.cpu > 0.85 ? Theme.hRed : Theme.hGreen
		}
		HText {
			anchors.verticalCenter: parent.verticalCenter
			text: "MEM " + bar.meter(bar.mem) + " " + String(Math.round(bar.mem * 100)).padStart(2, "0") + "%"
			color: bar.mem > 0.85 ? Theme.hRed : Theme.hGreen
		}
		HText {
			anchors.verticalCenter: parent.verticalCenter
			text: "NET ↓" + bar.rate(bar.rx).padStart(5, " ") + " ↑" + bar.rate(bar.tx).padStart(5, " ")
			color: Theme.hCyan
		}
		HText {
			readonly property var battery: UPower.displayDevice
			readonly property bool present: !!battery && battery.isLaptopBattery && battery.isPresent
			readonly property real pct: battery ? (battery.percentage > 1 ? battery.percentage / 100 : battery.percentage) : 0
			visible: present
			anchors.verticalCenter: parent.verticalCenter
			text: "PWR " + Math.round(pct * 100) + "%" + (battery && battery.state === UPowerDeviceState.Charging ? "+" : "")
			color: pct < 0.15 ? Theme.hRed : Theme.hAmber
		}
		HText {
			anchors.verticalCenter: parent.verticalCenter
			text: Qt.formatDateTime(Desk.clock.date, "HH:mm:ss")
			font.bold: true
			font.pixelSize: 13
			color: Theme.hGreen
		}
	}
}
