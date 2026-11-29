"""Sky Guardians icon options.
Run: python art/icon_options.py  ->  art/out/icon_a.png, icon_b.png, icon_c.png and contact_sheet.png"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)


def option_a():
    """Winged ball: a Poke Ball with white wings, floating over a day sky with clouds."""
    img = gradient([(40, 96, 200, 255), (86, 160, 236, 255), (170, 214, 250, 255)], bands=8)
    for (x, y) in [(10, 9), (52, 14), (46, 6), (14, 24)]:
        sparkle(img, x, y, (230, 244, 255, 255))
    cloud(img, -6, 48, 30, 11)
    cloud(img, 34, 51, 34, 10)
    cloud(img, 12, 54, 40, 10)
    feather_wing(img, 21, 33, side=-1)
    feather_wing(img, 43, 33, side=+1)
    ball = new()
    pokeball(ball, 32, 32, 12.5)
    img.alpha_composite(ball)
    return img


def option_b():
    """Sunburst: Poke Ball rising out of a cloud bank, sun rays behind it."""
    img = gradient([(255, 150, 80, 255), (255, 200, 120, 255), (255, 232, 170, 255)], bands=8)
    cx, cy = 32, 36
    rays = new()
    d = ImageDraw.Draw(rays)
    for i in range(14):
        a0 = math.radians(i * 360 / 14)
        a1 = a0 + math.radians(360 / 28)
        pts = [(cx, cy), (cx + 90 * math.cos(a0), cy + 90 * math.sin(a0)), (cx + 90 * math.cos(a1), cy + 90 * math.sin(a1))]
        d.polygon(pts, fill=(255, 232, 160, 255))
    d.rectangle([0, 44, 63, 63], fill=(0, 0, 0, 0))   # keep the rays above the cloud bank
    img.alpha_composite(rays)
    ball = new()
    pokeball(ball, 32, 30, 14)
    img.alpha_composite(ball)
    cloud(img, -8, 44, 36, 14)
    cloud(img, 28, 46, 44, 14)
    cloud(img, 4, 53, 56, 11)
    for (x, y) in [(9, 10), (54, 9), (50, 24)]:
        sparkle(img, x, y, WHITE)
    return img


def option_c():
    """Wind ring: Poke Ball in a swirl of wind with a gull crossing, dusk sky."""
    img = gradient([(34, 36, 96, 255), (112, 78, 160, 255), (240, 130, 120, 255), (255, 196, 140, 255)], bands=9)
    d = ImageDraw.Draw(img)
    for (x, y) in [(8, 8), (56, 6), (50, 18), (16, 16), (38, 4)]:
        px(img, x, y, (255, 245, 220, 255))
    cx, cy = 32, 32
    for rad, a0, a1, wd in [(23, 190, 340, 2), (23, 10, 160, 2), (28, 230, 330, 1), (28, 50, 150, 1)]:
        pts = [(cx + rad * math.cos(math.radians(a)), cy + rad * math.sin(math.radians(a))) for a in range(a0, a1, 3)]
        d.line(pts, fill=(255, 255, 255, 255), width=wd)
    ball = new()
    pokeball(ball, 32, 32, 12.5)
    img.alpha_composite(ball)
    gull = new()
    for x0, y0, big in [(44, 9, True), (53, 15, False)]:
        rows = ["XXX...XXX", "..XX.XX..", "....X...."] if big else ["XX...XX", "..XXX.."]
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch == "X":
                    px(gull, x0 + dx, y0 + dy, INK)
    img.alpha_composite(gull)
    cloud(img, -8, 53, 40, 11, top=(255, 214, 200, 255), under=(210, 150, 160, 255))
    cloud(img, 34, 55, 38, 9, top=(255, 214, 200, 255), under=(210, 150, 160, 255))
    return img


if __name__ == "__main__":
    sheet = Image.new("RGBA", (3 * 512 + 4 * 24, 512 + 48), (30, 30, 36, 255))
    for i, (name, fn) in enumerate([("a", option_a), ("b", option_b), ("c", option_c)]):
        icon = finish(fn())
        icon.save(os.path.join(OUT, f"icon_{name}.png"))
        sheet.alpha_composite(icon, (24 + i * (512 + 24), 24))
    sheet.save(os.path.join(OUT, "contact_sheet.png"))
    print("wrote", OUT)
