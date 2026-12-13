#!/usr/bin/env python3
"""Draw the Windows 11 profile's wallpaper: a blue bloom of folded ribbons on
a light background. An original drawing in the spirit of the default Windows
11 wallpaper (not a copy of it). Writes SVG; the Makefile renders it to PNG.

Run: tools/make-bloom.py share/undercover/wallpaper/win11.svg
"""
import sys

W, H = 1920, 1080
CX, CY = 960, 625
SCALE = 1.1

out = []
add = out.append

add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
add('<defs>')
add('<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="#cfdff3"/><stop offset="0.55" stop-color="#e4edf8"/>'
    '<stop offset="1" stop-color="#bcd2ee"/></linearGradient>')
add('<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5">'
    '<stop offset="0" stop-color="#3d8bff" stop-opacity="0.55"/>'
    '<stop offset="0.6" stop-color="#7fb4ff" stop-opacity="0.18"/>'
    '<stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient>')
add('<filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="2.2"/></filter>')
add('<filter id="shadow" x="-30%" y="-30%" width="160%" height="160%">'
    '<feGaussianBlur stdDeviation="18"/></filter>')

# a ribbon petal pointing up from the origin; the gradient runs along it
PETALS = [
    # angle, length, width, twist, base colour, tip colour, opacity
    (-112, 520, 250, 0.35, "#0b3ca8", "#4f9dff", 0.80),
    (-68, 540, 260, -0.30, "#0a44bd", "#5ea9ff", 0.80),
    (-150, 430, 220, 0.25, "#0c3a9a", "#3f86f0", 0.75),
    (-30, 440, 230, -0.25, "#0d48c4", "#62adff", 0.75),
    (-90, 470, 200, 0.05, "#1557d6", "#9ccfff", 0.85),
    (175, 360, 210, 0.30, "#0e3d9c", "#3b7fe6", 0.70),
    (5, 370, 220, -0.30, "#1049b8", "#4f97f5", 0.70),
    (140, 300, 190, -0.25, "#0b3797", "#2f6fd6", 0.65),
    (40, 310, 190, 0.25, "#0c3fa6", "#3b82ea", 0.65),
    (-128, 330, 170, -0.20, "#2a6ae0", "#b5dcff", 0.85),
    (-52, 340, 170, 0.20, "#2b70e6", "#bde0ff", 0.85),
]
PETALS = [(a, l * SCALE, w * SCALE * 1.05, t, b, tp, o) for a, l, w, t, b, tp, o in PETALS]
for i, (ang, length, width, twist, base, tip, op) in enumerate(PETALS):
    add(f'<linearGradient id="p{i}" x1="0" y1="1" x2="0" y2="0">'
        f'<stop offset="0" stop-color="#062a7c"/><stop offset="0.25" stop-color="{base}"/><stop offset="0.75" stop-color="{tip}"/>'
        f'<stop offset="1" stop-color="#e8f4ff"/></linearGradient>')
add('</defs>')

add(f'<rect width="{W}" height="{H}" fill="url(#bg)"/>')
add(f'<ellipse cx="{CX}" cy="{CY}" rx="820" ry="560" fill="url(#glow)"/>')


def petal(length, width, twist):
    """A leaf with one side fuller than the other: a ribbon folded over."""
    lw = width * (0.5 + twist)
    rw = width * (0.5 - twist)
    return (f"M0 0 C {-lw:.1f} {-length * 0.22:.1f} {-lw * 0.9:.1f} {-length * 0.78:.1f} {width * twist * 0.4:.1f} {-length:.1f} "
            f"C {rw * 0.9:.1f} {-length * 0.78:.1f} {rw:.1f} {-length * 0.22:.1f} 0 0 Z")


# soft shadows first, then the petals, then their bright folds
for ang, length, width, twist, *_ in PETALS:
    add(f'<path d="{petal(length, width, twist)}" fill="#0a2a6e" opacity="0.18" filter="url(#shadow)" '
        f'transform="translate({CX} {CY + 14}) rotate({ang + 90})"/>')
for i, (ang, length, width, twist, base, tip, op) in enumerate(PETALS):
    tr = f'translate({CX} {CY}) rotate({ang + 90})'
    add(f'<path d="{petal(length, width, twist)}" fill="url(#p{i})" opacity="{op}" transform="{tr}"/>')
    # the fold: a lighter inner ribbon along one edge
    add(f'<path d="{petal(length * 0.97, width * 0.42, twist * 1.6)}" fill="#cfe7ff" opacity="0.22" '
        f'filter="url(#soft)" transform="{tr}"/>')
    add(f'<path d="{petal(length, width, twist)}" fill="none" stroke="#e6f3ff" stroke-width="1.4" '
        f'opacity="0.4" transform="{tr}"/>')

# the heart of the bloom
add(f'<circle cx="{CX}" cy="{CY}" r="70" fill="#0b3a9e" opacity="0.55" filter="url(#shadow)"/>')
add('</svg>')

path = sys.argv[1] if len(sys.argv) > 1 else "win11.svg"
with open(path, "w") as f:
    f.write("\n".join(out) + "\n")
print("bloom ->", path)
