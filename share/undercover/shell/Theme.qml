pragma Singleton

import QtQuick
import Quickshell

// Windows 10 (20H2, dark "Windows mode", default blue accent) look.
Singleton {
	id: root

	// colours
	readonly property color accent: "#0078d7"
	readonly property color accentLight: "#429ce3"
	readonly property color accentLighter: "#76b9ed"
	readonly property color accentDark: "#005a9e"
	readonly property color taskbar: "#f0101010"
	readonly property color flyout: "#f51f1f1f"
	readonly property color flyoutSolid: "#1f1f1f"
	readonly property color flyoutRaised: "#2b2b2b"
	readonly property color border: "#3d3d3d"
	readonly property color hover: "#1affffff"
	readonly property color pressed: "#33ffffff"
	readonly property color selected: "#26ffffff"
	readonly property color text: "#ffffff"
	readonly property color textDim: "#a6a6a6"
	readonly property color textDisabled: "#6e6e6e"
	readonly property color tile: "#d90078d7"
	readonly property color quickTile: "#3b3b3b"

	// sizes (100 % scaling)
	readonly property int taskbarHeight: 40
	readonly property int taskButtonWidth: 48
	readonly property int fontSmall: 11
	readonly property int fontNormal: 12
	readonly property int fontBody: 14
	readonly property int fontTitle: 20

	// The closest installed relative of Segoe UI.
	readonly property string font: {
		const have = Qt.fontFamilies();
		for (const f of ["Segoe UI", "Selawik", "Open Sans", "Noto Sans", "DejaVu Sans"])
			if (have.indexOf(f) !== -1)
				return f;
		return "sans-serif";
	}
	readonly property string fontLight: {
		const have = Qt.fontFamilies();
		for (const f of ["Segoe UI Light", "Selawik Light", "Open Sans Light", "Noto Sans Light"])
			if (have.indexOf(f) !== -1)
				return f;
		return root.font;
	}

	// settings passed by the undercover script
	readonly property string bin: Quickshell.env("UNDERCOVER_BIN") || "undercover"
	readonly property string wallpaper: Quickshell.env("UNDERCOVER_WALLPAPER") || ""
	readonly property string screenFilter: Quickshell.env("UNDERCOVER_SCREEN") || ""
	readonly property string pinned: Quickshell.env("UNDERCOVER_PINNED") || ""
	readonly property string tiles: Quickshell.env("UNDERCOVER_TILES") || ""
	readonly property string userName: Quickshell.env("UNDERCOVER_USER_NAME") || Quickshell.env("USER") || "User"

	function icon(name) {
		return Qt.resolvedUrl("icons/" + name + ".svg");
	}

	function appIcon(name) {
		if (!name)
			return Qt.resolvedUrl("icons/app.svg");
		if (name.startsWith("/") || name.startsWith("file:"))
			return name.startsWith("/") ? "file://" + name : name;
		return Quickshell.iconPath(name, "application-x-executable");
	}
}
