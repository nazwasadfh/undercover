#!/usr/bin/env python3
"""Draw the macOS profile's wallpaper: layered soft waves in violet, blue and
warm pink under a dusk sky, in the spirit of recent macOS wallpapers (an
original drawing). Run: tools/make-waves.py share/undercover/wallpaper/macos.svg
"""
import math
import sys

W, H = 1920, 1080

# each wave: (base height as a fraction of H, amplitude, wavelength, phase,
#             top colour, bottom colour)
WAVES = [
    (0.36, 70, 1.25, 0.3, "#7b5cff", "#3c2ba8"),
    (0.47, 80, 1.05, 1.6, "#a46bff", "#4b33c9"),
    (0.58, 75, 0.95, 3.1, "#ff7fb6", "#7a3fd6"),
    (0.68, 85, 1.15, 4.4, "#ffa48a", "#d4529d"),
    (0.79, 70, 0.85, 0.9, "#5f8bff", "#3346c2"),
    (0.90, 60, 1.35, 2.2, "#3e63e6", "#1d2a8f"),
]


def wave_path(base, amp, length, phase):
    """A smooth closed band: a sum of two sines along the top, sampled into
    cubic Béziers (Catmull-Rom), then down to the bottom of the picture."""
    n = 48
    pts = []
    for i in range(n + 1):
        x = -60 + (W + 120) * i / n
        t = x / W * 2 * math.pi / length
        y = base * H + amp * math.sin(t + phase) + amp * 0.35 * math.sin(2.3 * t + phase * 1.7)
        pts.append((x, y))
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(i + 2, len(pts) - 1)]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f" C{c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}"
    d += f" L{W + 60} {H + 60} L-60 {H + 60} Z"
    return d


def main(out):
    defs = [
        '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#1b1446"/><stop offset=".45" stop-color="#4a2c8f"/>'
        '<stop offset="1" stop-color="#c25aa8"/></linearGradient>',
        '<radialGradient id="glow" cx=".72" cy=".3" r=".55">'
        '<stop offset="0" stop-color="#ffb38a" stop-opacity=".55"/>'
        '<stop offset="1" stop-color="#ffb38a" stop-opacity="0"/></radialGradient>',
        '<filter id="soft" x="-5%" y="-20%" width="110%" height="140%">'
        '<feGaussianBlur in="SourceAlpha" stdDeviation="18"/><feOffset dy="-10"/>'
        '<feComponentTransfer><feFuncA type="linear" slope=".45"/></feComponentTransfer>'
        '<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>',
    ]
    body = [f'<rect width="{W}" height="{H}" fill="url(#sky)"/>', f'<rect width="{W}" height="{H}" fill="url(#glow)"/>']
    for i, (base, amp, length, phase, top, bottom) in enumerate(WAVES):
        defs.append(f'<linearGradient id="w{i}" x1="0" y1="0" x2=".25" y2="1">'
                    f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')
        # a light sheen along the crest
        defs.append(f'<linearGradient id="s{i}" x1="0" y1="0" x2="0" y2="1">'
                    f'<stop offset="0" stop-color="#ffffff" stop-opacity=".22"/>'
                    f'<stop offset=".12" stop-color="#ffffff" stop-opacity="0"/></linearGradient>')
        d = wave_path(base, amp, length, phase)
        body.append(f'<path d="{d}" fill="url(#w{i})" filter="url(#soft)"/>')
        body.append(f'<path d="{d}" fill="url(#s{i})"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
           f'<defs>{"".join(defs)}</defs>{"".join(body)}</svg>\n')
    with open(out, "w") as f:
        f.write(svg)
    print("wallpaper ->", out)


main(sys.argv[1] if len(sys.argv) > 1 else "share/undercover/wallpaper/macos.svg")
