pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Shared state: which flyout is open, the app list, windows, notifications.
Singleton {
	id: root

	// ------------------------------------------------------------- flyouts
	// "", "start", "search", "action", "calendar", "volume", "network",
	// "battery", "tray", "taskview", "quick" (Windows 11 Quick Settings);
	// macOS: "spotlight", "launchpad", "control", "action" (Notification
	// Center), "menu" (a menu of the menu bar, named by menuName), "dock"
	// (a Dock icon's menu)
	property string popup: ""
	property string popupScreen: ""
	property string searchText: ""
	property bool startExpanded: false
	property bool startLetters: false
	property string startMenu: "" // "", "power", "user"
	property string menuName: "" // macOS: the open menu of the menu bar
	property var dockMenuItem: null // macOS: the Dock icon whose menu is open

	function open(name, screenName) {
		root.popupScreen = screenName || root.popupScreen || (Hyprland.focusedMonitor?.name ?? "");
		if (name !== "search")
			root.searchText = "";
		root.startExpanded = false;
		root.startLetters = false;
		root.startMenu = "";
		root.popup = name;
	}
	function toggle(name, screenName) {
		if (root.popup === name)
			root.closeAll();
		else
			root.open(name, screenName);
	}
	function closeAll() {
		root.popup = "";
		root.searchText = "";
		root.startExpanded = false;
	}
	function isOpen(name, screenName) {
		return root.popup === name && root.popupScreen === screenName;
	}

	// ------------------------------------------------------------- apps
	readonly property var apps: {
		const list = DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name);
		const seen = {};
		const out = [];
		for (const e of list) {
			const key = e.name.toLowerCase();
			if (seen[key])
				continue;
			seen[key] = true;
			out.push(e);
		}
		out.sort((a, b) => a.name.localeCompare(b.name));
		return out;
	}

	function letterOf(name) {
		const c = (name || "#").charAt(0).toUpperCase();
		return /[A-ZĄĆĘŁŃÓŚŹŻ]/.test(c) ? c : (/[0-9]/.test(c) ? "#" : "&");
	}

	function hasCategory(entry, cat) {
		const c = entry.categories;
		if (!c)
			return false;
		if (typeof c === "string")
			return c.split(";").indexOf(cat) !== -1;
		return Array.from(c).indexOf(cat) !== -1;
	}

	function findEntry(id) {
		if (!id)
			return null;
		return DesktopEntries.byId(id) ?? DesktopEntries.byId(id + ".desktop") ?? DesktopEntries.heuristicLookup(id);
	}

	function firstWithCategory(cats, taken) {
		for (const cat of cats)
			for (const e of root.apps)
				if (root.hasCategory(e, cat) && taken.indexOf(e) === -1)
					return e;
		return null;
	}

	function resolveList(spec, fallbackCats) {
		const out = [];
		if (spec) {
			for (const id of spec.split(/[ ,]+/)) {
				const e = root.findEntry(id);
				if (e && out.indexOf(e) === -1)
					out.push(e);
			}
			return out;
		}
		for (const cats of fallbackCats) {
			const e = root.firstWithCategory(cats, out);
			if (e)
				out.push(e);
		}
		return out;
	}

	// Taskbar pins, like a fresh Windows 10: Explorer, Edge, Mail.
	readonly property var pinned: root.resolveList(Theme.pinned, [["FileManager"], ["WebBrowser"], ["Email"]])

	// Start menu tiles.
	readonly property var tiles: root.resolveList(Theme.tiles, [["WebBrowser"], ["FileManager"], ["Email"], ["TerminalEmulator"], ["TextEditor"], ["Calculator"], ["Music", "AudioVideo"], ["Viewer", "Graphics"], ["Office"]])

	// Windows 11 start menu: up to 18 pinned apps.
	readonly property var startPinned: root.resolveList(Theme.tiles, [["WebBrowser"], ["Email"], ["Calendar"], ["Office", "WordProcessor"], ["Spreadsheet"], ["FileManager"], ["Settings"], ["TerminalEmulator"], ["TextEditor"], ["Calculator"], ["Music", "Audio"], ["Video", "AudioVideo"], ["Viewer", "Graphics"], ["Photography"], ["InstantMessaging", "Chat"], ["Development", "IDE"], ["Game"], ["System", "Monitor"]]).slice(0, 18)

	// The macOS Dock: Finder first, then the apps a new Mac keeps there.
	readonly property var dockPinned: root.resolveList(Theme.pinned, [["FileManager"], ["WebBrowser"], ["Email"], ["InstantMessaging", "Chat"], ["Calendar"], ["Music", "Audio"], ["Viewer", "Graphics", "Photography"], ["TextEditor"], ["TerminalEmulator"], ["Settings"]])

	// Dock entries: the pinned apps, then the other running ones.
	readonly property var dockItems: {
		const tops = ToplevelManager.toplevels.values;
		const items = [];
		for (const e of root.dockPinned)
			items.push({ entry: e, appId: e.id, windows: [], pinned: true });
		for (const t of tops) {
			if (!t.appId && !t.title)
				continue;
			const e = DesktopEntries.heuristicLookup(t.appId);
			let item = items.find(i => (e && i.entry === e) || (!e && i.appId === t.appId));
			if (!item) {
				item = { entry: e, appId: t.appId, windows: [], pinned: false };
				items.push(item);
			}
			item.windows.push(t);
		}
		return items;
	}

	// The minimized windows, shown next to the Trash.
	readonly property var minimizedWindows: {
		const out = [];
		for (const h of Hyprland.toplevels.values)
			if (h.workspace?.name === root.minimizedWorkspace && h.wayland)
				out.push(h.wayland);
		return out;
	}

	// The name of the app in front, shown in bold in the menu bar.
	readonly property var activeToplevel: ToplevelManager.activeToplevel
	readonly property string activeAppName: {
		const t = root.activeToplevel;
		if (!t || !t.activated)
			return "Finder";
		const e = DesktopEntries.heuristicLookup(t.appId);
		if (e && e.name)
			return e.name;
		const id = (t.appId || t.title || "Finder").split(".").pop();
		return id.charAt(0).toUpperCase() + id.slice(1);
	}

	// A click on a Dock icon: bring the app forward (its minimized windows
	// too), or start it.
	function dockClick(item) {
		const wins = item.windows;
		if (!wins.length) {
			if (item.entry)
				item.entry.execute();
			root.closeAll();
			return false;
		}
		const shown = wins.filter(w => !root.isMinimized(w));
		if (!shown.length) {
			for (const w of wins)
				root.restore(w);
		} else {
			const front = shown.find(w => w.activated) ?? shown[shown.length - 1];
			root.focusWindow(front);
		}
		root.closeAll();
		return true;
	}

	function quitApp(item) {
		for (const w of item.windows)
			w.close();
		root.closeAll();
	}

	function closeActive() {
		root.dispatch("hl.dsp.window.close()", "killactive");
	}
	function minimizeActive() {
		if (root.activeToplevel)
			root.minimize(root.activeToplevel);
	}
	function zoomActive() {
		root.dispatch('hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })', "fullscreen 1");
	}
	// Send a key combination to the window in front (the Edit menu).
	function sendShortcut(mods, key) {
		const h = root.hyprOf(root.activeToplevel);
		if (!h)
			return;
		const a = root.addressOf(h);
		root.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "${key}", window = "address:${a}" })`,
			`sendshortcut ${mods}, ${key}, address:${a}`);
	}

	function fullscreenActive() {
		root.dispatch('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })', "fullscreen 0");
	}

	// Search: the best matches among the apps.
	function searchApps(text, limit) {
		const q = (text || "").trim().toLowerCase();
		if (!q)
			return [];
		const scored = [];
		for (const e of root.apps) {
			const name = e.name.toLowerCase();
			const extra = ((e.genericName || "") + " " + (e.keywords || "") + " " + (e.comment || "") + " " + (e.id || "")).toLowerCase();
			let s = -1;
			if (name.startsWith(q))
				s = 0;
			else if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
				s = 1;
			else if (name.indexOf(q) !== -1)
				s = 2;
			else if (extra.split(/[\s\-_.;,]+/).some(w => w.startsWith(q)))
				s = 3;
			if (s >= 0)
				scored.push({ s: s, e: e });
		}
		scored.sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name));
		return scored.slice(0, limit || 8).map(x => x.e);
	}

	function webSearch(text) {
		root.run(["xdg-open", (Theme.macos ? "https://www.google.com/search?q=" : "https://www.bing.com/search?q=") + encodeURIComponent(text.trim())]);
		root.closeAll();
	}

	// ------------------------------------------------------------- recent files
	// "Recommended" in the Windows 11 start menu: the files apps opened last,
	// from the freedesktop recently-used list.
	property var recent: []
	FileView {
		id: recentFile
		path: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/recently-used.xbel"
		watchChanges: true
		printErrors: false
		onFileChanged: reload()
		onLoaded: root.parseRecent(recentFile.text())
	}
	function parseRecent(xml) {
		const out = [];
		const re = /<bookmark\s([^>]*)>/g;
		let m;
		while ((m = re.exec(xml)) !== null) {
			const href = (m[1].match(/href="([^"]*)"/) || [])[1];
			const when = (m[1].match(/(?:modified|visited)="([^"]*)"/) || [])[1];
			if (!href || !href.startsWith("file://"))
				continue;
			let name = href.slice(href.lastIndexOf("/") + 1);
			try {
				name = decodeURIComponent(name);
			} catch (e) {}
			out.push({ href: href.replace(/&amp;/g, "&"), name: name.replace(/&amp;/g, "&"), time: new Date(when || 0) });
		}
		out.sort((a, b) => b.time - a.time);
		const seen = {};
		root.recent = out.filter(r => !seen[r.href] && (seen[r.href] = true)).slice(0, 6);
	}
	function when(date) {
		const now = root.clock.date;
		const mins = Math.floor((now - date) / 60000);
		if (mins < 1)
			return "Just now";
		if (mins < 60)
			return mins + "m ago";
		if (mins < 24 * 60 && now.getDate() === date.getDate())
			return Math.floor(mins / 60) + "h ago";
		const y = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
		if (date.toDateString() === y.toDateString())
			return "Yesterday at " + Qt.formatTime(date, "h:mm AP");
		return Qt.formatDate(date, now.getFullYear() === date.getFullYear() ? "MMM d" : "MMM d, yyyy");
	}

	readonly property var settingsApp: {
		for (const id of ["systemsettings", "org.kde.systemsettings", "org.gnome.Settings", "gnome-control-center", "garuda-settings-manager", "xfce-settings-manager", "nwg-look"]) {
			const e = DesktopEntries.byId(id);
			if (e)
				return e;
		}
		return root.firstWithCategory(["Settings"], []);
	}

	function launch(entry) {
		if (!entry)
			return;
		entry.execute();
		root.closeAll();
	}

	function run(cmd) {
		Quickshell.execDetached(cmd);
	}

	function openPath(xdgName) {
		root.run(["sh", "-c", 'xdg-open "$(xdg-user-dir ' + xdgName + ')"']);
		root.closeAll();
	}

	function openSettings() {
		if (root.settingsApp)
			root.launch(root.settingsApp);
		root.closeAll();
	}

	function power(action) {
		root.closeAll();
		root.run(["loginctl", action === "lock" ? "lock-session" : action]);
	}

	// ------------------------------------------------------------- windows
	readonly property string minimizedWorkspace: "special:uc_min"

	function hyprOf(toplevel) {
		for (const h of Hyprland.toplevels.values)
			if (h.wayland === toplevel)
				return h;
		return null;
	}

	function addressOf(h) {
		const a = h?.address ?? "";
		return a.startsWith("0x") ? a : "0x" + a;
	}

	function isMinimized(toplevel) {
		const h = root.hyprOf(toplevel);
		return !!h && h.workspace?.name === root.minimizedWorkspace;
	}

	function dispatch(lua, legacy) {
		root.run(["hyprctl", "dispatch"].concat(Hyprland.usingLua ? [lua] : legacy.split(" ")));
	}

	function minimize(toplevel) {
		const h = root.hyprOf(toplevel);
		if (!h)
			return;
		const a = root.addressOf(h);
		root.dispatch(`hl.dsp.window.move({ workspace = "${root.minimizedWorkspace}", follow = false, window = "address:${a}" })`,
			`movetoworkspacesilent ${root.minimizedWorkspace},address:${a}`);
	}

	// Back from the minimized windows to the workspace in front (never into a
	// scratchpad that happens to be open), then focused: one after the other,
	// so the focus cannot reach the window while it is still hidden.
	function restore(toplevel) {
		const h = root.hyprOf(toplevel);
		if (!h)
			return;
		const a = root.addressOf(h);
		Arranger.dispatchAll([Arranger.moveSilent(a, Arranger.currentWorkspace()), Arranger.focusWindow(a), Arranger.raiseActive()]);
	}

	// The scratchpad (special workspace) a window lives on, if any.
	function scratchpadOf(toplevel) {
		const name = root.hyprOf(toplevel)?.workspace?.name ?? "";
		return name.startsWith("special:") && name !== root.minimizedWorkspace ? name : "";
	}

	// Taskbar click on a window: restore, focus or minimize, as on Windows. A
	// window of a scratchpad hides its scratchpad instead of leaving it.
	function clickWindow(toplevel) {
		const pad = root.scratchpadOf(toplevel);
		if (root.isMinimized(toplevel))
			root.restore(toplevel);
		else if (toplevel.activated && pad)
			Arranger.dispatchAll([Arranger.toggleSpecial(pad)]);
		else if (toplevel.activated)
			root.minimize(toplevel);
		else
			root.focusWindow(toplevel);
	}

	// Windows has one desktop: the window comes here, the workspace stays.
	function focusWindow(toplevel) {
		const h = root.hyprOf(toplevel);
		if (!h || !Arranger.bringHere(root.addressOf(h)))
			toplevel.activate();
	}

	// "Show desktop": minimize everything on the screen, a second click undoes it.
	property var desktopShown: []
	function showDesktop() {
		if (root.desktopShown.length) {
			for (const t of root.desktopShown)
				if (t && root.isMinimized(t))
					root.restore(t);
			root.desktopShown = [];
			return;
		}
		// the ordinary workspace in front, not a scratchpad open over it
		const ws = Arranger.currentWorkspace();
		const hidden = [];
		for (const h of Hyprland.toplevels.values) {
			if (h.workspace?.name === ws && h.wayland) {
				hidden.push(h.wayland);
				root.minimize(h.wayland);
			}
		}
		root.desktopShown = hidden;
	}

	// Taskbar entries: pinned apps first, then other running apps, each with
	// its windows (Windows 10 default: "always combine, hide labels").
	readonly property var taskItems: {
		const tops = ToplevelManager.toplevels.values;
		const items = [];
		const used = new Set();
		for (const e of root.pinned)
			items.push({ entry: e, appId: e.id, windows: [] });
		for (const t of tops) {
			if (!t.appId && !t.title)
				continue;
			const e = DesktopEntries.heuristicLookup(t.appId);
			let item = items.find(i => (e && i.entry === e) || (!e && i.appId === t.appId));
			if (!item) {
				item = { entry: e, appId: t.appId, windows: [] };
				items.push(item);
			}
			item.windows.push(t);
		}
		return items;
	}

	// ------------------------------------------------------------- clock, keyboard, user
	property alias clock: clockObj
	SystemClock {
		id: clockObj
		precision: root.popup === "calendar" || Theme.hacker ? SystemClock.Seconds : SystemClock.Minutes
	}

	property string layoutName: ""
	readonly property string layoutShort: {
		const n = root.layoutName;
		if (!n)
			return "";
		const m = n.match(/\(([^)]+)\)/);
		return n.replace(/\s*\(.*\)/, "").slice(0, 3).toUpperCase();
	}
	readonly property string layoutRegion: {
		const n = root.layoutName;
		const m = n.match(/\(([^)]+)\)/);
		if (m && /^[A-Z]{2,3}$/.test(m[1]))
			return m[1];
		const iso = { Polish: "PL", English: "US", German: "DE", French: "FR", Spanish: "ES", Italian: "IT", Russian: "RU", Czech: "CZ", Slovak: "SK", Ukrainian: "UA", Portuguese: "PT", Dutch: "NL", Swedish: "SE", Norwegian: "NO", Danish: "DK", Finnish: "FI", Hungarian: "HU", Turkish: "TR", Greek: "GR", Japanese: "JP", Korean: "KR", Chinese: "CN", Lithuanian: "LT", Latvian: "LV", Estonian: "EE", Romanian: "RO", Bulgarian: "BG", Croatian: "HR", Serbian: "RS", Slovenian: "SI" };
		const lang = n.replace(/\s*\(.*\)/, "").trim();
		return iso[lang] ?? (m ? m[1].slice(0, 3).toUpperCase() : n.slice(0, 2).toUpperCase());
	}

	Process {
		id: layoutProc
		running: true
		command: ["hyprctl", "devices", "-j"]
		stdout: StdioCollector {
			onStreamFinished: {
				try {
					const kbs = JSON.parse(this.text).keyboards;
					const main = kbs.find(k => k.main) ?? kbs[0];
					if (main)
						root.layoutName = main.active_keymap;
				} catch (e) {}
			}
		}
	}

	Connections {
		target: Hyprland
		function onRawEvent(event) {
			if (event.name === "activelayout") {
				const parts = event.data.split(",");
				root.layoutName = parts.slice(1).join(",");
			}
		}
	}

	property string fullName: Theme.userName
	readonly property string userName: Quickshell.env("USER") || "root"
	// the machine's name, for hackermode's prompt
	property string hostName: "mainframe"
	FileView {
		path: "/proc/sys/kernel/hostname"
		printErrors: false
		onLoaded: root.hostName = this.text().trim() || "mainframe"
	}
	Process {
		running: true
		command: ["getent", "passwd", Quickshell.env("USER") || ""]
		stdout: StdioCollector {
			onStreamFinished: {
				const gecos = (this.text.split(":")[4] || "").split(",")[0];
				if (gecos)
					root.fullName = gecos;
			}
		}
	}

	// ------------------------------------------------------------- notifications
	property bool focusAssist: false
	property bool uacPreview: false
	property var toasts: []
	property int unread: 0

	// none with MacShell, which has its own notification server
	readonly property var notifications: notifier.item ? notifier.item.trackedNotifications : ({ values: [] })

	LazyLoader {
		id: notifier
		active: !Theme.macshell
		NotificationServer {
		keepOnReload: false
		bodySupported: true
		bodyMarkupSupported: true
		actionsSupported: true
		imageSupported: true
		persistenceSupported: true

		onNotification: n => {
			n.tracked = true;
			if (root.popup !== "action")
				root.unread += 1;
			if (!root.focusAssist || n.urgency === NotificationUrgency.Critical)
				root.toasts = root.toasts.concat([n]);
		}
		}
	}

	function dropToast(n) {
		root.toasts = root.toasts.filter(t => t !== n);
	}

	function clearNotifications() {
		for (const n of root.notifications.values.slice())
			n.dismiss();
		root.toasts = [];
	}

	onPopupChanged: if (root.popup === "action") root.unread = 0

	// ------------------------------------------------------------- IPC
	IpcHandler {
		target: "undercover"
		// `undercover wallpaper FILE` (MacShell's wallpaper picker calls it too)
		function setWallpaper(path: string): void {
			Theme.wallpaper = path;
		}
		function toggleStart(): void {
			root.toggle(Theme.hacker ? "terminal" : (Theme.macos ? "spotlight" : "start"), Hyprland.focusedMonitor?.name ?? "");
		}
		function openSearch(): void {
			root.open(Theme.hacker ? "terminal" : (Theme.macos ? "spotlight" : "search"), Hyprland.focusedMonitor?.name ?? "");
		}
		function toggleLaunchpad(): void {
			root.toggle("launchpad", Hyprland.focusedMonitor?.name ?? "");
		}
		function menu(name: string, screen: string): void {
			root.menuName = name;
			root.open("menu", screen);
		}
		function toggleActionCenter(): void {
			root.toggle("action", Hyprland.focusedMonitor?.name ?? "");
		}
		function closeAll(): void {
			root.closeAll();
		}
		function popup(name: string, screen: string): void {
			root.open(name, screen);
		}
		function previewToast(): void {
			root.toasts = root.toasts.concat([{ appName: "Microsoft Edge", appIcon: "", desktopEntry: "", image: "", summary: "Downloads", body: "setup.exe finished downloading.", actions: [{ identifier: "open", text: "Open file", invoke: () => {} }, { identifier: "folder", text: "Open folder", invoke: () => {} }], urgency: 1, expireTimeout: 0, dismiss: () => {} }]);
		}
		function bring(address: string): void {
			Arranger.bringHere(address);
		}
		function startState(expanded: bool, menu: string, letters: bool): void {
			root.startExpanded = expanded;
			root.startMenu = menu;
			root.startLetters = letters;
		}
		function previewUac(): void {
			root.uacPreview = !root.uacPreview;
		}
		function search(text: string, screen: string): void {
			root.open(Theme.hacker ? "terminal" : (Theme.macos ? "spotlight" : "search"), screen);
			root.searchText = text;
		}
	}
}
