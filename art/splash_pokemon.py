"""Sky Guardians splash with the POKEMON wordmark, SKY GUARDIANS below it and Dragonite, Charizard and
Pidgeot flying around. The sprites are the game's own PMD sheets (assets/pokemon/*/pmd), scaled with nearest
neighbour so they stay crisp pixel art.
Run: python art/splash_pokemon.py  ->  art/out/splash_pokemon.png (1024x1024)"""
import json
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(__file__)
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)
import logo  # noqa: E402
import pixel  # noqa: E402

OUT = os.path.join(HERE, "out")
N = 1024

YELLOW = [(255, 236, 90, 255), (255, 206, 20, 255), (246, 166, 0, 255)]
WHITE_FILL = [(255, 255, 255, 255), (255, 255, 255, 255), (226, 242, 255, 255)]
BLUE_RIM = (52, 100, 190, 255)
LIGHT_BLUE = (92, 176, 240, 255)


def sprite(species, anim, direction, frame=0, scale=6, flip=False):
    """One frame of a PMD sheet, trimmed and scaled up."""
    base = os.path.join(ROOT, "assets", "pokemon", species, "pmd")
    meta = json.load(open(os.path.join(base, "anims.json"), encoding="utf-8"))[anim]
    sheet = Image.open(os.path.join(base, meta["file"])).convert("RGBA")
    w, h = meta["w"], meta["h"]
    fr = sheet.crop((frame * w, direction * h, (frame + 1) * w, (direction + 1) * h))
    fr = fr.crop(fr.getbbox())
    if flip:
        fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
    return fr.resize((fr.width * scale, fr.height * scale), Image.NEAREST)


def place(canvas, spr, cx, cy, shadow=True):
    if shadow:
        mask = spr.getchannel("A")
        sh = Image.new("RGBA", canvas.size, (20, 40, 110, 255))
        big = Image.new("L", canvas.size, 0)
        big.paste(mask, (cx - spr.width // 2 + 10, cy - spr.height // 2 + 16))
        sh.putalpha(big.filter(ImageFilter.GaussianBlur(8)).point(lambda v: int(v * 0.35)))
        canvas.alpha_composite(sh)
    canvas.alpha_composite(spr, (cx - spr.width // 2, cy - spr.height // 2))


def streaks(canvas, x, y, length, direction, rnd):
    """Short white wind lines trailing behind a flyer (direction = +1 flies right, so lines go left)."""
    d = ImageDraw.Draw(canvas)
    for i in range(4):
        yy = y + rnd.randint(-70, 70)
        ln = length * rnd.uniform(0.5, 1.0)
        x0 = x - direction * rnd.randint(40, 90)
        d.rounded_rectangle([x0 - direction * ln if direction > 0 else x0, yy, x0 if direction > 0 else x0 + ln, yy + 6],
                            radius=3, fill=(255, 255, 255, 170))


def background():
    img = pixel.gradient([(40, 104, 220, 255), (84, 160, 240, 255), (156, 210, 250, 255), (222, 240, 255, 255)], bands=20, size=256)
    # soft pixel clouds drawn on the 256 grid and scaled up
    far = ((255, 255, 255, 255), (232, 244, 255, 255), (178, 208, 240, 255))
    near = ((255, 255, 255, 255), (240, 246, 255, 255), (168, 192, 236, 255))
    for x, y, w, h, sd in [(6, 24, 70, 22, 1), (150, 36, 80, 24, 2), (96, 96, 60, 18, 3), (186, 112, 66, 20, 4)]:
        pixel.puffy_cloud(img, x, y, w, h, *far, seed=sd, unit=1)
    big = img.resize((N, N), Image.NEAREST)
    return big, near


def front_clouds(canvas, near):
    layer = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    for x, y, w, h, sd in [(-20, 218, 110, 34, 11), (70, 224, 120, 32, 12), (170, 216, 110, 36, 13), (20, 238, 150, 26, 14), (140, 240, 130, 24, 15)]:
        pixel.puffy_cloud(layer, x, y, w, h, *near, seed=sd, unit=1)
    canvas.alpha_composite(layer.resize((N, N), Image.NEAREST))


def build():
    rnd = random.Random(5)
    img, near = background()
    # Pidgeot in the background: small, high and far, so it reads as distance
    place(img, sprite("pidgeot", "Charge", 2, scale=3), 120, 560, shadow=False)
    place(img, sprite("pidgeot", "Charge", 6, scale=5), 520, 760)
    # the lettering sits in front of the far birds
    text = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    logo.lettering(text, "POKÉMON", 176, (512, 215), 4, YELLOW, outline=logo.NAVY, rim=BLUE_RIM, outer=17, rim_w=11)
    logo.lettering(text, "SKY GUARDIANS", 98, (512, 392), 2, WHITE_FILL, outline=LIGHT_BLUE, rim=(214, 238, 255, 255), outer=15, rim_w=7)
    img.alpha_composite(text)
    # the two big flyers at the sides
    streaks(img, 190, 700, 110, +1, rnd)
    place(img, sprite("dragonite", "Special0", 6, scale=7, flip=True), 215, 690)
    streaks(img, 830, 650, 110, -1, rnd)
    place(img, sprite("charizard", "Charge", 6, scale=6), 820, 640)
    front_clouds(img, near)
    return img


if __name__ == "__main__":
    out = build()
    out.convert("RGB").save(os.path.join(OUT, "splash_pokemon.png"))
    print("wrote splash_pokemon.png")
