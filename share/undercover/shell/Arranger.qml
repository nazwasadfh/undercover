pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Windows has one desktop, and its windows float.
//
// One desktop: every window comes to the workspace that was open when
// undercover started ("home"). Windows from other workspaces are gathered
// there, new windows sent elsewhere by rules are brought there, a taskbar
// click brings the window instead of switching workspaces, and anything that
// switches to another workspace (an app asking for focus, a key bind) has its
// windows pulled home. Where each window came from goes to $UNDERCOVER_GATHERED,
// so `undercover off` can send it back. Special workspaces (scratchpads) are
// left alone: their windows stay there, also new ones sent there by rules, and
// a taskbar click on one shows its scratchpad.
//
// Floating: tiled windows are made floating and spread over the screen the way
// a person would leave them, never on a fixed grid. Windows that already float
// (dialogs, picture-in-picture, the user's own float rules) are left alone.
// Their addresses go to $UNDERCOVER_FLOATED, so `undercover off` can tile them.
Singleton {
	id: root

	readonly property bool floatEnabled: (Quickshell.env("UNDERCOVER_FLOAT") || "1") === "1"
	readonly property bool oneDesktop: (Quickshell.env("UNDERCOVER_ONE_DESKTOP") || "1") === "1"
	readonly property string floatedFile: Quickshell.env("UNDERCOVER_FLOATED") || ""
	readonly property string gatheredFile: Quickshell.env("UNDERCOVER_GATHERED") || ""
	readonly property string minimizedWorkspace: "special:uc_min"
	// a Mac opens a new window about the middle of the screen
	readonly property bool centred: Quickshell.env("UNDERCOVER_PROFILE") === "macos"

	property bool initial: true
	property var homes: ({}) // monitor name -> home workspace name
	property var pending: ({}) // windows opened since the last pass
	property var pulls: ({}) // windows to bring here and focus (taskbar clicks)
	property bool checkWorkspace: false
	property bool again: false

	function start() {
		if (root.floatEnabled || root.oneDesktop)
			startDelay.start();
	}

	// Taskbar, Task View, jump list: bring a window here and focus it.
	// Returns false when the one-desktop mode is off (the caller activates it).
	function bringHere(address) {
		if (!root.oneDesktop || !address)
			return false;
		const p = Object.assign({}, root.pulls);
		p[address] = true;
		root.pulls = p;
		root.refresh();
		return true;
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
			if (root.centred) {
				fx = 0.42 + 0.16 * r(3);
				fy = 0.3 + 0.2 * r(4);
			} else {
				fx = fresh ? 0.15 + 0.7 * r(3) : 0.3 + 0.4 * r(3);
				fy = fresh ? 0.1 + 0.6 * r(4) : 0.15 + 0.5 * r(4);
			}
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

	// A workspace selector from its name: 3, special:term, or name:web for a
	// named one (a bare word would not be found)
	function wsSelector(name) {
		name = String(name);
		return /^-?[0-9]+$/.test(name) || name.startsWith("special:") || name.startsWith("name:") ? name : `name:${name}`;
	}

	function wsArg(name) {
		const sel = root.wsSelector(name);
		return /^-?[0-9]+$/.test(sel) ? sel : JSON.stringify(sel);
	}

	function moveSilent(addr, ws) {
		return Hyprland.usingLua ? `hl.dsp.window.move({ workspace = ${root.wsArg(ws)}, follow = false, window = "address:${addr}" })` : `movetoworkspacesilent ${root.wsSelector(ws)},address:${addr}`;
	}

	function focusWorkspace(ws) {
		return Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${root.wsArg(ws)} })` : `workspace ${root.wsSelector(ws)}`;
	}

	// Show or hide a special workspace (a scratchpad), by its full name.
	function toggleSpecial(name) {
		const short = String(name).replace(/^special:/, "");
		return Hyprland.usingLua ? `hl.dsp.workspace.toggle_special(${JSON.stringify(short)})` : `togglespecialworkspace ${short}`;
	}

	// The workspace in front on the focused monitor, never a special one: the
	// home workspace with one desktop, else the ordinary one under any open
	// scratchpad.
	function currentWorkspace() {
		const m = Hyprland.focusedMonitor;
		if (root.oneDesktop && m && root.homes[m.name])
			return root.homes[m.name];
		const ws = m?.activeWorkspace;
		if (ws && root.normalWorkspace({ name: ws.name, id: ws.id }))
			return ws.name;
		return m?.lastIpcObject?.activeWorkspace?.name || "1";
	}

	// Run dispatchers one after the other (each waits for the one before).
	function dispatchAll(cmds) {
		if (cmds.length)
			Quickshell.execDetached(["sh", "-c", 'for c; do hyprctl dispatch "$c" >/dev/null; done', "sh"].concat(cmds));
	}

	function focusWindow(addr) {
		return Hyprland.usingLua ? `hl.dsp.focus({ window = "address:${addr}" })` : `focuswindow address:${addr}`;
	}

	function raiseActive() {
		return Hyprland.usingLua ? "hl.dsp.window.bring_to_top()" : "bringactivetotop";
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
		if (!monitors.length)
			return;

		if (root.initial) {
			const h = {};
			for (const m of monitors)
				h[m.name] = m.activeWorkspace.name;
			root.homes = h;
		}
		const focused = monitors.find(m => m.focused) || monitors[0];
		const home = root.homes[focused.name] || focused.activeWorkspace.name;
		const visible = {};
		for (const m of monitors) {
			visible[m.activeWorkspace.name] = true;
			if (m.specialWorkspace && m.specialWorkspace.name)
				visible[m.specialWorkspace.name] = true;
		}

		const out = [];
		const pending = root.pending;
		const pulls = root.pulls;
		const initial = root.initial;
		const checkWs = root.checkWorkspace;
		root.pending = {};
		root.pulls = {};
		root.initial = false;
		root.checkWorkspace = false;

		const bring = c => {
			out.push(`@@${c.address} ${c.workspace.name}`);
			out.push(root.moveSilent(c.address, home));
			c.workspace = { name: home, type: "normal" };
			pending[c.address] = true;
		};

		let focusLast = "";
		if (root.oneDesktop) {
			// switched to another workspace: take its windows home, go back
			const cur = focused.activeWorkspace.name;
			if (checkWs && cur !== home && root.normalWorkspace(focused.activeWorkspace)) {
				const active = clients.find(c => c.focusHistoryID === 0);
				for (const c of clients)
					if (c.workspace && c.workspace.name === cur)
						bring(c);
				out.push(root.focusWorkspace(home));
				if (active && active.workspace.name === home)
					focusLast = active.address;
			}
			for (const c of clients) {
				// special workspaces (scratchpads, minimized windows) keep their
				// windows: a click shows the scratchpad (focusing the window does)
				if (!c.workspace || visible[c.workspace.name] || !root.normalWorkspace(c.workspace))
					continue;
				// at the start: every ordinary workspace; later: new windows
				// sent away by rules, and windows clicked on the taskbar
				if (initial || pending[c.address] || pulls[c.address])
					bring(c);
			}
		}
		for (const a in pulls)
			focusLast = a;

		if (root.floatEnabled) {
			const groups = {};
			for (const c of clients) {
				if (c.floating || c.fullscreen || !c.mapped || c.hidden || !root.normalWorkspace(c.workspace))
					continue;
				if (!initial && !pending[c.address])
					continue;
				(groups[c.workspace.name] = groups[c.workspace.name] || []).push(c);
			}
			for (const name in groups) {
				// keep the spatial order the tiles had
				const list = groups[name].sort((a, b) => (a.at[0] - b.at[0]) || (a.at[1] - b.at[1]));
				for (let i = 0; i < list.length; i++) {
					const c = list[i];
					const m = monitors.find(m => m.id === c.monitor) || focused;
					const s = m.scale || 1;
					const rs = m.reserved || [0, 0, 0, 0];
					const area = {
						x: m.x + rs[0],
						y: m.y + rs[1],
						w: m.width / s - rs[0] - rs[2],
						h: m.height / s - rs[1] - rs[3]
					};
					const p = root.place(c.address, initial ? i : 0, initial ? list.length : 1, area, !initial);
					out.push("@" + c.address);
					for (const cmd of root.commands(c.address, p))
						out.push(cmd);
				}
			}
		}
		if (focusLast) {
			out.push(root.focusWindow(focusLast));
			out.push(root.raiseActive());
		}
		if (!out.length)
			return;
		// one process, in order. "@@addr ws": where a window came from,
		// "@addr": a window made floating, anything else: a dispatcher
		Quickshell.execDetached(["sh", "-c", 'g=$1 f=$2; shift 2; for c in "$@"; do case $c in @@*) [ -n "$g" ] && printf "%s\\n" "${c#@@}" >>"$g" ;; @*) [ -n "$f" ] && printf "%s\\n" "${c#@}" >>"$f" ;; *) hyprctl dispatch "$c" >/dev/null ;; esac; done', "sh", root.gatheredFile, root.floatedFile].concat(out));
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
		interval: 180 // the window has to be mapped and placed by Hyprland first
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
		function onRawEvent(event) {
			if (root.initial)
				return;
			if (event.name === "openwindow") {
				const p = Object.assign({}, root.pending);
				p["0x" + event.data.split(",")[0]] = true;
				root.pending = p;
				openDelay.restart();
			} else if (event.name === "workspacev2" && root.oneDesktop) {
				root.checkWorkspace = true;
				root.refresh();
			}
		}
	}
}
