"""Title-screen background layers for the game (1280x720, drawn on a 320x180 grid of 4px cells):
a sunset sky with a low sun, and three transparent cloud layers that tile horizontally so the game
can scroll them at different speeds (parallax). Written to assets/title/ inside the Godot project.
Run: python art/title_bg.py"""
import os
import random
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(__file__)
sys.path.insert(0, HERE)
import pixel  # noqa: E402
from splash_pokemon import FAR, MID, NEAR, banded_gradient  # noqa: E402

DEST = os.path.join(os.path.dirname(HERE), "assets", "title")
GW, GH, CELL = 320, 180, 4


def sky():
    img = banded_gradient(GW, GH, [(38, 30, 96, 255), (92, 58, 150, 255), (170, 82, 160, 255), (240, 120, 130, 255),
                                   (255, 170, 96, 255), (255, 214, 140, 255)], 30)
    d = ImageDraw.Draw(img)
    sx, sy = 238, 128
    for r, col in [(52, (255, 190, 120, 255)), (41, (255, 208, 134, 255)), (31, (255, 228, 160, 255)), (23, (255, 244, 200, 255))]:
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=col)
    rnd = random.Random(2)
    for _ in range(70):
        d.point((rnd.randint(2, GW - 3), rnd.randint(2, 60)), fill=(255, 244, 220, 255))
    return img


def cloud_layer(spots, palette, seed0):
    """A transparent layer; every cloud is also drawn one screen to the left and right so it tiles seamlessly."""
    img = Image.new("RGBA", (GW, GH), (0, 0, 0, 0))
    for i, (x, y, w, h) in enumerate(spots):
        for dx in (-GW, 0, GW):
            pixel.puffy_cloud(img, x + dx, y, w, h, *palette, seed=seed0 + i, unit=1)
    return img


def save(img, name):
    os.makedirs(DEST, exist_ok=True)
    img.resize((GW * CELL, GH * CELL), Image.NEAREST).save(os.path.join(DEST, name))


if __name__ == "__main__":
    save(sky(), "sky.png")
    save(cloud_layer([(10, 22, 90, 24), (130, 40, 100, 26), (240, 18, 80, 22), (70, 64, 70, 18)], FAR, 1), "clouds_far.png")
    save(cloud_layer([(-10, 100, 120, 30), (110, 118, 130, 32), (230, 104, 110, 28)], MID, 20), "clouds_mid.png")
    save(cloud_layer([(-14, 150, 110, 34), (80, 158, 120, 30), (180, 150, 110, 36), (260, 160, 100, 28), (30, 168, 160, 20), (200, 170, 140, 18)], NEAR, 40), "clouds_near.png")
    print("wrote", DEST)
