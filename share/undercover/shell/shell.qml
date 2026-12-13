//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// undercover: a Windows 10 desktop for Hyprland.
ShellRoot {
	id: shell
	readonly property var screens: Quickshell.screens.filter(s => !Theme.screenFilter || s.name === Theme.screenFilter)

	Component.onCompleted: Arranger.start()

	Variants {
		model: shell.screens
		delegate: Scope {
			id: perScreen
			required property var modelData

			Wallpaper {
				modelData: perScreen.modelData
			}
			Taskbar {
				id: taskbar
				modelData: perScreen.modelData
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

	UacDialog {
		screens: shell.screens
	}
}
