#!/usr/bin/env python3
"""Make a hyprforge theme from a wallpaper.

    wallpaper-theme.py <image> [output.json]

Writes Themes/Wallpaper.json by default. That's all it does: the look menu and the
wallpaper picker decide when to run it, and the theme loader applies the result.

The image is shrunk and read with ImageMagick, then every colour is worked out in
OKLCH, where lightness matches what the eye sees. Hue comes from the wallpaper;
lightness and colourfulness are fixed, so every wallpaper gives a dark theme with the
same readable contrast as the hand-made ones.
  accent    the wallpaper's strongest colour
  accent2   the next distinct colour, or a neighbour of the accent if there's only one
  bg..fg    dark greys tinted towards the accent
  terminal  the usual 16 ANSI colours, nudged slightly towards the accent
  bar       Waybar's modules: a shade picked to stand apart from the wallpaper's top
            and bottom edges (where the bar sits), outlined in the accent
Only needs Python's standard library and ImageMagick.
"""

import json
import math
import os
import shutil
import subprocess
import sys

# --- the look: lightness (L, 0-1) and colourfulness (C) for each role -------------
SURFACES = {"bg": (0.16, 0.020), "surface": (0.20, 0.024), "overlay": (0.27, 0.030),
            "muted": (0.66, 0.035), "fg": (0.93, 0.015)}
ACCENT_L, ACCENT2_L = 0.74, 0.80
ACCENT_C = (0.07, 0.17)                 # the wallpaper decides within this range
VIVID = 0.08                            # colourfulness that counts as "vivid"
VIVID_SHARE = 0.005                     # this much vivid (0.5%) and only vivid pixels pick the accent
MONO_SHARE = 0.001                      # less than this much colour at all: a neutral grey theme
MONO = {"accent": (0.84, 0.012), "accent2": (0.70, 0.010)}
STATUS = {"success": 145, "warning": 80, "error": 25}   # hues, so green stays green
STATUS_LC = (0.76, 0.14)
ANSI_HUES = [25, 145, 90, 255, 330, 200]                 # red green yellow blue magenta cyan
ANSI_LC, ANSI_BRIGHT_LC = (0.70, 0.13), (0.80, 0.11)
HARMONY = 0.15                          # how far other hues lean towards the accent
BAR_L = (0.18, 0.34)                    # the bar's lightness is picked within this range
BAR_C = 0.035
EDGE_ROWS = 7                           # of 96: the strip at the top and bottom the bar covers
HYPRLAND = {"rounding": 8, "gaps_in": 4, "gaps_out": 8, "border_size": 2}
OPACITY = 0.94


# --- colour maths: sRGB <-> OKLab (Björn Ottosson) ----------------------------------
def to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def from_linear(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_oklch(r, g, b):
    r, g, b = (to_linear(v / 255) for v in (r, g, b))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360


def oklch_to_rgb(L, C, h):
    a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


def hexcol(L, C, h):
    """OKLCH to #rrggbb, lowering the colourfulness until it fits in sRGB."""
    for _ in range(40):
        rgb = oklch_to_rgb(L, C, h)
        if all(-1e-4 <= v <= 1 + 1e-4 for v in rgb):
            break
        C *= 0.92
    return "#" + "".join("%02x" % round(255 * min(1, max(0, from_linear(min(1, max(0, v)))))) for v in rgb)


def hue_dist(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)


def lean(h, towards, amount=HARMONY):
    """Move hue h a little towards another hue, the short way round."""
    d = ((towards - h + 180) % 360) - 180
    return (h + d * amount) % 360


# --- reading the wallpaper ---------------------------------------------------------
def pixels(path):
    magick = shutil.which("magick") or shutil.which("convert")
    if not magick:
        sys.exit("wallpaper-theme: ImageMagick isn't installed (sudo pacman -S imagemagick)")
    # [0] = first frame, so GIFs and multi-page files work too
    out = subprocess.run([magick, path + "[0]", "-resize", "96x96!", "-depth", "8", "rgb:-"],
                         capture_output=True)
    if out.returncode != 0 or not out.stdout:
        sys.exit("wallpaper-theme: couldn't read %s: %s" % (path, out.stderr.decode().strip()))
    d = out.stdout
    return [rgb_to_oklch(d[i], d[i + 1], d[i + 2]) for i in range(0, len(d) - 2, 3)]


def edge_lightness(px):
    """Average lightness of the top and bottom strips, where the bar sits."""
    def strip(rows):
        vals = [px[r * 96 + x][0] for r in rows for x in range(96)]
        return sum(vals) / len(vals)
    return strip(range(EDGE_ROWS)), strip(range(96 - EDGE_ROWS, 96))


def bar_lightness(edges):
    """The bar shade that stands furthest from both edges, preferring darker ones."""
    steps = [BAR_L[0] + i * 0.01 for i in range(int(round((BAR_L[1] - BAR_L[0]) / 0.01)) + 1)]
    return max(steps, key=lambda L: (round(min(abs(L - e) for e in edges), 2), -L))


def pick_hues(px):
    """Return (accent hue, accent chroma, second hue or None), or None for a
    black-and-white wallpaper."""
    n = len(px)
    if sum(C > 0.05 for _, C, _ in px) < MONO_SHARE * n:
        return None
    # A few vivid pixels (red flowers on a grey cloth) beat a large dull area,
    # so when there are enough of them, only they get a say.
    vivid = sum(C >= VIVID for _, C, _ in px) >= VIVID_SHARE * n
    floor = VIVID if vivid else 0.02
    pool = [(L, C, h) for L, C, h in px if C >= floor]

    bins = [0.0] * 36                   # 10° each
    for L, C, h in pool:
        # mid-light pixels count most; near-black and near-white count least
        bins[int(h // 10) % 36] += C * max(0.1, 1 - abs(L - 0.6) * 1.2)
    smooth = [bins[i - 1] * 0.5 + bins[i] + bins[(i + 1) % 36] * 0.5 for i in range(36)]

    top = max(range(36), key=lambda i: smooth[i])
    near = [(L, C, h) for L, C, h in pool if hue_dist(h, top * 10 + 5) <= 20]
    # circular mean of the winning hue, weighted by colourfulness
    x = sum(C * math.cos(math.radians(h)) for _, C, h in near)
    y = sum(C * math.sin(math.radians(h)) for _, C, h in near)
    hue = math.degrees(math.atan2(y, x)) % 360
    chromas = sorted(C for _, C, _ in near)
    strong = chromas[int(len(chromas) * 0.75)] if chromas else 0
    chroma = min(ACCENT_C[1], max(ACCENT_C[0], strong * 1.1))

    second = None
    for i in sorted(range(36), key=lambda i: -smooth[i]):
        if hue_dist(i * 10 + 5, hue) >= 45 and smooth[i] >= 0.2 * smooth[top]:
            second = i * 10 + 5.0
            break
    return hue, chroma, second


# --- building the theme ------------------------------------------------------------
def theme(path):
    px = pixels(path)
    picked = pick_hues(px)
    if picked is None:                      # black and white: greys, with a near-white accent
        hue, tint, harmony = 250.0, 0.15, 0.0
        colors = {k: hexcol(L, C * tint, hue) for k, (L, C) in SURFACES.items()}
        for k, (L, C) in MONO.items():
            colors[k] = hexcol(L, C, hue)
    else:
        hue, chroma, second = picked
        # with a single colour, accent2 is a gentle neighbour (warmer for cool hues and back)
        hue2 = second if second is not None else (hue + (35 if hue < 180 else -35)) % 360
        tint = min(1.0, chroma / ACCENT_C[1])   # greyer wallpapers get greyer surfaces
        harmony = HARMONY
        colors = {k: hexcol(L, C * tint, hue) for k, (L, C) in SURFACES.items()}
        colors["accent"] = hexcol(ACCENT_L, chroma, hue)
        colors["accent2"] = hexcol(ACCENT2_L, max(ACCENT_C[0], chroma * 0.85), hue2)
    for name, h in STATUS.items():
        colors[name] = hexcol(STATUS_LC[0], STATUS_LC[1], lean(h, hue, harmony))
    colors["bar"] = hexcol(bar_lightness(edge_lightness(px)), BAR_C * tint, hue)
    colors["bar_border"] = colors["accent"]
    colors["tray"] = colors["bar"]

    base = [hexcol(L, C, lean(h, hue, harmony)) for h in ANSI_HUES for L, C in [ANSI_LC]]
    bright = [hexcol(L, C, lean(h, hue, harmony)) for h in ANSI_HUES for L, C in [ANSI_BRIGHT_LC]]
    terminal = ([hexcol(0.25, 0.02 * tint, hue)] + base + [hexcol(0.84, 0.012, hue)]
                + [hexcol(0.46, 0.025 * tint, hue)] + bright + [hexcol(0.97, 0.008, hue)])

    return {
        "_generated": "by scripts/wallpaper-theme.py from %s. Changes are overwritten."
                      % os.path.basename(path),
        "colors": colors,
        "hyprland": dict(HYPRLAND),
        "terminal": terminal,
        "ghostty": {"opacity": OPACITY},
    }


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__.strip().splitlines()[2])
    image = os.path.expanduser(sys.argv[1])
    if not os.path.isfile(image):
        sys.exit("wallpaper-theme: no such file: " + image)
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser(
        "~/.config/hypr/Themes/Wallpaper.json")

    text = json.dumps(theme(image), indent=2) + "\n"
    try:
        with open(out) as f:
            if f.read() == text:
                return                  # same wallpaper, nothing to do
    except OSError:
        pass
    # write then rename, so the loader never sees a half-written file
    tmp = out + ".tmp"
    with open(tmp, "w") as f:
        f.write(text)
    os.replace(tmp, out)


if __name__ == "__main__":
    main()
