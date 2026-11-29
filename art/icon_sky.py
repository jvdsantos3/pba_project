"""Sky Guardians icon (option B): a bold Poke Ball rising over a cloud bank with sun rays.
Drawn on a 256x256 grid (2px cells) so round shapes stay round.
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
K = S // 64          # every coordinate below was designed on a 64 grid

# cloud palettes: far (warm), middle (cream), near (white with lilac shadow)
FAR = ((255, 238, 220, 255), (255, 196, 150, 255), (226, 140, 110, 255))
MID = ((255, 252, 244, 255), (255, 222, 196, 255), (214, 150, 150, 255))
NEAR = ((255, 255, 255, 255), (238, 232, 250, 255), (160, 142, 206, 255))


def background():
    img = gradient([(255, 140, 78, 255), (255, 190, 112, 255), (255, 226, 160, 255)], bands=16)
    rays = new()
    d = ImageDraw.Draw(rays)
    cx, cy = 32 * K, 30 * K
    for i in range(14):
        a0 = math.radians(i * 360 / 14)
        a1 = a0 + math.radians(360 / 28)
        d.polygon([(cx, cy), (cx + 90 * K * math.cos(a0), cy + 90 * K * math.sin(a0)),
                   (cx + 90 * K * math.cos(a1), cy + 90 * K * math.sin(a1))], fill=(255, 232, 160, 255))
    d.rectangle([0, 44 * K, S - 1, S - 1], fill=(0, 0, 0, 0))
    img.alpha_composite(rays)
    for (x, y, arm) in [(9, 10, 3), (54, 9, 3), (50, 24, 2), (14, 22, 2)]:
        sparkle(img, x * K, y * K, WHITE, arm=arm * K // 2, width=max(1, K // 2))
    return img


def build():
    img = background()
    u = K
    # far clouds peeking beside the ball
    puffy_cloud(img, -6 * K, 33 * K, 22 * K, 10 * K, *FAR, seed=3, unit=u)
    puffy_cloud(img, 46 * K, 30 * K, 24 * K, 11 * K, *FAR, seed=5, unit=u)
    # the ball, on the same fine grid as the scenery
    ball = make_ball(R=28 * K // 2)
    bw, bh = ball.size
    img.alpha_composite(ball, (S // 2 - bw // 2, 122 - bh // 2))
    # cloud bank in front of the ball
    puffy_cloud(img, -10 * K, 40 * K, 40 * K, 17 * K, *MID, seed=7, unit=u)
    puffy_cloud(img, 22 * K, 42 * K, 50 * K, 16 * K, *MID, seed=11, unit=u)
    puffy_cloud(img, -6 * K, 49 * K, 38 * K, 15 * K, *NEAR, seed=13, unit=u)
    puffy_cloud(img, 26 * K, 51 * K, 44 * K, 14 * K, *NEAR, seed=17, unit=u)
    puffy_cloud(img, 8 * K, 57 * K, 56 * K, 10 * K, *NEAR, seed=19, unit=u)
    return rounded(img.resize((S * SCALE, S * SCALE), Image.NEAREST))


if __name__ == "__main__":
    icon = build()
    icon.save(os.path.join(OUT, "icon_sky.png"))
    print("wrote", os.path.join(OUT, "icon_sky.png"))
