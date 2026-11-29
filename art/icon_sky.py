"""Sky Guardians icon (option B): a glossy Poke Ball rising over a cloud bank with sun rays.
Run: python art/icon_sky.py -> art/out/icon_sky.png (512x512)"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import *  # noqa: E402,F403
from ball import make_ball  # noqa: E402

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)

# cloud palettes: far (warm), middle (cream), near (white with lilac shadow)
FAR = ((255, 238, 220, 255), (255, 196, 150, 255), (226, 140, 110, 255))
MID = ((255, 252, 244, 255), (255, 222, 196, 255), (214, 150, 150, 255))
NEAR = ((255, 255, 255, 255), (238, 232, 250, 255), (160, 142, 206, 255))


def background():
    img = gradient([(255, 140, 78, 255), (255, 190, 112, 255), (255, 226, 160, 255)], bands=8)
    rays = new()
    d = ImageDraw.Draw(rays)
    cx, cy = 32, 30
    for i in range(14):
        a0 = math.radians(i * 360 / 14)
        a1 = a0 + math.radians(360 / 28)
        d.polygon([(cx, cy), (cx + 90 * math.cos(a0), cy + 90 * math.sin(a0)), (cx + 90 * math.cos(a1), cy + 90 * math.sin(a1))],
                  fill=(255, 232, 160, 255))
    d.rectangle([0, 44, 63, 63], fill=(0, 0, 0, 0))
    img.alpha_composite(rays)
    for (x, y) in [(9, 10), (54, 9), (50, 24), (14, 22)]:
        sparkle(img, x, y, WHITE)
    return img


def build():
    img = background()
    # far clouds peeking beside the ball
    puffy_cloud(img, -6, 33, 22, 10, *FAR, seed=3)
    puffy_cloud(img, 46, 30, 24, 11, *FAR, seed=5)
    # the ball: drawn on a finer grid (4px cells) than the scenery (8px cells), so it keeps its detail
    big = img.resize((S * SCALE, S * SCALE), Image.NEAREST)
    ball = make_ball(R=27)
    ball = ball.resize((ball.width * 4, ball.height * 4), Image.NEAREST)
    bw, bh = ball.size
    big.alpha_composite(ball, (256 - bw // 2, 244 - bh // 2))
    # cloud bank in front of the ball, drawn on the 64 grid and scaled
    front = new()
    puffy_cloud(front, -10, 40, 40, 17, *MID, seed=7)
    puffy_cloud(front, 22, 42, 50, 16, *MID, seed=11)
    puffy_cloud(front, -6, 49, 38, 15, *NEAR, seed=13)
    puffy_cloud(front, 26, 51, 44, 14, *NEAR, seed=17)
    puffy_cloud(front, 8, 57, 56, 10, *NEAR, seed=19)
    big.alpha_composite(front.resize((S * SCALE, S * SCALE), Image.NEAREST))
    return rounded(big)


if __name__ == "__main__":
    icon = build()
    icon.save(os.path.join(OUT, "icon_sky.png"))
    print("wrote", os.path.join(OUT, "icon_sky.png"))
