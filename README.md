# undercover

One command turns a Hyprland session into something that looks like Windows 10,
Windows 11 or macOS from across the room, or like an operations console. A second one puts everything back, like
`kali-undercover` does on Kali Linux.

```
undercover --win10 on     # the Windows 10 disguise
undercover --win10 off    # back to your desktop
undercover --win11 on     # the Windows 11 disguise (switches over from win10)
undercover --win11 off
undercover --win11        # on or off
undercover --macos on     # the macOS disguise
undercover --hackermode   # an operations console, launcher on Super+E
undercover                # while it is on: back to your desktop
undercover status         # "on (win11)" or "off"
```

While the disguise is off, a profile is required: `undercover` or
`undercover on` without a profile flag is an error. While it is on,
`undercover` and `undercover off` switch off the active profile, whichever it
is; `off` with a profile other than the active one is an error.

## Profiles

| | `--win10` | `--win11` |
| --- | --- | --- |
| Taskbar | dark, apps on the left, "Type here to search" box, Action Center button | light acrylic (blurred), centred Start, search pill, Task View and apps, the active app marked with a blue pill; network, volume and battery in one button; clock with a bell |
| Start menu | app list, live tiles | centred: search box, 18 pinned apps, "All apps", "Recommended" files (the recently used files list), the user and power menus. Typing searches; results with "Best match" and a details pane |
| Quick panels | Action Center, separate flyouts for network, volume, battery and calendar | Quick Settings (Wi-Fi with a network page, Bluetooth, Airplane mode, Energy saver, Night light, Do not disturb, brightness, volume with an output page) and the notification centre with a calendar and Focus |
| Windows | square, 1 px blue border, no blur | rounded corners, a soft grey edge, bigger shadows, blur behind translucent windows and panels |
| Title bars | white, 30 px | light grey, 32 px, wider caption buttons |
| Wallpaper | `wallpapers/win10.jpg` if you add it, else `win10.svg` | `wallpapers/win11.jpg` if you add it, else `win11.svg` (an original blue bloom) |

Both share the window layout, the single desktop, Task View, the cursors, the
notification server and the UAC dialog described below.

### macOS

`--macos` gives the windows macOS title bars (the red, yellow and green
"traffic lights" on the left, a centred title), rounded corners and big soft
shadows, black arrow cursors and an original dusk wallpaper
(`wallpapers/macos.jpg` wins if you add one). It behaves like a Mac too:

- the window you click gets the focus, not the one under the pointer
  (scrolling still goes to the window under it), and any window edge resizes;
- windows float and a new one opens about the middle of the screen;
- windows zoom in and out softly when they open and close, and workspaces
  slide sideways like Spaces (your own animations come back on `off`);
- workspaces stay: a Mac has Spaces, so there is no single desktop here
  (`UNDERCOVER_ONE_DESKTOP=1` brings it back);
- the title bars follow MacShell's appearance: dark grey with a light title in
  dark mode (MacShell's default), light grey in light mode, in MacShell's font
  (Open Runde, installed with the package) unless SF Pro is installed;
- a macOS GTK theme and icon theme are used when installed (`WhiteSur`,
  `McMojave`, ...; the dark or light variant to match), for the Dock, the
  app lists and the apps started from them.

The Quickshell processes of the disguise run with Qt's GTK platform theme. The
KDE one (`QT_QPA_PLATFORMTHEME=kde` or `qtengine`) looks icons up through
KIconThemes, which crashed Quickshell (SIGSEGV in `KIconTheme::iconPath`).

The rest of the desktop comes from [MacShell](https://github.com/0-ss/MacShell)
(MIT), a macOS Tahoe shell for Quickshell with Liquid Glass, when it is found:

1. `UNDERCOVER_MACSHELL=/path/to/MacShell`, if set (`none` turns MacShell off),
2. `~/.config/quickshell/MacShell`, if you installed MacShell yourself,
3. the copy in the package (`makepkg` fetches it), or `build/macshell` in the
   source tree (`make macshell`).

undercover then does what MacShell's installer would do, but only in the
running session. The layer rules (blur behind the glass) and MacShell's keys
(Super+Space Spotlight, Alt+Tab switcher, Super+V clipboard, Super+. emoji,
Print screenshot, Ctrl+Alt+W wallpapers, Super+Z settings) go in with
`hyprctl eval`, plus Super+Tab and Super+Shift+Tab for the app switcher, as
Cmd+Tab on a Mac; a key you have already bound keeps your action. Nothing is
written to `hyprland.lua`. The title bars stay hyprbars' (this MacShell
commit does not use its own `WindowDecor`); their yellow light minimizes into
MacShell's Dock.

The package applies small fixes to MacShell (`patches/macshell`): Hyprland
0.57 gives special workspaces no id, which made MacShell draw title bars of
hidden scratchpad and minimized windows on the desktop and show them through
the glass of the Dock and the menu bar. MacShell keeps its settings in `~/.config/macbar`,
`macdock`, `macshell`, `macwidgets` and `maclock`: undercover saves them first
and puts them back as they were on `off` (folders that were not there are
removed), along with the caches it creates and the clipboard watchers it
starts. undercover draws the wallpaper and the password prompt; MacShell's
wallpaper picker changes it through `undercover wallpaper FILE`.

### hackermode

`--hackermode` turns the desktop into an operations console. The windows
stay tiled on your workspaces, with gaps, no title bars, a flat red edge on the
window in front, a faint glow and a little transparency. Graphite and grey
with one red accent, and no gradients.

- **The bar:** your session (`user@host`), the workspaces, the window in front
  in the middle, and live CPU, memory, network throughput, battery and a
  clock with seconds.
- **The desktop:** a dark grid with live panels:
  - CPU with every core;
  - memory and swap;
  - the busiest processes (`ps`);
  - the network interfaces, with a throughput graph of the last minute and
    a half;
  - the established connections (`ss`).
- **The launcher:** **Super+E** opens a command line for the apps. Type part
  of a name, pick with the arrows, Enter. Super+E is only added while the
  profile is on; if you have your own Super+E, both run.
- **Notifications and the password prompt (polkit):** console boxes in the
  same style.
- **Apps and cursor:** apps started from the launcher get a dark GTK theme;
  the cursor stays yours.

### macOS without MacShell

Without MacShell undercover draws its own macOS desktop: a menu bar with the
Apple and app menus, the Dock with Launchpad and the Trash, Spotlight (apps,
a calculator, web search), Launchpad, Control Center, the notification centre
and desktop widgets.

It works on **Arch** and on **Artix** (dinit, OpenRC, runit, s6). No service
manager is used: everything happens in the user session. The power menu uses
`loginctl`, which both systemd and elogind provide.

## What changes (Windows 10 profile)

The whole desktop is drawn by undercover's own Quickshell config
(`/usr/share/undercover/shell`), started with `qs -p`, so your Quickshell
configs are not touched.

| Part | How |
| --- | --- |
| Taskbar | Start, the "Type here to search" box, Task View, pinned and running apps (underline, live window previews on hover, a jump list on right click, middle click opens a new window), a tray with hidden icons, network, volume (mouse wheel), battery, keyboard layout (e.g. POL/PL), clock with date, Action Center with a counter, the "show desktop" strip |
| Start menu | an icon rail that expands with labels, an A–Z list with letter headers and an alphabet grid, "Productivity" and "Explore" tiles with a live calendar tile, power (Sleep, Shut down, Restart) and account (Lock) menus. Super+E opens it too |
| Search | the Windows 10 pane: All/Apps/Documents/Web tabs, "Best match", details with app actions, "Search the web" (Bing) |
| Action Center | notifications grouped by app, quick actions (network, Bluetooth, focus assist, night light, screen snip, battery saver...), brightness |
| Flyouts | calendar with clock, volume, network (Wi-Fi list with connecting), battery |
| Notifications | its own notification server with Windows 10 toasts in the bottom right corner |
| Task View | live previews of all windows |
| Admin password | a "User Account Control" dialog as the polkit agent |
| Window layout | windows float and overlap, each with its own size and place, the way a person would leave them (no fixed grid, no even gaps); new windows too. Windows that already floated (dialogs, your own rules) are left alone. `undercover off` tiles them again |
| One desktop | Windows has no workspaces, so all windows come to the workspace that was open when undercover started. A taskbar click brings the window to you instead of switching workspaces; new windows sent elsewhere by rules come here too; switching to another workspace (by a key bind or an app asking for focus) brings its windows to this desktop. Special workspaces (scratchpads) keep their windows: a click on one in the taskbar shows its scratchpad, a second click hides it. `undercover off` sends every window back where it came from |
| Windows | a white title bar with ─ □ ✕ (the hyprbars plugin, when installed), no gaps, square corners, a 1 px #0078D7 border, a shadow, no blur and no animations; the effects of the borders-plus-plus and dynamic-cursors plugins are turned off meanwhile |
| Cursor | the bundled Windows-style `undercover-cursors` theme (or an installed theme like `Windows-10`/`We10X`) |
| Wallpaper | `wallpapers/win10.jpg` when you add it (see [Wallpapers](#wallpapers)); otherwise a built-in drawing in the style of the Windows 10 wallpaper. A Recycle Bin icon on the desktop |

## What it leaves alone

**None of your configuration files.** It does not change `hyprland.conf`/`hyprland.lua`,
`gsettings`/dconf, your Quickshell configs or anything else.

- Hyprland options are changed only in the running session. With a Lua config
  (Hyprland ≥ 0.55) this goes through `hyprctl eval`: the previous values are
  kept in Hyprland's memory and put back by `undercover off`. The Super+E
  bind it adds is removed through its own handle, so your SUPER binds stay.
  With a classic (hyprlang) config the changes go through `hyprctl keyword`,
  and `undercover off` runs `hyprctl reload config-only`.
- The hyprbars plugin is loaded with `hyprctl plugin load` only while undercover
  is on and unloaded by `off`. If you already use it, undercover keeps your
  title bars.
- Windows minimized from the taskbar go to the special workspace
  `special:uc_min`, and `undercover off` brings them back.
- State is kept in `$XDG_RUNTIME_DIR/undercover/` (tmpfs), so it is gone after
  logging out.

## What happens to your current bar (Quickshell and so on)

`undercover on` looks for processes that draw layers on the screen
(`hyprctl layers`): Quickshell, another Waybar, ags, eww, hyprpaper, swww and the
like, plus notification daemons (mako, dunst, swaync, fnott). For each one it
saves the command line, working directory and environment from `/proc`, then
stops it. `undercover off` starts them again with the same data. For example,
`qs -c ~/.config/quickshell/…` comes back exactly as Hyprland started it.

Processes run as services (`systemd --user`, dinit, runit, s6) are not killed,
because the service manager could start them a second time. undercover prints
a message and leaves them alone. A process counts as a service when its parent
is a service manager and, on systemd, only when it also has its own
`*.service` cgroup. Orphans adopted by `systemd --user` or by init (dinit/runit
as PID 1 on Artix) are not services, and neither are the processes that
`undercover off` restored.

### Screen recordings (illogical-impulse)

A recording you started from your own shell keeps going when undercover hides
that shell. In illogical-impulse that is the recorder overlay, the bar's
record button or Super+Shift+R, which all run `record.sh` and so
`wf-recorder`. While it runs, undercover's desktop shows it with the time so
far, and a click stops it:

- Windows 10 and 11: a red dot with the time in the notification area;
- macOS: the stop button in the menu bar, or with MacShell a small pill under
  its menu bar;
- hackermode: `REC 0:42` in the bar.

`undercover stop-recording` does the same from a terminal or a key bind. It
stops the recorder the way Ctrl+C does, so the file is finished, prints where
the file is and sends a "Recording saved" notification. illogical-impulse's own
keys still work too: with its shell hidden they fall back to `record.sh`,
which stops a running recording. Nothing in illogical-impulse is changed. The
recorders it looks for are set in `UNDERCOVER_RECORDERS` (default:
`wf-recorder wl-screenrec`).

## Installation

```
git clone <repo> undercover && cd undercover
makepkg -si
```

Without a package: `make && sudo make install` (or `make PREFIX=$HOME/.local install`).
It also runs straight from the repository: `./bin/undercover`.

Dependencies: `hyprland quickshell jq procps-ng util-linux xdg-utils`; to build,
`librsvg`, `python` and `git`. Optional: `ttf-selawik` from the AUR (an open font close
to Segoe UI), hyprbars from `hyprland-plugins` (through `hyprpm`), `networkmanager`,
`brightnessctl`, `grim` + `slurp` + `wl-clipboard`, `hyprsunset`,
`power-profiles-daemon`, `pavucontrol`, and `elogind` on Artix.

## Key binding

undercover does not add anything to your config on purpose. If you want a
shortcut, add it yourself.

Hyprland with a Lua config:

```lua
hl.bind("SUPER + CTRL + U", hl.dsp.exec_cmd("undercover --win11"))
```

Classic `hyprland.conf`:

```
bind = SUPER CTRL, U, exec, undercover --win11
```

There is also an "Undercover" entry in the application menu (Windows 10, with
a Windows 11 action in its right-click menu). Other commands,
handy for your own shortcuts: `undercover start-menu`, `undercover search`,
`undercover action-center`, `undercover launchpad`, `undercover stop-recording`.

## Settings

Everything is optional. Copy `/usr/share/doc/undercover/undercover.conf.example`
to `~/.config/undercover/undercover.conf`. Among other things you can set there:
processes not to hide (`UNDERCOVER_KEEP`), your own wallpaper, themes, turning
off the Super+E bind, title bars, floating windows or the single desktop, and
the pinned apps and Start menu tiles.

## Limitations

- Without the hyprbars plugin windows have no title bar.
- There is no Windows-style lock screen: "Lock" runs `loginctl lock-session`,
  which is your usual hyprlock.
- If your Quickshell runs as a service rather than a plain process, it stays on
  and holds the notification server and the polkit agent. undercover's toasts
  and UAC dialog do not work then.
- GTK/Qt apps that are already open keep their theme. The `GTK_THEME` theme only
  reaches apps started from the Start menu, and only when such a theme is installed.
- The Super+E bind with a hyprlang config: `off` reloads the whole config,
  so `exec=` lines (not `exec-once=`) run again.

## Wallpapers

The real Windows wallpapers belong to Microsoft, so they are not in this
repository. To use them, put `win10.jpg` and `win11.jpg` (or `.png`; `macos.jpg`
for macOS) in the
`wallpapers/` folder before `makepkg -si` or `make install`. Git ignores
everything in that folder. Without them, undercover uses its own drawings.

After installing, you can also put them in `~/.local/share/undercover/wallpaper/`
without rebuilding, or point `UNDERCOVER_WALLPAPER` at any picture.

## License

MIT. The icons, cursors and the drawn wallpapers (`win10.svg`, `win11.svg`,
`macos.svg`) are original drawings from this repository. MacShell, when the
package includes it, is MIT by its own author (its licence is installed as
`MacShell-LICENSE`).
