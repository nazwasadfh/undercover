pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// The live numbers hackermode shows: CPU (all and per core), memory, swap,
// network throughput with a short history, load, uptime, the addresses, the
// busiest processes and the open connections. Read from /proc, `ip`, `ps`
// and `ss` while the profile is on; nothing is sent anywhere.
Singleton {
	id: root
	readonly property bool on: Theme.hacker

	property real cpu: 0
	property var cores: []
	property real mem: 0
	property real memUsedGiB: 0
	property real memTotalGiB: 0
	property real swap: 0
	property real rx: 0 // bytes per second
	property real tx: 0
	property var rxHistory: []
	property var txHistory: []
	readonly property int historyLength: 90
	property string load: ""
	property real uptime: 0 // seconds
	property string kernel: ""
	property string cpuModel: ""
	property var addresses: [] // { dev, state, addr }
	property var processes: [] // { pid, name, cpu, mem }
	property var connections: [] // { proto, local, peer }
	property int connectionCount: 0

	property var lastCpu: []
	property var lastNet: null
	property real lastTime: 0

	FileView { id: statFile; path: "/proc/stat"; printErrors: false }
	FileView { id: memFile; path: "/proc/meminfo"; printErrors: false }
	FileView { id: netFile; path: "/proc/net/dev"; printErrors: false }
	FileView { id: loadFile; path: "/proc/loadavg"; printErrors: false }
	FileView { id: upFile; path: "/proc/uptime"; printErrors: false }
	FileView {
		path: "/proc/sys/kernel/osrelease"
		printErrors: false
		onLoaded: root.kernel = this.text().trim()
	}
	FileView {
		path: "/proc/cpuinfo"
		printErrors: false
		onLoaded: root.cpuModel = ((this.text().match(/model name\s*:\s*(.*)/) || [0, ""])[1]).replace(/\(R\)|\(TM\)|CPU|Processor/g, "").replace(/\s+@.*$/, "").replace(/\s+/g, " ").trim()
	}

	function fmtRate(b) {
		if (b >= 1048576)
			return (b / 1048576).toFixed(1) + " MB/s";
		if (b >= 1024)
			return (b / 1024).toFixed(0) + " KB/s";
		return Math.round(b) + " B/s";
	}
	function fmtUptime(s) {
		const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
		return (d ? d + "d " : "") + String(h).padStart(2, "0") + "h " + String(m).padStart(2, "0") + "m";
	}

	Timer {
		interval: 1000
		repeat: true
		running: root.on
		triggeredOnStart: true
		onTriggered: {
			statFile.reload();
			memFile.reload();
			netFile.reload();
			loadFile.reload();
			upFile.reload();
			const now = Date.now();

			// cpu lines: "cpu" (all), then "cpu0", "cpu1", ...
			const rows = statFile.text().split("\n").filter(l => /^cpu\d*\s/.test(l));
			const last = root.lastCpu, next = [], use = [];
			for (let i = 0; i < rows.length; i++) {
				const f = rows[i].trim().split(/\s+/).slice(1).map(Number);
				const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
				next.push([idle, total]);
				use.push(last[i] ? Math.max(0, Math.min(1, 1 - (idle - last[i][0]) / Math.max(1, total - last[i][1]))) : 0);
			}
			root.lastCpu = next;
			if (use.length) {
				root.cpu = use[0];
				root.cores = use.slice(1);
			}

			const m = memFile.text();
			const kb = k => parseInt((m.match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1]);
			const tot = kb("MemTotal"), av = kb("MemAvailable"), st = kb("SwapTotal"), sf = kb("SwapFree");
			if (tot) {
				root.mem = 1 - av / tot;
				root.memUsedGiB = (tot - av) / 1048576;
				root.memTotalGiB = tot / 1048576;
			}
			root.swap = st ? 1 - sf / st : 0;

			let r = 0, t = 0;
			for (const line of netFile.text().split("\n").slice(2)) {
				const p = line.trim().split(/[:\s]+/);
				if (p.length > 9 && p[0] !== "lo") {
					r += Number(p[1]);
					t += Number(p[9]);
				}
			}
			if (root.lastNet && now > root.lastTime) {
				const dt = (now - root.lastTime) / 1000;
				root.rx = Math.max(0, (r - root.lastNet[0]) / dt);
				root.tx = Math.max(0, (t - root.lastNet[1]) / dt);
				root.rxHistory = root.rxHistory.concat([root.rx]).slice(-root.historyLength);
				root.txHistory = root.txHistory.concat([root.tx]).slice(-root.historyLength);
			}
			root.lastNet = [r, t];
			root.lastTime = now;

			root.load = loadFile.text().split(" ").slice(0, 3).join("  ");
			root.uptime = parseFloat(upFile.text()) || 0;
		}
	}

	// the slower lists
	Timer {
		interval: 3000
		repeat: true
		running: root.on
		triggeredOnStart: true
		onTriggered: {
			procs.running = true;
			conns.running = true;
			addrs.running = true;
		}
	}
	Process {
		id: procs
		command: ["ps", "-eo", "pid=,comm=,pcpu=,pmem=", "--sort=-pcpu"]
		stdout: StdioCollector {
			onStreamFinished: root.processes = this.text.trim().split("\n").slice(0, 10).map(l => {
				const p = l.trim().split(/\s+/);
				return { pid: p[0], name: p[1], cpu: parseFloat(p[2]) || 0, mem: parseFloat(p[3]) || 0 };
			})
		}
	}
	Process {
		id: conns
		command: ["ss", "-tunH", "state", "established"]
		stdout: StdioCollector {
			onStreamFinished: {
				const all = this.text.trim().split("\n").filter(l => l.trim() !== "").map(l => {
					const p = l.trim().split(/\s+/);
					// netid recv-q send-q local peer
					return { proto: p[0].toUpperCase(), local: (p[3] || "").replace(/%[^:]*/, ""), peer: p[4] || "" };
				});
				root.connectionCount = all.length;
				root.connections = all.slice(0, 12);
			}
		}
	}
	Process {
		id: addrs
		command: ["ip", "-brief", "-4", "addr"]
		stdout: StdioCollector {
			onStreamFinished: root.addresses = this.text.trim().split("\n").filter(l => l.trim() !== "" && !l.startsWith("lo ")).map(l => {
				const p = l.trim().split(/\s+/);
				return { dev: p[0], state: p[1], addr: p[2] || "-" };
			})
		}
	}
}
