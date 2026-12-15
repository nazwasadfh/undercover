pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// A screen recording started from the user's own shell (illogical-impulse's
// record.sh runs wf-recorder) keeps going after that shell is hidden. This
// sees it ($UNDERCOVER_RECORDERS) so each desktop can show it with a stop
// button; `undercover stop-recording` stops it and saves the file.
Singleton {
	id: root

	property bool active: false
	property real startedAt: 0 // ms since the epoch
	property bool stopping: false
	property real now: Date.now()
	readonly property int seconds: root.active ? Math.max(0, Math.floor((root.now - root.startedAt) / 1000)) : 0
	// "0:42", "12:05", "1:02:09"
	readonly property string elapsed: {
		const s = root.seconds;
		const h = Math.floor(s / 3600);
		const m = Math.floor(s / 60) % 60;
		const ss = String(s % 60).padStart(2, "0");
		return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss;
	}
	readonly property var names: (Quickshell.env("UNDERCOVER_RECORDERS") ?? "wf-recorder wl-screenrec").split(/\s+/).filter(n => n !== "")

	function stop() {
		if (!root.active || root.stopping)
			return;
		root.stopping = true;
		Quickshell.execDetached([Theme.bin, "stop-recording"]);
	}

	// the oldest recorder of this user and how long it has run
	Process {
		id: probe
		command: ["sh", "-c", "ps -C \"$1\" -o uid=,etimes= | awk -v u=\"$(id -u)\" '$1 == u { print $2 }' | sort -n | tail -n 1", "sh", root.names.join(",")]
		stdout: StdioCollector {
			id: probeOut
			onStreamFinished: {
				const secs = parseInt(probeOut.text.trim());
				if (isNaN(secs)) {
					root.active = false;
					root.stopping = false;
					return;
				}
				const started = Date.now() - secs * 1000;
				// keep the start steady; etimes only has whole seconds
				if (!root.active || Math.abs(started - root.startedAt) > 2000)
					root.startedAt = started;
				root.active = true;
			}
		}
	}
	Timer {
		interval: 1000
		running: root.names.length > 0
		repeat: true
		triggeredOnStart: true
		onTriggered: {
			root.now = Date.now();
			if (!probe.running)
				probe.running = true;
		}
	}
}
