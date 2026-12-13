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


def mac():
    """macOS glyphs (SF Symbols in spirit, original drawings): dark for the
    light menu bar and popovers, and a white copy ("-w") of the ones drawn on
    the blue Control Center buttons. Plus a few full-colour Dock icons."""
    dark, white = "#1d1d1f", "#ffffff"

    def glyphs(c):
        st = 'fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"'

        def s(w=1.3):
            return st.format(c=c, w=w)

        def wifi(level):
            # a fan of three arcs over a dot; the ones above the level are faint
            arcs = ["M5.6 10.4a3.4 3.4 0 0 1 4.8 0", "M3.4 8.1a6.6 6.6 0 0 1 9.2 0", "M1.2 5.8a9.8 9.8 0 0 1 13.6 0"]
            body = f'<circle cx="8" cy="12.6" r="1.25" fill="{c}"/>'
            for i, d in enumerate(arcs):
                op = "1" if i < level else "0.25"
                body += f'<path d="{d}" {s(1.6)} opacity="{op}"/>'
            return svg(body, color=c)

        return {
            "apple": svg(
                f'<path fill="{c}" d="M8 4.7c-1.1 0-1.9-.6-3-.6-1.8 0-3.1 1.6-3.1 4 0 3.1 2 6.5 3.5 6.5.9 0 1.4-.5 2.6-.5'
                's1.6.5 2.6.5c1.4 0 2.8-2.2 3.4-4-1.4-.6-2.2-1.8-2.2-3.2 0-1.2.6-2.2 1.5-2.8-.7-.5-1.6-.6-2.3-.6'
                '-1.1 0-1.9.6-3 .6z"/><path fill="{c}" d="M8.1 3.9c-.1-1.3.9-2.5 2.3-2.6.1 1.4-.9 2.5-2.3 2.6z"/>', color=c),
            "control-center": svg(
                f'<rect x="1.5" y="2.2" width="13" height="5" rx="2.5" {s(1.2)}/><circle cx="12" cy="4.7" r="1.6" fill="{c}"/>'
                f'<rect x="1.5" y="8.8" width="13" height="5" rx="2.5" {s(1.2)}/><circle cx="4" cy="11.3" r="1.6" fill="{c}"/>', color=c),
            "search": svg(f'<circle cx="6.6" cy="6.6" r="4.6" {s(1.6)}/><path d="M10.1 10.1l4.1 4.1" {s(1.8)}/>', color=c),
            "wifi-0": wifi(0), "wifi-1": wifi(1), "wifi-2": wifi(2), "wifi-3": wifi(3),
            "wifi-off": svg(f'<circle cx="8" cy="12.6" r="1.25" fill="{c}"/>'
                            f'<path d="M5.6 10.4a3.4 3.4 0 0 1 4.8 0M3.4 8.1a6.6 6.6 0 0 1 9.2 0M1.2 5.8a9.8 9.8 0 0 1 13.6 0" {s(1.6)} opacity="0.25"/>'
                            f'<path d="M2.5 2l11 11" {s(1.4)}/>', color=c),
            "ethernet": svg(f'<path d="M3 4.5h10v6.5H3zM5.5 11v2.5h5V11M5.5 6.8v2M8 6.8v2M10.5 6.8v2" {s(1.2)}/>', color=c),
            "bluetooth": svg(f'<path d="M4.5 5.2L11.3 10.8 8 13.7V2.3l3.3 2.9-6.8 5.6" {s(1.4)}/>', color=c),
            "airdrop": svg(f'<circle cx="8" cy="9" r="1.4" fill="{c}"/><path d="M5.2 12a4 4 0 1 1 5.6 0" {s(1.3)}/>'
                           f'<path d="M3.3 14a6.6 6.6 0 1 1 9.4 0" {s(1.3)}/>', color=c),
            "moon": svg(f'<path fill="{c}" d="M9.8 1.6a6.6 6.6 0 1 0 4.8 9.6 5.4 5.4 0 0 1-4.8-9.6z"/>', color=c),
            "sun": svg(f'<circle cx="8" cy="8" r="2.9" fill="{c}"/>'
                       f'<path d="M8 1.2v1.6M8 13.2v1.6M1.2 8h1.6M13.2 8h1.6M3.2 3.2l1.1 1.1M11.7 11.7l1.1 1.1'
                       f'M3.2 12.8l1.1-1.1M11.7 4.3l1.1-1.1" {s(1.3)}/>', color=c),
            "speaker": svg(f'<path fill="{c}" d="M1.5 5.8h2.8L8 2.7v10.6L4.3 10.2H1.5z"/>'
                           f'<path d="M10.2 5.8a3 3 0 0 1 0 4.4M12.1 3.9a5.8 5.8 0 0 1 0 8.2" {s(1.3)}/>', color=c),
            "speaker-off": svg(f'<path fill="{c}" d="M1.5 5.8h2.8L8 2.7v10.6L4.3 10.2H1.5z"/>'
                               f'<path d="M10.5 6l4 4M14.5 6l-4 4" {s(1.3)}/>', color=c),
            "play": svg(f'<path fill="{c}" d="M4.5 2.6v10.8c0 .5.5.8.9.5l8.1-5.4a.6.6 0 0 0 0-1L5.4 2.1c-.4-.3-.9 0-.9.5z"/>', color=c),
            "pause": svg(f'<rect x="3.6" y="2.5" width="3" height="11" rx=".8" fill="{c}"/><rect x="9.4" y="2.5" width="3" height="11" rx=".8" fill="{c}"/>', color=c),
            "next": svg(f'<path fill="{c}" d="M1.5 3.5v9l6-4.5zM8 3.5v9l6-4.5z"/>', color=c),
            "previous": svg(f'<path fill="{c}" d="M14.5 3.5v9l-6-4.5zM8 3.5v9L2 8z"/>', color=c),
            "display": svg(f'<rect x="1.5" y="2.5" width="13" height="8.5" rx="1.3" {s(1.2)}/><path d="M5.5 13.5h5M8 11v2.5" {s(1.2)}/>', color=c),
            "stage": svg(f'<rect x="5.5" y="3" width="9" height="10" rx="1.3" {s(1.2)}/>'
                         f'<path d="M1.8 4v2M1.8 7.2v1.6M1.8 10v2" {s(1.5)}/>', color=c),
            "mirroring": svg(f'<rect x="1.5" y="2.5" width="13" height="8.5" rx="1.3" {s(1.2)}/>'
                             f'<rect x="4.5" y="5" width="7" height="3.5" rx=".6" fill="{c}"/>', color=c),
            "battery-saver": svg(f'<rect x="1.5" y="4.5" width="11.5" height="7" rx="2" {s(1.1)}/><path d="M14.4 6.8v2.4" {s(1.3)}/>'
                                 f'<rect x="3.2" y="6.2" width="4" height="3.6" rx=".8" fill="{c}"/>', color=c),
            "keyboard": svg(f'<rect x="1.2" y="4" width="13.6" height="8" rx="1.4" {s(1.1)}/>'
                            f'<path d="M3.6 6.6h.1M6 6.6h.1M8.4 6.6h.1M10.8 6.6h.1M3.6 9.4h.1M12.4 9.4h.1M5.6 9.4h4.8" {s(1.3)}/>', color=c),
            "chevron-right": svg(f'<path d="M6 3.5L10.5 8 6 12.5" {s(1.5)}/>', color=c),
            "chevron-down": svg(f'<path d="M3.5 6L8 10.5 12.5 6" {s(1.5)}/>', color=c),
            "check": svg(f'<path d="M3 8.6l3.1 3.1L13 4.8" {s(1.6)}/>', color=c),
            "close": svg(f'<path d="M4.5 4.5l7 7M11.5 4.5l-7 7" {s(1.4)}/>', color=c),
            "bell": svg(f'<path d="M8 1.8a4.2 4.2 0 0 0-4.2 4.2v3.2L2.4 11.6h11.2l-1.4-2.4V6A4.2 4.2 0 0 0 8 1.8z" fill="{c}"/>'
                        f'<path d="M6.2 13.2a1.9 1.9 0 0 0 3.6 0" {s(1.3)}/>', color=c),
            "bolt": svg('<path d="M9.4 1.2L3.2 9.1h4.1l-1 5.7 6.5-8.2H8.6z" fill="#1d1d1f" stroke="#ffffff" stroke-width="1.1" stroke-linejoin="round"/>', color=c),
            "gear": svg(f'<circle cx="8" cy="8" r="2.2" {s(1.2)}/>'
                        f'<path d="M6.9 1.5h2.2l.4 1.8 1.3.7 1.7-.7 1.1 1.9-1.3 1.2v1.4l1.3 1.2-1.1 1.9-1.7-.7-1.3.7-.4 1.8H6.9'
                        f'l-.4-1.8-1.3-.7-1.7.7-1.1-1.9 1.3-1.2V6.4L2.4 5.2l1.1-1.9 1.7.7 1.3-.7z" {s(1.2)}/>', color=c),
        }

    icons = {"m-" + k: v for k, v in glyphs(dark).items()}
    for k, v in glyphs(white).items():
        icons["m-" + k + "-w"] = v

    # ---- full-colour Dock icons (64 px, the rounded-square "squircle" of macOS)
    def tile(defs, body):
        return ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
                f'<defs>{defs}</defs>{body}</svg>\n')

    squircle = "M32 4c17 0 28 0 28 28S49 60 32 60 4 60 4 32 15 4 32 4z"
    colors = ["#ff5f57", "#ffbd2e", "#28c840", "#32ade6", "#5e5ce6", "#bf5af2", "#ff375f", "#ff9f0a", "#30d158"]
    cells = "".join(
        f'<rect x="{15 + (i % 3) * 12}" y="{15 + (i // 3) * 12}" width="10" height="10" rx="3" fill="{col}"/>'
        for i, col in enumerate(colors))
    icons["m-launchpad"] = tile(
        '<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f2f2f5"/>'
        '<stop offset="1" stop-color="#c9cad1"/></linearGradient>',
        f'<path d="{squircle}" fill="url(#g)"/><path d="{squircle}" fill="none" stroke="#00000014"/>{cells}')

    can = ('<linearGradient id="b" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#d9dbe1"/>'
           '<stop offset=".5" stop-color="#f7f8fa"/><stop offset="1" stop-color="#c8cbd3"/></linearGradient>')
    body = ('<path d="M13 17h38l-3.6 39.5c-.2 2-1.9 3.5-3.9 3.5H20.5c-2 0-3.7-1.5-3.9-3.5z" fill="url(#b)" fill-opacity=".9"'
            ' stroke="#9ea3ad" stroke-width="1"/>'
            '<path d="M22 22l1.4 33M28 22l.5 33M36 22l-.5 33M42 22l-1.4 33" stroke="#aeb3bd" stroke-width="1.2" stroke-linecap="round"/>'
            '<ellipse cx="32" cy="17" rx="19.5" ry="3.6" fill="#eef0f3" stroke="#9ea3ad" stroke-width="1"/>')
    icons["m-trash"] = tile(can, body)
    papers = ('<path d="M18 16c2-7 9-9 13-6 3-4 11-3 13 2 4 0 7 3 5 6H16c-1-1 0-2 2-2z" fill="#ffffff" stroke="#b9bdc6"/>'
              '<path d="M24 13l5 3M35 10l1 6M42 13l-3 4" stroke="#c9ccd3" stroke-width="1"/>')
    icons["m-trash-full"] = tile(can, body.replace('<ellipse', papers + '<ellipse', 1))

    icons["m-lock"] = tile(
        '<linearGradient id="l" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f6c84c"/>'
        '<stop offset="1" stop-color="#e0a21b"/></linearGradient>',
        '<path d="M21 28v-7a11 11 0 0 1 22 0v7" fill="none" stroke="#8e9097" stroke-width="5"/>'
        '<rect x="14" y="27" width="36" height="28" rx="6" fill="url(#l)"/>'
        '<circle cx="32" cy="39" r="3.6" fill="#7a5a0e"/><path d="M32 41v6" stroke="#7a5a0e" stroke-width="3" stroke-linecap="round"/>')
    return icons


out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "share/undercover/shell/icons")
sets = [(out, build())]
sets[0][1].update(fluent())
sets[0][1].update(mac())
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
