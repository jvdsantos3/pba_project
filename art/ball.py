"""A pixel-art Poke Ball drawn from maths, in the spirit of the references: dark outline, glossy red top
with a white highlight, grey band with a ringed button, white bottom with a grey crescent shadow.
make_ball(R) returns an RGBA image on its own fine grid (one cell = one "pixel"); scale it with NEAREST."""
import math
from PIL import Image

INK = (22, 22, 38, 255)
RED = (236, 66, 54, 255)
RED_LO = (196, 44, 46, 255)
RED_HI = (250, 120, 104, 255)
GLOSS = (255, 255, 255, 255)
BAND = (92, 92, 98, 255)
BAND_LO = (64, 64, 72, 255)
WHITE = (252, 252, 252, 255)
GREY = (170, 170, 178, 255)
GREY_LO = (140, 140, 150, 255)


def make_ball(R=27, outline=2.0):
    size = 2 * R + 3
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = size / 2.0
    band_half = R * 0.13                       # half thickness of the band

    def band_y(dx):
        # the band bows slightly upward in the middle, which reads as a rounded ball
        return -R * 0.07 * (1 - (dx / R) ** 2)

    for y in range(size):
        for x in range(size):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            if d > R - 0.4:
                continue
            col = None
            if d > R - outline - 0.4:
                col = INK
            else:
                by = band_y(dx)
                rel = dy - by                  # position relative to the band centre line
                bd = math.hypot(dx, dy - by)   # distance from the button centre
                if bd <= R * 0.215:            # button: outer ink ring
                    if bd > R * 0.195:
                        col = INK
                    elif bd > R * 0.15:
                        col = BAND if (dx + dy) < R * 0.06 else BAND_LO
                    elif bd > R * 0.115:
                        col = INK
                    else:
                        col = WHITE if (dx + dy) < R * 0.03 else (230, 230, 236, 255)
                elif abs(rel) <= band_half + 0.01:
                    # band, with ink edges against the red and white halves
                    if abs(rel) > band_half - 1.0:
                        col = INK
                    else:
                        col = BAND_LO if dx < -R * 0.84 else BAND
                elif rel < 0:                  # red half
                    col = RED
                    if math.hypot(dx - R * 0.42, dy + R * 0.1) > R * 0.98 and dx > 0:
                        col = RED_LO           # shaded right rim
                    # glossy highlight: a tilted white ellipse in the upper left
                    gx, gy = dx + R * 0.42, dy + R * 0.52
                    ca, sa = math.cos(math.radians(-32)), math.sin(math.radians(-32))
                    u, v = gx * ca - gy * sa, gx * sa + gy * ca
                    if (u / (R * 0.27)) ** 2 + (v / (R * 0.16)) ** 2 <= 1:
                        col = GLOSS
                    elif (u / (R * 0.33)) ** 2 + (v / (R * 0.22)) ** 2 <= 1:
                        col = RED_HI
                else:                          # white half
                    col = WHITE
                    # crescent shadow along the lower left, ending towards the lower right
                    if math.hypot(dx - R * 0.27, dy + R * 0.2) > R * 1.04:
                        col = GREY
                        if math.hypot(dx - R * 0.27, dy + R * 0.2) > R * 1.17:
                            col = GREY_LO
            if col:
                img.putpixel((x, y), col)
    return img


if __name__ == "__main__":
    b = make_ball()
    b.resize((b.width * 8, b.height * 8), Image.NEAREST).save("out/ball_preview.png")
