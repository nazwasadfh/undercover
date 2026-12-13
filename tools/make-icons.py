#!/usr/bin/env python3
"""Generate the undercover icon set (original drawings in the spirit of the
Segoe MDL2 glyphs used by Windows 10). Run: tools/make-icons.py share/undercover/shell/icons
"""
import os
import sys

W = "#ffffff"
LINE = 'fill="none" stroke="{c}" stroke-width="1" stroke-linecap="square" stroke-linejoin="miter"'


def svg(body, size=16, color=W):
    body = body.replace("$L", LINE.format(c=color)).replace("$C", color)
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
                '<path d="M8.6 3.5l-3 5h2.6l-1 4 3.2-5.2H7.8z" fill="$C" stroke="#1f1f1f" stroke-width="0.6"/>')
    return svg(body)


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
                       '<circle cx="12" cy="12" r="3" fill="#1f1f1f" stroke="$C" stroke-width="1"/><path d="M10 14l4-4" $L/>'),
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
    "project": svg('<rect x="1.5" y="2.5" width="9" height="7" $L/><rect x="5.5" y="6.5" width="9" height="7" fill="#1f1f1f" stroke="$C" stroke-width="1"/>'),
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

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for name, data in icons.items():
    with open(os.path.join(out, name + ".svg"), "w") as f:
        f.write(data)
print(len(icons), "icons ->", out)
