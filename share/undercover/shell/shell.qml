//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// undercover: a Windows 10 or Windows 11 desktop for Hyprland
// ($UNDERCOVER_PROFILE, set by `undercover --win10 / --win11`).
ShellRoot {
	id: shell
	readonly property var screens: Quickshell.screens.filter(s => !Theme.screenFilter || s.name === Theme.screenFilter)

	Component.onCompleted: Arranger.start()

	// Windows 10
	Variants {
		model: Theme.win11 ? [] : shell.screens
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

	UacDialog {
		screens: shell.screens
	}
}
