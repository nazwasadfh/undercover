#!/usr/bin/env python3
"""Generate the undercover icon set (original drawings in the spirit of the
Segoe MDL2 glyphs used by Windows 10). Run: tools/make-icons.py share/undercover/shell/icons
"""
import os
import sys

W = "#ffffff"
BG = "#1f1f1f"  # the background some glyphs cut out of
LINE = 'fill="none" stroke="{c}" stroke-width="1" stroke-linecap="square" stroke-linejoin="miter"'


def svg(body, size=16, color=None):
    color = color or W
    body = body.replace("$L", LINE.format(c=color)).replace("$C", color).replace("$B", BG)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 {size} {size}">{body}</svg>\n')


def logo(color):
    return svg('<g fill="$C"><rect x="1" y="1" width="6.5" height="6.5"/><rect x="8.5" y="1" width="6.5" height="6.5"/>'
               '<rect x="1" y="8.5" width="6.5" height="6.5"/><rect x="8.5" y="8.5" width="6.5" height="6.5"/></g>',
               color=color)


def speaker(waves):
    body = '<path d="M1.5 5.5h3l4-3.5v12l-4-3.5h-3z" $L/>'
    arcs = ['<path d="M10.5 6.2a2.4 2.4 0 0 1 0 3.6" $L/>',
            '<path d="M12 4.6a4.6 4.6 0 0 1 0 6.8" $L/>',
            '<path d="M13.5 3a6.8 6.8 0 0 1 0 10" $L/>']
    return svg(body + "".join(arcs[:waves]))


def wifi(level):
    arcs = [(2.2, "M6.4 11.3a2.3 2.3 0 0 1 3.2 0"),
            (4.4, "M4.8 9.6a4.6 4.6 0 0 1 6.4 0"),
            (6.6, "M3.2 7.9a6.9 6.9 0 0 1 9.6 0"),
            (8.8, "M1.5 6.2a9.2 9.2 0 0 1 13 0")]
    body = '<circle cx="8" cy="13" r="0.9" fill="$C"/>'
    for i, (_, d) in enumerate(arcs):
        op = "1" if i < level else "0.35"
        body += f'<path d="{d}" $L opacity="{op}"/>'
    return svg(body)


def battery(tenths, charging=False):
    body = ('<rect x="1.5" y="4.5" width="12" height="7" $L/>'
            '<rect x="14" y="6.5" width="1" height="3" fill="$C"/>')
    if tenths:
        body += f'<rect x="3" y="6" width="{9 * tenths / 10:.2f}" height="4" fill="$C"/>'
    if charging:
        body = ('<rect x="1.5" y="4.5" width="12" height="7" $L/>'
                '<rect x="14" y="6.5" width="1" height="3" fill="$C"/>'
                '<path d="M8.6 3.5l-3 5h2.6l-1 4 3.2-5.2H7.8z" fill="$C" stroke="$B" stroke-width="0.6"/>')
    return svg(body)


def build():
    """The icon table, drawn with the current W / LINE / BG."""
    icons = {
        "start": logo(W),
        "start-hover": logo("#4cc2ff"),
        "search": svg('<circle cx="9.5" cy="6.5" r="4.5" $L/><path d="M6.3 9.7L1.5 14.5" $L/>'),
        "search-dark": svg('<circle cx="9.5" cy="6.5" r="4.5" $L/><path d="M6.3 9.7L1.5 14.5" $L/>', color="#000000"),
        "taskview": svg('<rect x="4.5" y="3.5" width="7" height="9" $L/><path d="M2 5v6M14 5v6" $L/>'),
        "menu": svg('<path d="M1.5 3.5h13M1.5 8h13M1.5 12.5h13" $L/>'),
        "user": svg('<circle cx="8" cy="5.5" r="3" $L/><path d="M2.5 14.5a5.5 5.5 0 0 1 11 0" $L/>'),
        "documents": svg('<path d="M3.5 1.5h6l3 3v10h-9z" $L/><path d="M9.5 1.5v3h3" $L/>'),
        "pictures": svg('<rect x="1.5" y="2.5" width="13" height="11" $L/><path d="M1.5 11l4-4 3 3 2-2 4 4" $L/>'
                        '<circle cx="10.5" cy="5.5" r="1" $L/>'),
        "settings": svg('<circle cx="8" cy="8" r="2.5" $L/>'
                        '<path d="M6.9 1.5h2.2l.4 1.8 1.3.6 1.6-1 1.6 1.6-1 1.6.6 1.3 1.8.4v2.2l-1.8.4-.6 1.3 1 1.6-1.6 1.6-1.6-1-1.3.6-.4 1.8H6.9l-.4-1.8-1.3-.6-1.6 1-1.6-1.6 1-1.6-.6-1.3-1.8-.4V6.9l1.8-.4.6-1.3-1-1.6 1.6-1.6 1.6 1 1.3-.6z" $L/>'),
        "power": svg('<path d="M5 3.3a6 6 0 1 0 6 0" $L/><path d="M8 1v7" $L/>'),
        "lock": svg('<rect x="3.5" y="7.5" width="9" height="7" $L/><path d="M5.5 7.5V5a2.5 2.5 0 0 1 5 0v2.5" $L/>'),
        "sleep": svg('<path d="M10 2a6 6 0 1 0 4 10A6.5 6.5 0 0 1 10 2z" $L/>'),
        "restart": svg('<path d="M13 8a5 5 0 1 1-1.5-3.6" $L/><path d="M12 1.5v3h-3" $L/>'),
        "chevron-up": svg('<path d="M3 10l5-5 5 5" $L/>'),
        "chevron-down": svg('<path d="M3 6l5 5 5-5" $L/>'),
        "chevron-right": svg('<path d="M6 3l5 5-5 5" $L/>'),
        "chevron-left": svg('<path d="M10 3L5 8l5 5" $L/>'),
        "arrow-right": svg('<path d="M2 8h11M9 4l4 4-4 4" $L/>'),
        "close": svg('<path d="M3 3l10 10M13 3L3 13" $L/>'),
        "more": svg('<g fill="$C"><circle cx="3" cy="8" r="1"/><circle cx="8" cy="8" r="1"/><circle cx="13" cy="8" r="1"/></g>'),
        "volume-mute": svg('<path d="M1.5 5.5h3l4-3.5v12l-4-3.5h-3z" $L/><path d="M10.5 6l4 4M14.5 6l-4 4" $L/>'),
        "volume-0": speaker(0),
        "volume-1": speaker(1),
        "volume-2": speaker(2),
        "volume-3": speaker(3),
        "wifi-0": wifi(0), "wifi-1": wifi(1), "wifi-2": wifi(2), "wifi-3": wifi(3), "wifi-4": wifi(4),
        "ethernet": svg('<rect x="1.5" y="2.5" width="13" height="8" $L/><path d="M8 10.5v3M4 13.5h8" $L/>'),
        "network-off": svg('<circle cx="8" cy="8" r="6.5" $L/><ellipse cx="8" cy="8" rx="2.8" ry="6.5" $L/><path d="M1.5 8h13" $L/>'
                           '<circle cx="12" cy="12" r="3" fill="$B" stroke="$C" stroke-width="1"/><path d="M10 14l4-4" $L/>'),
        "globe": svg('<circle cx="8" cy="8" r="6.5" $L/><ellipse cx="8" cy="8" rx="2.8" ry="6.5" $L/><path d="M1.5 8h13M2.5 4.5h11M2.5 11.5h11" $L/>'),
        "notifications": svg('<path d="M1.5 2.5h13v9h-4l-2.5 2.5V11.5h-6.5z" $L/>'),
        "notifications-new": svg('<path d="M1 2h14v10h-4.3L8 14.7V12H1z" fill="$C"/>'),
        "bluetooth": svg('<path d="M4 4.5l7.5 6.5-3.5 3V2l3.5 3L4 11.5" $L/>'),
        "airplane": svg('<path d="M7 1.5h2l.5 5 5 2.5v1.5l-5-1.5-.5 3.5 2 1.5V15L8 14l-3 1v-1l2-1.5-.5-3.5-5 1.5V9l5-2.5z" $L/>'),
        "location": svg('<path d="M8 15s-5-5.2-5-8.5a5 5 0 0 1 10 0C13 9.8 8 15 8 15z" $L/><circle cx="8" cy="6.5" r="1.8" $L/>'),
        "focus": svg('<path d="M10 2a6 6 0 1 0 4 10A6.5 6.5 0 0 1 10 2z" $L/>'),
        "night-light": svg('<circle cx="8" cy="8" r="3" $L/><path d="M8 1v2M8 13v2M1 8h2M13 8h2M3 3l1.4 1.4M11.6 11.6L13 13M3 13l1.4-1.4M11.6 4.4L13 3" $L/>'),
        "brightness": svg('<circle cx="8" cy="8" r="3" $L/><path d="M8 1v2M8 13v2M1 8h2M13 8h2M3 3l1.4 1.4M11.6 11.6L13 13M3 13l1.4-1.4M11.6 4.4L13 3" $L/>'),
        "snip": svg('<circle cx="4" cy="12" r="2.2" $L/><circle cx="12" cy="12" r="2.2" $L/><path d="M5.5 10.4L12 1.5M10.5 10.4L4 1.5" $L/>'),
        "vpn": svg('<path d="M8 1.5l5.5 2v4c0 3.5-2.5 6-5.5 7-3-1-5.5-3.5-5.5-7v-4z" $L/>'),
        "project": svg('<rect x="1.5" y="2.5" width="9" height="7" $L/><rect x="5.5" y="6.5" width="9" height="7" fill="$B" stroke="$C" stroke-width="1"/>'),
        "connect": svg('<rect x="1.5" y="2.5" width="13" height="9" $L/><path d="M5 14.5h6" $L/><path d="M4.5 9a3.5 3.5 0 0 1 7 0" $L/>'),
        "tablet": svg('<rect x="2.5" y="1.5" width="11" height="13" $L/><path d="M7 12.5h2" $L/>'),
        "battery-saver": svg('<path d="M3 13c0-6 4-10 11-10-0.5 7-4 11-10 11z" $L/><path d="M2 14.5L8 8.5" $L/>'),
        "app": svg('<rect x="2.5" y="2.5" width="11" height="11" $L/><path d="M2.5 5.5h11" $L/>'),
        "desktop": svg('<rect x="1.5" y="2.5" width="13" height="9" $L/><path d="M8 11.5v2.5M4.5 14h7" $L/>'),
    }
    for i in range(11):
        icons[f"battery-{i * 10}"] = battery(i)
    icons["battery-charging"] = battery(0, charging=True)

    # Recycle bin desktop icon (48 px, colour): an original drawing.
    icons["recycle-bin"] = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">'
        '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0">'
        '<stop offset="0" stop-color="#cfe6f7"/><stop offset="0.5" stop-color="#f4faff"/><stop offset="1" stop-color="#b9d6ee"/>'
        '</linearGradient></defs>'
        '<path d="M11 13h26l-3 30H14z" fill="url(#g)" stroke="#6f93b3" stroke-width="1"/>'
        '<ellipse cx="24" cy="13" rx="13" ry="3" fill="#e9f4fd" stroke="#6f93b3" stroke-width="1"/>'
        '<path d="M17 18l1.5 21M24 18v21M31 18l-1.5 21" stroke="#9dbad3" stroke-width="1"/>'
        '<path d="M20 26l4-4 4 4M24 22v8" fill="none" stroke="#2d8a3e" stroke-width="2"/>'
        '</svg>\n')
    return icons



def fluent():
    """Windows 11 glyphs (Fluent style: rounded strokes), dark, for the light theme."""
    d = "#1b1b1b"
    r = 'fill="none" stroke="{c}" stroke-width="1.1" stroke-linecap="round" stroke-linejoin="round"'.format(c=d)

    def f(body, size=16):
        return svg(body.replace("$R", r), size=size, color=d)

    # the start button: four panes with a soft blue gradient
    start = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
        '<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0" stop-color="#52c7ff"/><stop offset="1" stop-color="#0067c0"/></linearGradient></defs>'
        '<g fill="url(#a)"><rect x="1" y="1" width="10.6" height="10.6" rx="1.2"/>'
        '<rect x="12.4" y="1" width="10.6" height="10.6" rx="1.2"/>'
        '<rect x="1" y="12.4" width="10.6" height="10.6" rx="1.2"/>'
        '<rect x="12.4" y="12.4" width="10.6" height="10.6" rx="1.2"/></g></svg>\n')
    return {
        "w11-start": start,
        "w11-search": f('<circle cx="6.8" cy="6.8" r="4.8" $R/><path d="M10.3 10.3l4.2 4.2" $R/>'),
        "w11-taskview": svg(
            '<rect x="1.5" y="3.5" width="9" height="7" rx="1.5" fill="none" stroke="#1b1b1b" stroke-width="1.1"/>'
            '<rect x="5.5" y="6.5" width="9" height="7" rx="1.5" fill="#0067c0"/>'),
        "w11-bell": f('<path d="M8 1.8a4.2 4.2 0 0 0-4.2 4.2v3.2L2.4 11.6h11.2l-1.4-2.4V6A4.2 4.2 0 0 0 8 1.8z" $R/>'
                      '<path d="M6.2 13.4a1.9 1.9 0 0 0 3.6 0" $R/>'),
        "w11-edit": f('<path d="M10.8 2.4l2.8 2.8-8 8-3.4.6.6-3.4z" $R/><path d="M9.4 3.8l2.8 2.8" $R/>'),
        "w11-accessibility": f('<circle cx="8" cy="2.9" r="1.3" $R/><path d="M2.5 5.5l5.5 1.2 5.5-1.2M8 6.7v3.3l-2.5 4.5M8 10l2.5 4.5" $R/>'),
        "w11-focus": f('<circle cx="8" cy="8" r="6.2" $R/><circle cx="8" cy="8" r="2.6" $R/>'),
        "w11-power": f('<path d="M4.6 3.6a5.8 5.8 0 1 0 6.8 0" $R/><path d="M8 1.5v6" $R/>'),
        "w11-settings": f('<circle cx="8" cy="8" r="2.2" $R/>'
                          '<path d="M6.9 1.5h2.2l.4 1.8 1.3.7 1.7-.7 1.1 1.9-1.3 1.2v1.4l1.3 1.2-1.1 1.9-1.7-.7-1.3.7-.4 1.8H6.9'
                          'l-.4-1.8-1.3-.7-1.7.7-1.1-1.9 1.3-1.2V6.4L2.4 5.2l1.1-1.9 1.7.7 1.3-.7z" $R/>'),
        "w11-folder": svg(
            '<path d="M1 3.5A1.5 1.5 0 0 1 2.5 2h3.4l1.6 1.6h6A1.5 1.5 0 0 1 15 5.1v7.4a1.5 1.5 0 0 1-1.5 1.5h-11'
            'A1.5 1.5 0 0 1 1 12.5z" fill="#f8c24a"/><path d="M1 5.5h14v7a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 1 12.5z" fill="#ffd767"/>'),
        "w11-file": svg('<path d="M3.5 1.5h6l3 3v10h-9z" fill="#ffffff" stroke="#5f7da8" stroke-width="1" stroke-linejoin="round"/>'
                        '<path d="M9.5 1.5v3h3" fill="#dbe7f5" stroke="#5f7da8" stroke-width="1" stroke-linejoin="round"/>'
                        '<path d="M5.5 8h5M5.5 10h5M5.5 12h3" stroke="#5f7da8" stroke-width="0.8"/>'),
        "w11-back": f('<path d="M14 8H2.5M7 3.5L2.5 8 7 12.5" $R/>'),
        "w11-expand": f('<path d="M4 6.5l4 4 4-4" $R/>'),
        "w11-collapse": f('<path d="M4 9.5l4-4 4 4" $R/>'),
        "w11-plus": f('<path d="M8 3v10M3 8h10" $R/>'),
        "w11-minus": f('<path d="M3 8h10" $R/>'),
        "w11-play": f('<path d="M5 3.2v9.6L12.6 8z" $R/>'),
        "w11-check": svg('<path d="M3 8.5l3 3 7-7" fill="none" stroke="#ffffff" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>'),
        "w11-user": (
            '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40">'
            '<circle cx="20" cy="20" r="20" fill="#dfe5ee"/><circle cx="20" cy="15.5" r="6.5" fill="#8a97aa"/>'
            '<path d="M7.5 33a13 13 0 0 1 25 0A19.9 19.9 0 0 1 20 40a19.9 19.9 0 0 1-12.5-7z" fill="#8a97aa"/></svg>\n'),
    }


out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "share/undercover/shell/icons")
sets = [(out, build())]
sets[0][1].update(fluent())
# the same glyphs, dark and with rounded strokes, for the light Windows 11 theme
W, BG = "#1b1b1b", "#f3f3f3"
LINE = 'fill="none" stroke="{c}" stroke-width="1.1" stroke-linecap="round" stroke-linejoin="round"'
dark = build()
dark["start"] = dark["start-hover"] = svg(
    '<g fill="#0067c0"><rect x="1" y="1" width="6.5" height="6.5"/><rect x="8.5" y="1" width="6.5" height="6.5"/>'
    '<rect x="1" y="8.5" width="6.5" height="6.5"/><rect x="8.5" y="8.5" width="6.5" height="6.5"/></g>')
sets.append((os.path.join(out, "dark"), dark))

for d, icons in sets:
    os.makedirs(d, exist_ok=True)
    for name, data in icons.items():
        with open(os.path.join(d, name + ".svg"), "w") as fh:
            fh.write(data)
    print(len(icons), "icons ->", d)
