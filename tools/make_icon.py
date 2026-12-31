"""Render the 1024x1024 opaque icon for Compile Errors: The Star Chart."""
import math
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "icon.png"

BG_TOP = (8, 14, 34)
BG_MID = (14, 25, 54)
BG_BOT = (6, 10, 26)
PANEL = (20, 31, 58)
PANEL_HI = (29, 43, 77)
GOLD = (255, 209, 102)
GOLD_HI = (255, 240, 191)
BRASS = (184, 138, 74)
LINE = (60, 82, 124)
CELL = (18, 33, 58)
TINTS = [(42, 77, 110), (39, 84, 90), (74, 60, 104), (100, 82, 47), (45, 90, 115)]


def gradient(size, top, mid, bottom):
    w, h = size
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        d.line([(0, y), (w, y)], fill=c)
    return img


def star_poly(cx, cy, outer, inner, points=5):
    pts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def draw_star(layer, cx, cy, outer, color, glow=True):
    d = ImageDraw.Draw(layer)
    if glow:
        halo = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        hd = ImageDraw.Draw(halo)
        hd.ellipse((cx - outer * 1.55, cy - outer * 1.55, cx + outer * 1.55, cy + outer * 1.55), fill=color + (90,))
        halo = halo.filter(ImageFilter.GaussianBlur(outer * 0.55))
        layer.alpha_composite(halo)
        d = ImageDraw.Draw(layer)
    d.polygon(star_poly(cx, cy, outer, outer * 0.43), fill=color + (255,))
    d.ellipse((cx - outer * 0.20, cy - outer * 0.20, cx + outer * 0.20, cy + outer * 0.20), fill=GOLD_HI + (255,))


def main():
    s = 1024
    base = gradient((s, s), BG_TOP, BG_MID, BG_BOT).convert("RGBA")
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((90, 90, 934, 934), fill=(255, 209, 102, 28))
    gd.ellipse((230, 230, 794, 794), fill=(110, 231, 216, 18))
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    base.alpha_composite(glow)

    d = ImageDraw.Draw(base)
    # Night sky map rings.
    for r, w in ((470, 5), (410, 3), (350, 2)):
        d.ellipse((512 - r, 512 - r, 512 + r, 512 + r), outline=(60, 82, 124, 110), width=w)
    # Scattered tiny stars on the outer border.
    dots = [(118, 200), (178, 118), (846, 128), (910, 228), (122, 812), (188, 902), (850, 892), (908, 790),
            (512, 92), (512, 936), (94, 512), (930, 512)]
    for i, (x, y) in enumerate(dots):
        rr = 5 if i % 3 else 7
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(255, 240, 191, 190))

    # Rounded panel frame.
    m = 112
    d.rounded_rectangle((m, m, s - m, s - m), radius=96, fill=PANEL + (255,), outline=BRASS + (255,), width=16)
    d.rounded_rectangle((m + 22, m + 22, s - m - 22, s - m - 22), radius=78, fill=(11, 19, 41, 255), outline=GOLD + (210,), width=5)

    # 5 x 5 star chart board.
    n = 5
    cell = 132
    gap = 12
    grid = n * cell + (n - 1) * gap
    gx = (s - grid) // 2
    gy = (s - grid) // 2
    regions = [
        [0, 0, 1, 1, 1],
        [0, 2, 2, 1, 3],
        [0, 2, 4, 4, 3],
        [2, 2, 4, 3, 3],
        [4, 4, 4, 3, 3],
    ]
    for r in range(n):
        for c in range(n):
            x = gx + c * (cell + gap)
            y = gy + r * (cell + gap)
            tint = TINTS[regions[r][c] % len(TINTS)]
            fill = tuple(int(CELL[i] * 0.55 + tint[i] * 0.62) for i in range(3))
            d.rounded_rectangle((x, y, x + cell, y + cell), radius=16, fill=fill + (255,), outline=LINE + (190,), width=3)
    # Heavy region boundaries.
    for r in range(n):
        for c in range(n):
            cur = regions[r][c]
            x = gx + c * (cell + gap)
            y = gy + r * (cell + gap)
            col = (6, 10, 24, 255)
            if r == 0 or regions[r - 1][c] != cur:
                d.line((x, y, x + cell, y), fill=col, width=10)
            if r == n - 1 or regions[r + 1][c] != cur:
                d.line((x, y + cell, x + cell, y + cell), fill=col, width=10)
            if c == 0 or regions[r][c - 1] != cur:
                d.line((x, y, x, y + cell), fill=col, width=10)
            if c == n - 1 or regions[r][c + 1] != cur:
                d.line((x + cell, y, x + cell, y + cell), fill=col, width=10)
    # Five non-touching gold stars, one per row, column and region.
    stars = [(0, 0), (1, 2), (2, 4), (3, 1), (4, 3)]
    for r, c in stars:
        cx = gx + c * (cell + gap) + cell / 2.0
        cy = gy + r * (cell + gap) + cell / 2.0
        draw_star(base, cx, cy, 37, GOLD)

    # Gold frame accent at the bottom edge of the board.
    d.rounded_rectangle((m + 56, s - m - 44, s - m - 56, s - m - 30), radius=7, fill=BRASS + (255,))

    img = base.convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    print("WROTE", OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
