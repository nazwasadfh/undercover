#!/usr/bin/env python3
"""Build the "undercover-cursors" (Windows 10 style) and
"undercover-mac-cursors" (macOS style) Xcursor themes: original drawings.
Needs only rsvg-convert.
Run: tools/make-cursors.py OUTDIR   (creates both themes in OUTDIR)
"""
import math
import os
import struct
import subprocess
import sys
import tempfile
import zlib

SIZES = (24, 32, 48)  # nominal sizes; drawings use a 24-unit canvas


def svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
            + body + "</svg>")


def cursors(mac):
    """The drawings of one theme: Windows 10 (white, black outline, a blue
    ring while busy) or macOS (black, white outline, the spinning colour
    wheel)."""
    OUT, FILL = ("#ffffff", "#000000") if mac else ("#000000", "#ffffff")
    global_arrow = "1.5,1 1.5,17.6 5.4,13.9 8.1,19.9 10.7,18.8 8.1,13 13.3,13" if mac else None
    ARROW_PTS = global_arrow or "1,1 1,18 5,14.2 7.8,20.6 10.2,19.6 7.5,13.3 12.6,13.3"
    ARROW = f'<polygon points="{ARROW_PTS}" fill="{FILL}" stroke="{OUT}" stroke-width="1" stroke-linejoin="miter"/>'


    def double_arrow(angle):
        body = ('<g transform="rotate({a} 12 12)">'
                '<polygon points="2,12 7,7 7,10 17,10 17,7 22,12 17,17 17,14 7,14 7,17" '
                f'fill="{FILL}" stroke="{OUT}" stroke-width="1" stroke-linejoin="miter"/></g>').format(a=angle)
        return svg(body)


    def busy_ring(frame, frames, with_arrow=False):
        cx, cy, r = (12, 12, 7.5) if not with_arrow else (16.5, 16.5, 4.6)
        start = 2 * math.pi * frame / frames
        end = start + math.pi * 1.25
        x1, y1 = cx + r * math.cos(start), cy + r * math.sin(start)
        x2, y2 = cx + r * math.cos(end), cy + r * math.sin(end)
        width = 3 if not with_arrow else 2.2
        ring = (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#ffffff" stroke-width="{width + 1.6}"/>'
                f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#9fd2f7" stroke-width="{width}"/>'
                f'<path d="M{x1:.2f} {y1:.2f} A{r} {r} 0 1 1 {x2:.2f} {y2:.2f}" fill="none" stroke="#0078d7" '
                f'stroke-width="{width}" stroke-linecap="round"/>')
        return svg((ARROW if with_arrow else "") + ring)


    HAND = svg(
        '<path d="M7.5 11.5V3.4a1.4 1.4 0 0 1 2.8 0v6.1V8.3a1.4 1.4 0 0 1 2.8 0v1.5a1.4 1.4 0 0 1 2.8 0v1'
        'a1.4 1.4 0 0 1 2.8 0v4.7c0 3.2-2.2 6-5.6 6h-1.6c-2 0-3.3-.9-4.4-2.6L3.9 14.4a1.4 1.4 0 0 1 2.3-1.6z" '
        f'fill="{FILL}" stroke="{OUT}" stroke-width="1" stroke-linejoin="round"/>'
        f'<path d="M10.3 9.5v3.5M13.1 9.8v3.2M15.9 10.8v2.4" stroke="{OUT}" stroke-width="0.8"/>')

    IBEAM = svg(
        f'<path d="M8.5 3h2.5c.6 0 1 .3 1 .8 0-.5.4-.8 1-.8h2.5M8.5 21h2.5c.6 0 1-.3 1-.8 0 .5.4.8 1 .8h2.5M12 4v16'
        f'M10 12h4" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="square"/>'
        f'<path d="M8.5 3h2.5c.6 0 1 .3 1 .8 0-.5.4-.8 1-.8h2.5M8.5 21h2.5c.6 0 1-.3 1-.8 0 .5.4.8 1 .8h2.5M12 4v16" '
        f'fill="none" stroke="{OUT}" stroke-width="1.1"/>')

    MOVE = svg(
        '<polygon points="12,1 16,5 13.3,5 13.3,10.7 19,10.7 19,8 23,12 19,16 19,13.3 13.3,13.3 13.3,19 16,19 12,23 '
        '8,19 10.7,19 10.7,13.3 5,13.3 5,16 1,12 5,8 5,10.7 10.7,10.7 10.7,5 8,5" '
        f'fill="{FILL}" stroke="{OUT}" stroke-width="1" stroke-linejoin="miter"/>')

    CROSS = svg(
        '<path d="M12 1v22M1 12h22" stroke="#ffffff" stroke-width="3"/>'
        f'<path d="M12 1v22M1 12h22" stroke="{OUT}" stroke-width="1"/>')

    NOT_ALLOWED = svg(
        '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#ffffff" stroke-width="5"/>'
        '<line x1="6" y1="18" x2="18" y2="6" stroke="#ffffff" stroke-width="5"/>'
        '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#c42b1c" stroke-width="2.6"/>'
        '<line x1="6" y1="18" x2="18" y2="6" stroke="#c42b1c" stroke-width="2.6"/>')

    HELP = svg(ARROW + '<text x="14.5" y="21" font-family="sans-serif" font-weight="bold" font-size="10" '
               f'fill="{FILL}" stroke="{OUT}" stroke-width="0.7">?</text>')

    # name -> (svg frames, hotspot in 24-unit coordinates, frame delay ms)
    CURSORS = {
        "default": ([svg(ARROW)], (1, 1), 0),
        "pointer": ([HAND], (8.9, 2), 0),
        "text": ([IBEAM], (12, 12), 0),
        "wait": ([busy_ring(i, 12) for i in range(12)], (12, 12), 60),
        "progress": ([busy_ring(i, 12, True) for i in range(12)], (1, 1), 60),
        "move": ([MOVE], (12, 12), 0),
        "crosshair": ([CROSS], (12, 12), 0),
        "not-allowed": ([NOT_ALLOWED], (12, 12), 0),
        "help": ([HELP], (1, 1), 0),
        "ew-resize": ([double_arrow(0)], (12, 12), 0),
        "ns-resize": ([double_arrow(90)], (12, 12), 0),
        "nwse-resize": ([double_arrow(45)], (12, 12), 0),
        "nesw-resize": ([double_arrow(-45)], (12, 12), 0),
    }
    if mac:
        # the hand, the I-beam and the crosshair are drawn alike on both: dark
        # lines on a white halo, a white glove
        light = cursors(False)
        for name in ("pointer", "text", "crosshair"):
            CURSORS[name] = light[name]
        # thicker white outlines, as the Mac draws them
        for name, (frames, hot, delay) in list(CURSORS.items()):
            CURSORS[name] = ([f.replace('stroke-width="1"', 'stroke-width="1.3"') for f in frames], hot, delay)
        CURSORS["wait"] = ([wheel(i, 12) for i in range(12)], (12, 12), 50)
        CURSORS["progress"] = ([svg(ARROW + wheel(i, 12, small=True, bare=True)) for i in range(12)], (1.5, 1), 50)
    return CURSORS


def wheel(frame, frames, small=False, bare=False):
    """The spinning colour wheel of a busy Mac, turned a step per frame."""
    cx, cy, r = (17, 17, 5.5) if small else (12, 12, 9.5)
    hues = ["#ff3b30", "#ff9500", "#ffcc00", "#34c759", "#30b0c7", "#007aff", "#5856d6", "#af52de"]
    turn = 360 * frame / frames
    parts = []
    n = len(hues)
    for i, col in enumerate(hues):
        a0 = math.radians(turn + 360 * i / n)
        a1 = math.radians(turn + 360 * (i + 1) / n + 0.6)
        x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
        x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
        parts.append(f'<path d="M{cx} {cy}L{x0:.2f} {y0:.2f}A{r} {r} 0 0 1 {x1:.2f} {y1:.2f}Z" fill="{col}"/>')
    body = (f'<circle cx="{cx}" cy="{cy}" r="{r + 0.9}" fill="#ffffff"/>' + "".join(parts)
            + f'<ellipse cx="{cx}" cy="{cy - r * 0.45}" rx="{r * 0.75}" ry="{r * 0.45}" fill="#ffffff" fill-opacity=".35"/>'
            + f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#00000040" stroke-width=".6"/>')
    return body if bare else svg(body)


ALIASES = {
    "default": ["left_ptr", "arrow", "top_left_arrow", "left_arrow", "context-menu", "center_ptr"],
    "pointer": ["hand1", "hand2", "pointing_hand", "openhand", "grab", "grabbing", "closedhand", "dnd-move", "dnd-copy", "dnd-link", "copy", "alias"],
    "text": ["xterm", "ibeam", "vertical-text"],
    "wait": ["watch"],
    "progress": ["left_ptr_watch", "half-busy"],
    "move": ["fleur", "all-scroll", "size_all"],
    "crosshair": ["cross", "tcross", "cell"],
    "not-allowed": ["no-drop", "circle", "crossed_circle", "forbidden", "dnd-none"],
    "help": ["question_arrow", "whats_this", "left_ptr_help"],
    "ew-resize": ["sb_h_double_arrow", "e-resize", "w-resize", "col-resize", "h_double_arrow", "size_hor", "right_side", "left_side", "split_h"],
    "ns-resize": ["sb_v_double_arrow", "n-resize", "s-resize", "row-resize", "v_double_arrow", "size_ver", "top_side", "bottom_side", "split_v"],
    "nwse-resize": ["bd_double_arrow", "nw-resize", "se-resize", "size_fdiag", "top_left_corner", "bottom_right_corner"],
    "nesw-resize": ["fd_double_arrow", "ne-resize", "sw-resize", "size_bdiag", "top_right_corner", "bottom_left_corner"],
}


def png_rgba(data):
    """Decode an 8-bit RGBA, non-interlaced PNG (what rsvg-convert writes)."""
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos, idat, w = 8, b"", 0
    while pos < len(data):
        length, ctype = struct.unpack(">I4s", data[pos:pos + 8])
        chunk = data[pos + 8:pos + 8 + length]
        if ctype == b"IHDR":
            w, h, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            assert depth == 8 and color == 6 and interlace == 0, "unexpected PNG format"
        elif ctype == b"IDAT":
            idat += chunk
        pos += 12 + length
    raw = zlib.decompress(idat)
    stride = w * 4
    out = bytearray()
    prev = bytearray(stride)
    i = 0
    for _ in range(h):
        f = raw[i]
        line = bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - 4] if x >= 4 else 0
            b = prev[x]
            c = prev[x - 4] if x >= 4 else 0
            if f == 1:
                line[x] = (line[x] + a) & 255
            elif f == 2:
                line[x] = (line[x] + b) & 255
            elif f == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        out += line
        prev = line
    return w, h, bytes(out)


def render(svg_text, size, tmp):
    src = os.path.join(tmp, "c.svg")
    dst = os.path.join(tmp, "c.png")
    with open(src, "w") as f:
        f.write(svg_text)
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", dst, src], check=True)
    with open(dst, "rb") as f:
        return png_rgba(f.read())


def xcursor(images):
    """images: list of (nominal, w, h, xhot, yhot, delay, rgba bytes)."""
    header = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(images))
    toc_size = 12 * len(images)
    pos = 16 + toc_size
    toc, chunks = b"", b""
    for nominal, w, h, xh, yh, delay, rgba in images:
        pixels = bytearray()
        for p in range(0, len(rgba), 4):
            r, g, b, a = rgba[p:p + 4]
            # premultiplied ARGB, little endian
            pixels += struct.pack("<I", (a << 24) | ((r * a // 255) << 16) | ((g * a // 255) << 8) | (b * a // 255))
        chunk = struct.pack("<IIIIIIIII", 36, 0xFFFD0002, nominal, 1, w, h, xh, yh, delay) + bytes(pixels)
        toc += struct.pack("<III", 0xFFFD0002, nominal, pos)
        chunks += chunk
        pos += len(chunk)
    return header + toc + chunks


def build(root_dir, name, comment, drawings):
    root = os.path.join(root_dir, name)
    cdir = os.path.join(root, "cursors")
    os.makedirs(cdir, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for cname, (frames, (hx, hy), delay) in drawings.items():
            images = []
            for size in SIZES:
                k = size / 24
                for fr in frames:
                    w, h, rgba = render(fr, size, tmp)
                    images.append((size, w, h, round(hx * k), round(hy * k), delay, rgba))
            data = xcursor(images)
            for n in [cname] + ALIASES.get(cname, []):
                with open(os.path.join(cdir, n), "wb") as f:
                    f.write(data)
    with open(os.path.join(root, "index.theme"), "w") as f:
        f.write(f"[Icon Theme]\nName={name}\nComment={comment}\nInherits=Adwaita\n")
    print("cursor theme ->", root)


def main():
    build(sys.argv[1], "undercover-cursors", "Windows 10 style cursors (undercover)", cursors(False))
    build(sys.argv[1], "undercover-mac-cursors", "macOS style cursors (undercover)", cursors(True))


main()
