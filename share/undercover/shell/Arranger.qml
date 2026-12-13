pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Windows on Windows float: they overlap, each with its own size and place.
// Tiled windows are made floating and spread over the screen the way a person
// would leave them, never on a fixed grid. Windows that are already floating
// (dialogs, picture-in-picture, the user's own float rules) are left alone.
// The addresses go to $UNDERCOVER_FLOATED, so `undercover off` can tile them again.
Singleton {
	id: root

	readonly property bool enabled: (Quickshell.env("UNDERCOVER_FLOAT") || "1") === "1"
	readonly property string stateFile: Quickshell.env("UNDERCOVER_FLOATED") || ""

	property bool initial: true
	property var pending: ({}) // addresses of windows opened since the last pass
	property bool again: false

	function start() {
		if (root.enabled)
			startDelay.start();
	}

	// Deterministic 0..1 noise from a window address: varied, but stable.
	function noise(text, salt) {
		let h = (2166136261 ^ Math.imul(salt + 1, 0x9e3779b1)) >>> 0;
		for (let i = 0; i < text.length; i++) {
			h ^= text.charCodeAt(i);
			h = Math.imul(h, 16777619) >>> 0;
		}
		h ^= h >>> 15;
		h = Math.imul(h, 0x2c1b3c6d) >>> 0;
		h ^= h >>> 12;
		return (h >>> 0) / 4294967296;
	}

	function clamp(v, lo, hi) {
		return Math.max(lo, Math.min(hi, v));
	}

	// Where a window goes: index i of n windows on one workspace.
	function place(addr, i, n, area, fresh) {
		const r = k => root.noise(addr, k);
		let w, h, fx, fy;
		if (n === 1) {
			w = area.w * (0.56 + 0.2 * r(1));
			h = area.h * (0.6 + 0.22 * r(2));
			fx = fresh ? 0.15 + 0.7 * r(3) : 0.3 + 0.4 * r(3);
			fy = fresh ? 0.1 + 0.6 * r(4) : 0.15 + 0.5 * r(4);
		} else {
			w = area.w * (0.42 + 0.22 * r(1));
			h = area.h * (0.5 + 0.26 * r(2));
			// left to right in the old order, staggered up and down, jittered
			fx = root.clamp(i / (n - 1) * 0.78 + 0.22 * r(3), 0, 1);
			fy = root.clamp((i % 2 ? 0.5 : 0.04) + 0.42 * r(4), 0, 1);
		}
		w = Math.round(root.clamp(w, 360, area.w - 16));
		h = Math.round(root.clamp(h, 260, area.h - 16));
		return {
			x: Math.round(area.x + (area.w - w) * fx),
			y: Math.round(area.y + (area.h - h) * fy),
			w: w,
			h: h
		};
	}

	function commands(addr, p) {
		const win = `window = "address:${addr}"`;
		if (Hyprland.usingLua)
			return [`hl.dsp.window.float({ action = "enable", ${win} })`, `hl.dsp.window.resize({ x = ${p.w}, y = ${p.h}, ${win} })`, `hl.dsp.window.move({ x = ${p.x}, y = ${p.y}, ${win} })`];
		return [`setfloating address:${addr}`, `resizewindowpixel exact ${p.w} ${p.h},address:${addr}`, `movewindowpixel exact ${p.x} ${p.y},address:${addr}`];
	}

	// Only ordinary workspaces: special ones (scratchpads, minimized windows)
	// have no id in newer Hyprland, only a name and type "special".
	function normalWorkspace(ws) {
		if (!ws || ws.type === "special" || String(ws.name || "").startsWith("special"))
			return false;
		return typeof ws.id !== "number" || ws.id > 0;
	}

	function arrange(text) {
		const parts = text.split("\n\x1e\n");
		let clients, monitors;
		try {
			clients = JSON.parse(parts[0]);
			monitors = JSON.parse(parts[1]);
		} catch (e) {
			return;
		}
		const fresh = !root.initial;
		const groups = {};
		for (const c of clients) {
			if (c.floating || c.fullscreen || !c.mapped || c.hidden || !root.normalWorkspace(c.workspace))
				continue;
			if (fresh && !root.pending[c.address])
				continue;
			(groups[c.workspace.name] = groups[c.workspace.name] || []).push(c);
		}
		root.pending = {};
		root.initial = false;

		const out = [];
		for (const id in groups) {
			// keep the spatial order the tiles had
			const list = groups[id].sort((a, b) => (a.at[0] - b.at[0]) || (a.at[1] - b.at[1]));
			for (let i = 0; i < list.length; i++) {
				const c = list[i];
				const m = monitors.find(m => m.id === c.monitor) || monitors[0];
				if (!m)
					continue;
				const s = m.scale || 1;
				const rs = m.reserved || [0, 0, 0, 0];
				const area = {
					x: m.x + rs[0],
					y: m.y + rs[1],
					w: m.width / s - rs[0] - rs[2],
					h: m.height / s - rs[1] - rs[3]
				};
				const p = root.place(c.address, fresh ? 0 : i, fresh ? 1 : list.length, area, fresh);
				out.push("@" + c.address);
				for (const cmd of root.commands(c.address, p))
					out.push(cmd);
			}
		}
		if (!out.length)
			return;
		// one process, in order: float, then size, then place
		Quickshell.execDetached(["sh", "-c", 'f=$1; shift; for c in "$@"; do case $c in @*) [ -n "$f" ] && printf "%s\\n" "${c#@}" >>"$f" ;; *) hyprctl dispatch "$c" >/dev/null ;; esac; done', "sh", root.stateFile].concat(out));
	}

	function refresh() {
		if (query.running)
			root.again = true;
		else
			query.running = true;
	}

	Timer {
		id: startDelay
		interval: 700 // let the taskbar reserve its space first
		onTriggered: root.refresh()
	}

	Timer {
		id: openDelay
		interval: 180 // the window has to be mapped and tiled first
		onTriggered: root.refresh()
	}

	Process {
		id: query
		command: ["sh", "-c", "hyprctl -j clients; printf '\\n\\036\\n'; hyprctl -j monitors"]
		stdout: StdioCollector {
			onStreamFinished: root.arrange(this.text)
		}
		onExited: {
			if (root.again) {
				root.again = false;
				query.running = true;
			}
		}
	}

	Connections {
		target: Hyprland
		enabled: root.enabled
		function onRawEvent(event) {
			if (event.name !== "openwindow")
				return;
			const addr = "0x" + event.data.split(",")[0];
			const p = Object.assign({}, root.pending);
			p[addr] = true;
			root.pending = p;
			openDelay.restart();
		}
	}
}
