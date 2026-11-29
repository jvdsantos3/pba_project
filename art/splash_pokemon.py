"""Sky Guardians splash: POKEMON wordmark and SKY GUARDIANS centred, a sunset sky full of clouds and a flock
of flying Pokemon around them. The sprites are the game's own PMD sheets (assets/pokemon/*/pmd), scaled with
nearest neighbour so they stay crisp pixel art.
Run: python art/splash_pokemon.py  ->  art/out/splash_pokemon.png (1024x1024)"""
import json
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(__file__)
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)
import logo  # noqa: E402
import pixel  # noqa: E402

OUT = os.path.join(HERE, "out")
N = 1024
G = 256            # background grid; one cell = 4px at 1024

YELLOW = [(255, 236, 90, 255), (255, 206, 20, 255), (246, 166, 0, 255)]
WHITE_FILL = [(255, 255, 255, 255), (255, 255, 255, 255), (226, 242, 255, 255)]
BLUE_RIM = (52, 100, 190, 255)
LIGHT_BLUE = (92, 176, 240, 255)

# sunset palettes for the clouds: far (lilac), middle (peach), near (cream with violet shadow)
FAR = ((255, 214, 222, 255), (226, 150, 190, 255), (160, 98, 160, 255))
MID = ((255, 238, 214, 255), (255, 190, 150, 255), (214, 120, 140, 255))
NEAR = ((255, 250, 240, 255), (255, 222, 200, 255), (176, 126, 176, 255))
HAZE = (236, 150, 150)       # far flyers fade towards this colour


def sprite(species, anim, direction, frame=0, scale=6, flip=False, haze=0.0):
    """One frame of a PMD sheet, trimmed, scaled up and optionally faded into the sky."""
    base = os.path.join(ROOT, "assets", "pokemon", species, "pmd")
    meta = json.load(open(os.path.join(base, "anims.json"), encoding="utf-8"))[anim]
    sheet = Image.open(os.path.join(base, meta["file"])).convert("RGBA")
    w, h = meta["w"], meta["h"]
    fr = sheet.crop((frame * w, direction * h, (frame + 1) * w, (direction + 1) * h))
    fr = fr.crop(fr.getbbox())
    if flip:
        fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
    fr = fr.resize((fr.width * scale, fr.height * scale), Image.NEAREST)
    if haze:
        r, g, b, a = fr.split()
        tint = Image.new("RGB", fr.size, HAZE)
        rgb = Image.blend(Image.merge("RGB", (r, g, b)), tint, haze)
        fr = Image.merge("RGBA", (*rgb.split(), a))
    return fr


def place(canvas, spr, cx, cy, shadow=True):
    if shadow:
        big = Image.new("L", canvas.size, 0)
        big.paste(spr.getchannel("A"), (cx - spr.width // 2 + 10, cy - spr.height // 2 + 16))
        sh = Image.new("RGBA", canvas.size, (70, 30, 90, 255))
        sh.putalpha(big.filter(ImageFilter.GaussianBlur(8)).point(lambda v: int(v * 0.30)))
        canvas.alpha_composite(sh)
    canvas.alpha_composite(spr, (cx - spr.width // 2, cy - spr.height // 2))


def streaks(canvas, x, y, length, direction, rnd, n=4):
    """White wind lines trailing behind a flyer (direction = +1 flies right, so the lines sit on its left)."""
    d = ImageDraw.Draw(canvas)
    for _ in range(n):
        yy = y + rnd.randint(-60, 60)
        ln = length * rnd.uniform(0.5, 1.0)
        x0 = x - direction * rnd.randint(30, 80)
        xa, xb = (x0 - ln, x0) if direction > 0 else (x0, x0 + ln)
        d.rounded_rectangle([xa, yy, xb, yy + 5], radius=2, fill=(255, 245, 235, 150))


def sunset():
    """Banded sunset on the 256 grid: violet top, magenta, orange and a pale gold horizon, with a low sun."""
    img = pixel.gradient([(38, 30, 96, 255), (92, 58, 150, 255), (170, 82, 160, 255), (240, 120, 130, 255),
                          (255, 170, 96, 255), (255, 214, 140, 255)], bands=28, size=G)
    d = ImageDraw.Draw(img)
    # sun with a pixel halo
    sx, sy = G // 2, 168
    for r, col in [(46, (255, 190, 120, 255)), (36, (255, 208, 134, 255)), (27, (255, 228, 160, 255)), (20, (255, 244, 200, 255))]:
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=col)
    rnd = random.Random(2)
    for _ in range(46):                                   # a few stars in the dark band
        x, y = rnd.randint(2, G - 3), rnd.randint(2, 62)
        d.point((x, y), fill=(255, 244, 220, 255))
    return img


def cloud_bank(img, spots, palette, seed0):
    for i, (x, y, w, h) in enumerate(spots):
        pixel.puffy_cloud(img, x, y, w, h, *palette, seed=seed0 + i, unit=1)


def build():
    rnd = random.Random(5)
    grid = sunset()
    # clouds behind the flyers: far lilac banks high up, peach banks across the sun
    cloud_bank(grid, [(-12, 36, 80, 22), (176, 44, 90, 24), (84, 22, 70, 18)], FAR, 1)
    cloud_bank(grid, [(-18, 140, 96, 28), (182, 150, 100, 30), (70, 176, 120, 26)], MID, 20)
    img = grid.resize((N, N), Image.NEAREST)

    # distant flock, faded into the haze
    far = [("spearow", "Hover", 6, 3, 140, 330, False), ("spearow", "Hover", 6, 3, 190, 352, False), ("pidgeotto", "Fly", 2, 3, 862, 318, False),
           ("pidgeotto", "Fly", 2, 3, 912, 346, False), ("golbat", "Hover", 6, 3, 300, 262, False), ("butterfree", "Fly", 2, 3, 720, 262, False),
           ("fearow", "Hover", 2, 3, 60, 700, False), ("spearow", "Hover", 2, 3, 965, 705, False), ("golbat", "Hover", 2, 3, 700, 700, False)]
    for sp, an, dr, sc, x, y, fl in far:
        place(img, sprite(sp, an, dr, scale=sc, flip=fl, haze=0.45), x, y, shadow=False)

    # the lettering, centred in the middle of the canvas
    text = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    logo.lettering(text, "POKÉMON", 176, (512, 440), 4, YELLOW, outline=logo.NAVY, rim=BLUE_RIM, outer=17, rim_w=11)
    logo.lettering(text, "SKY GUARDIANS", 98, (512, 620), 2, WHITE_FILL, outline=LIGHT_BLUE, rim=(214, 238, 255, 255), outer=15, rim_w=7)
    img.alpha_composite(text)

    # the big flyers around the title: legendary birds above, Dragonite and Charizard below, Pidgeot between
    streaks(img, 230, 170, 120, +1, rnd)
    place(img, sprite("moltres", "Hover", 2, scale=5), 230, 170)
    streaks(img, 800, 140, 120, -1, rnd)
    place(img, sprite("zapdos", "Charge", 6, scale=5), 790, 150)
    place(img, sprite("articuno", "Charge", 2, scale=4), 520, 120)
    streaks(img, 215, 790, 120, +1, rnd)
    place(img, sprite("dragonite", "Special0", 6, scale=6, flip=True), 225, 795)
    streaks(img, 840, 780, 120, -1, rnd)
    place(img, sprite("charizard", "Charge", 6, scale=6), 830, 780)
    place(img, sprite("pidgeot", "Charge", 6, scale=5), 520, 850)
    place(img, sprite("aerodactyl", "Hover", 2, scale=4), 440, 725)
    place(img, sprite("dragonair", "Charge", 6, scale=4), 512, 268)

    # near clouds in front of everything at the bottom edge
    front = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    cloud_bank(front, [(-20, 226, 110, 34), (70, 232, 120, 30), (170, 224, 110, 36), (20, 240, 150, 26), (140, 242, 130, 24)], NEAR, 40)
    img.alpha_composite(front.resize((N, N), Image.NEAREST))
    return img


def banded_gradient(w, h, stops, bands):
    """Vertical gradient quantised into flat bands, on a w x h grid."""
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = min(int(y / h * bands) / max(bands - 1, 1), 1.0)
        seg = min(int(t * (len(stops) - 1)), len(stops) - 2)
        d.line([(0, y), (w, y)], fill=logo.lerp(stops[seg], stops[seg + 1], t * (len(stops) - 1) - seg))
    return img


def build_wide():
    """The same splash in 16:9 (1920x1080), for the engine boot screen of a 1280x720 window."""
    W, H, C = 1920, 1080, 4
    gw, gh = W // C, H // C
    rnd = random.Random(9)
    grid = banded_gradient(gw, gh, [(38, 30, 96, 255), (92, 58, 150, 255), (170, 82, 160, 255), (240, 120, 130, 255),
                                    (255, 170, 96, 255), (255, 214, 140, 255)], 32)
    d = ImageDraw.Draw(grid)
    sx, sy = gw // 2, 190
    for r, col in [(60, (255, 190, 120, 255)), (47, (255, 208, 134, 255)), (36, (255, 228, 160, 255)), (27, (255, 244, 200, 255))]:
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=col)
    for _ in range(90):
        d.point((rnd.randint(2, gw - 3), rnd.randint(2, 70)), fill=(255, 244, 220, 255))
    cloud_bank(grid, [(-20, 40, 130, 30), (140, 30, 110, 26), (330, 52, 140, 32), (210, 14, 100, 22), (420, 30, 90, 24)], FAR, 1)
    cloud_bank(grid, [(-30, 150, 160, 36), (300, 168, 170, 38), (120, 196, 190, 34), (400, 150, 120, 30)], MID, 20)
    img = grid.resize((W, H), Image.NEAREST)

    far = [("spearow", "Hover", 6, 4, 120, 330, False), ("spearow", "Hover", 6, 4, 190, 358, False), ("pidgeotto", "Fly", 2, 4, 1760, 330, False),
           ("pidgeotto", "Fly", 2, 4, 1830, 362, False), ("golbat", "Hover", 6, 4, 600, 300, False), ("butterfree", "Fly", 2, 4, 1330, 290, False),
           ("fearow", "Hover", 2, 4, 110, 780, False), ("spearow", "Hover", 2, 4, 1810, 790, False), ("golbat", "Hover", 2, 4, 1380, 790, False),
           ("pidgeotto", "Fly", 6, 4, 560, 800, False)]
    for sp, an, dr, sc, x, y, fl in far:
        place(img, sprite(sp, an, dr, scale=sc, flip=fl, haze=0.45), x, y, shadow=False)

    text = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    logo.lettering(text, "POKÉMON", 250, (960, 450), 6, YELLOW, outline=logo.NAVY, rim=BLUE_RIM, outer=24, rim_w=15)
    logo.lettering(text, "SKY GUARDIANS", 138, (960, 690), 3, WHITE_FILL, outline=LIGHT_BLUE, rim=(214, 238, 255, 255), outer=21, rim_w=10)
    img.alpha_composite(text)

    streaks(img, 420, 190, 170, +1, rnd)
    place(img, sprite("moltres", "Hover", 2, scale=8), 420, 190)
    streaks(img, 1500, 170, 170, -1, rnd)
    place(img, sprite("zapdos", "Charge", 6, scale=8), 1500, 180)
    place(img, sprite("articuno", "Charge", 2, scale=6), 960, 130)
    place(img, sprite("dragonair", "Charge", 6, scale=5), 1190, 250)
    streaks(img, 480, 900, 170, +1, rnd)
    place(img, sprite("dragonite", "Special0", 6, scale=9, flip=True), 480, 905)
    streaks(img, 1450, 890, 170, -1, rnd)
    place(img, sprite("charizard", "Charge", 6, scale=9), 1450, 880)
    place(img, sprite("pidgeot", "Charge", 6, scale=7), 960, 950)
    place(img, sprite("aerodactyl", "Hover", 2, scale=6), 130, 540)
    place(img, sprite("fearow", "Hover", 6, scale=6), 1800, 560)

    front = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    cloud_bank(front, [(-30, 250, 150, 40), (90, 258, 160, 34), (230, 252, 170, 40), (370, 256, 150, 36), (440, 250, 120, 40), (30, 262, 200, 26), (270, 264, 220, 24)], NEAR, 40)
    img.alpha_composite(front.resize((W, H), Image.NEAREST))
    return img


if __name__ == "__main__":
    build().convert("RGB").save(os.path.join(OUT, "splash_pokemon.png"))
    build_wide().convert("RGB").save(os.path.join(OUT, "splash_wide.png"))
    print("wrote splash_pokemon.png and splash_wide.png")
