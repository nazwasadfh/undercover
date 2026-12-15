//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// undercover: a Windows 10, Windows 11 or macOS desktop for Hyprland
// ($UNDERCOVER_PROFILE, set by `undercover --win10 / --win11 / --macos`).
ShellRoot {
	id: shell
	readonly property var screens: Quickshell.screens.filter(s => !Theme.screenFilter || s.name === Theme.screenFilter)

	Component.onCompleted: Arranger.start()

	// Windows 10
	Variants {
		model: Theme.win11 || Theme.macos || Theme.hacker ? [] : shell.screens
		delegate: Scope {
			id: win10
			required property var modelData

			Wallpaper {
				modelData: win10.modelData
			}
			Taskbar {
				id: taskbar
				modelData: win10.modelData
			}
			StartMenu {
				bar: taskbar
			}
			SearchPane {
				bar: taskbar
			}
			ActionCenter {
				bar: taskbar
			}
			CalendarFlyout {
				bar: taskbar
			}
			TaskView {
				bar: taskbar
			}
			Toasts {
				bar: taskbar
			}
		}
	}

	// Windows 11
	Variants {
		model: Theme.win11 ? shell.screens : []
		delegate: Scope {
			id: win11
			required property var modelData

			Wallpaper {
				modelData: win11.modelData
			}
			Taskbar11 {
				id: taskbar11
				modelData: win11.modelData
			}
			StartMenu11 {
				bar: taskbar11
			}
			QuickSettings11 {
				bar: taskbar11
			}
			NotificationCenter11 {
				bar: taskbar11
			}
			TaskView {
				bar: taskbar11
			}
			Toasts {
				bar: taskbar11
			}
		}
	}

	// macOS, with MacShell (github.com/0-ss/MacShell) drawing the desktop:
	// only the wallpaper is ours, and a pill while a screen recording runs
	Variants {
		model: Theme.macshell ? shell.screens : []
		delegate: Scope {
			id: macshell
			required property var modelData

			Wallpaper {
				modelData: macshell.modelData
			}
			RecordingPill {
				modelData: macshell.modelData
			}
		}
	}

	// macOS, our own
	Variants {
		model: Theme.macos && !Theme.macshell ? shell.screens : []
		delegate: Scope {
			id: mac
			required property var modelData

			Wallpaper {
				modelData: mac.modelData
			}
			MacMenuBar {
				id: menubar
				modelData: mac.modelData
			}
			MacDock {
				bar: menubar
			}
			MacSpotlight {
				bar: menubar
			}
			MacLaunchpad {
				bar: menubar
			}
			MacControlCenter {
				bar: menubar
			}
			MacNotificationCenter {
				bar: menubar
			}
			MacToasts {
				bar: menubar
			}
			MacAbout {
				bar: menubar
			}
		}
	}

	// hackermode
	Variants {
		model: Theme.hacker ? shell.screens : []
		delegate: Scope {
			id: hack
			required property var modelData

			HackerWallpaper {
				modelData: hack.modelData
			}
			HackerBar {
				id: hackbar
				modelData: hack.modelData
			}
			HackerTerminal {
				bar: hackbar
			}
			HackerToasts {
				bar: hackbar
			}
		}
	}

	// the password prompts
	LazyLoader {
		active: Theme.hacker
		HackerAuth {
			screens: shell.screens
		}
	}
	LazyLoader {
		active: !Theme.macos && !Theme.hacker
		UacDialog {
			screens: shell.screens
		}
	}
	LazyLoader {
		active: Theme.macos
		MacAuth {
			screens: shell.screens
		}
	}
}
