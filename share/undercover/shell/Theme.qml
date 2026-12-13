pragma Singleton

import QtQuick
import Quickshell

// Windows 10 (20H2, dark "Windows mode", default blue accent) look, the
// Windows 11 (23H2, light mode) one in the f* properties ("Fluent"), and the
// macOS (Tahoe, light mode) one in the m* properties.
Singleton {
	id: root

	// win10, win11 or macos, from `undercover --win10 / --win11 / --macos`
	readonly property string profile: Quickshell.env("UNDERCOVER_PROFILE") || "win10"
	readonly property bool win11: root.profile === "win11"
	readonly property bool macos: root.profile === "macos"
	readonly property bool hacker: root.profile === "hackermode"
	// macOS drawn by MacShell: this shell keeps only the wallpaper and the
	// password prompt
	readonly property bool macshell: root.macos && Quickshell.env("UNDERCOVER_MACSHELL") === "1"

	// hackermode: an operations console. Graphite and light grey, one red
	// accent, amber for a warning; flat colours, no gradients anywhere.
	readonly property color hAccent: "#ff3347"
	readonly property color hAccentSoft: "#2eff3347" // a selected row, a hovered button
	readonly property color hAccentFaint: "#14ff3347" // a header strip
	readonly property color hBright: "#eef2f5"
	readonly property color hText: "#c8d3db"
	readonly property color hDim: "#62798a"
	readonly property color hFaint: "#1a2833"
	readonly property color hRed: "#ff3347"
	readonly property color hAmber: "#ffb547"
	readonly property color hPanel: "#e6050a0e" // translucent, blurred by Hyprland
	readonly property color hBox: "#cc071018" // a panel on the desktop
	readonly property int hBarHeight: 28
	readonly property string hFont: {
		const have = Qt.fontFamilies();
		for (const f of ["JetBrains Mono", "JetBrainsMono Nerd Font", "IBM Plex Mono", "Fira Code", "Source Code Pro", "Hack", "Cascadia Mono", "DejaVu Sans Mono", "Liberation Mono"])
			if (have.indexOf(f) !== -1)
				return f;
		return "monospace";
	}

	// macOS Tahoe, light mode (Liquid Glass)
	readonly property color mAccent: "#0a84ff"
	readonly property color mAccentPress: "#0062cc"
	readonly property color mText: "#1d1d1f"
	readonly property color mTextDim: "#6e6e73"
	readonly property color mTextFaint: "#a1a1a6"
	readonly property color mMenu: "#c7f4f4f6" // menus and popovers, blurred by Hyprland
	readonly property color mMenuStroke: "#26000000"
	readonly property color mHighlight: "#0a84ff" // the selected menu item
	readonly property color mSeparator: "#1a000000"
	readonly property color mGlass: "#b3f2f2f5" // Control Center, notifications
	readonly property color mGlassEdge: "#2e000000" // the hairline outside the rim
	readonly property color mModule: "#73ffffff" // a control inside Control Center
	readonly property color mModuleStroke: "#14000000"
	readonly property color mDock: "#40f5f5f7"
	readonly property color mDockStroke: "#4dffffff"
	readonly property color mWidget: "#a6f6f6f8" // a desktop widget
	// the menu bar has no background: its text is white over a dark wallpaper
	// and black over a light one (Wallpaper.qml measures the top of it)
	property bool mBarOnDark: true
	readonly property color mBarText: root.mBarOnDark ? "#ffffff" : "#1d1d1f"
	readonly property string mBarIcon: root.mBarOnDark ? "-w" : ""
	readonly property bool mWidgets: Quickshell.env("UNDERCOVER_WIDGETS") !== "0"
	readonly property int mMenuBarHeight: 25
	readonly property int mDockIcon: 54
	readonly property string mFont: {
		const have = Qt.fontFamilies();
		for (const f of ["SF Pro Text", "SF Pro", "SF Pro Display", ".AppleSystemUIFont", "Inter", "Inter Variable", "Helvetica Neue", "Helvetica", "Nimbus Sans", "Cantarell", "Open Sans", "Noto Sans", "DejaVu Sans"])
			if (have.indexOf(f) !== -1)
				return f;
		return "sans-serif";
	}
	readonly property string mFontDisplay: {
		const have = Qt.fontFamilies();
		for (const f of ["SF Pro Display", "SF Pro", "Inter Display", "Inter"])
			if (have.indexOf(f) !== -1)
				return f;
		return root.mFont;
	}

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

	// Windows 11, light mode
	readonly property color fAccent: "#005fb8"
	readonly property color fAccentHover: "#1a6fc2"
	readonly property color fAccentPress: "#3a83c9"
	readonly property color fAccentText: "#003e92"
	readonly property color fText: "#1b1b1b"
	readonly property color fTextDim: "#5f5f5f"
	readonly property color fTextDisabled: "#a0a0a0"
	readonly property color fTaskbar: "#d9eef2f6" // acrylic, blurred by Hyprland
	readonly property color fTaskbarEdge: "#1f000000"
	readonly property color fFlyout: "#e6f2f4f7"
	readonly property color fFlyoutSolid: "#f3f3f3"
	readonly property color fFooter: "#0a000000"
	readonly property color fStroke: "#21000000"
	readonly property color fDivider: "#14000000"
	readonly property color fCard: "#b3ffffff"
	readonly property color fCardHover: "#d9ffffff"
	readonly property color fHover: "#0f000000"
	readonly property color fPress: "#08000000"
	readonly property color fActive: "#0c000000"
	readonly property color fTaskHover: "#99ffffff" // buttons on the taskbar
	readonly property color fTaskActive: "#d9ffffff"
	readonly property color fControl: "#b3ffffff" // text fields, sliders' thumbs
	readonly property color fControlStroke: "#29000000"
	readonly property int fRadius: 8
	readonly property int fRadiusSmall: 4
	readonly property int fTaskbarHeight: 48
	readonly property string fFont: {
		const have = Qt.fontFamilies();
		for (const f of ["Segoe UI Variable Text", "Segoe UI Variable", "Segoe UI", "Selawik", "Inter", "Open Sans", "Noto Sans", "DejaVu Sans"])
			if (have.indexOf(f) !== -1)
				return f;
		return "sans-serif";
	}
	readonly property string fFontDisplay: {
		const have = Qt.fontFamilies();
		for (const f of ["Segoe UI Variable Display", "Segoe UI Variable"])
			if (have.indexOf(f) !== -1)
				return f;
		return root.fFont;
	}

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
	// `undercover wallpaper FILE` changes it while on
	property string wallpaper: Quickshell.env("UNDERCOVER_WALLPAPER") || ""
	readonly property string screenFilter: Quickshell.env("UNDERCOVER_SCREEN") || ""
	readonly property string pinned: Quickshell.env("UNDERCOVER_PINNED") || ""
	readonly property string tiles: Quickshell.env("UNDERCOVER_TILES") || ""
	readonly property string userName: Quickshell.env("UNDERCOVER_USER_NAME") || Quickshell.env("USER") || "User"

	// dark: the dark glyphs drawn for light backgrounds (Windows 11)
	function icon(name, dark) {
		const dir = dark && !name.startsWith("w11-") && !name.startsWith("m-") ? "icons/dark/" : "icons/";
		return Qt.resolvedUrl(dir + name + ".svg");
	}

	function appIcon(name) {
		if (!name)
			return Qt.resolvedUrl("icons/app.svg");
		if (name.startsWith("/") || name.startsWith("file:"))
			return name.startsWith("/") ? "file://" + name : name;
		return Quickshell.iconPath(name, "application-x-executable");
	}
}
