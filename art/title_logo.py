"""Title-screen logo: the POKEMON / SKY GUARDIANS lettering of the splash, on a transparent background,
cropped tight. Written to assets/title/logo.png inside the Godot project.
Run: python art/title_logo.py"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(__file__)
sys.path.insert(0, HERE)
import logo  # noqa: E402
from splash_pokemon import BLUE_RIM, LIGHT_BLUE, WHITE_FILL, YELLOW  # noqa: E402

DEST = os.path.join(os.path.dirname(HERE), "assets", "title", "logo.png")


def build():
    img = Image.new("RGBA", (1500, 640), (255, 255, 255, 0))
    logo.lettering(img, "POKÉMON", 250, (750, 215), 6, YELLOW, outline=logo.NAVY, rim=BLUE_RIM, outer=24, rim_w=15)
    logo.lettering(img, "SKY GUARDIANS", 138, (750, 455), 3, WHITE_FILL, outline=LIGHT_BLUE, rim=(214, 238, 255, 255), outer=21, rim_w=10)
    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    pad = 12
    return img.crop((box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad))


if __name__ == "__main__":
    out = build()
    os.makedirs(os.path.dirname(DEST), exist_ok=True)
    out.save(DEST)
    print("wrote", DEST, out.size)
