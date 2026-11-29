"""A flat, bold pixel-art Poke Ball: thick dark outline, red top, white bottom, straight band and a big
ringed button, with a darker crescent of shade on the right of each half (the style of the user's reference).
make_ball(R) returns an RGBA image on its own fine grid (one cell = one "pixel"); scale it with NEAREST."""
import math
from PIL import Image

INK = (12, 12, 24, 255)
RED = (255, 38, 36, 255)
RED_SHADE = (222, 28, 30, 255)
WHITE = (255, 255, 255, 255)
WHITE_SHADE = (222, 224, 230, 255)


def make_ball(R=28, outline_k=0.15, band_k=0.075, ring_out=0.30, ring_in=0.19):
    size = 2 * R + 3
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = size / 2.0
    for y in range(size):
        for x in range(size):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            if d > R - 0.4:
                continue
            if d > R * (1 - outline_k) - 0.4:
                col = INK
            elif d <= R * ring_out:
                col = WHITE if d <= R * ring_in else INK       # button: white centre inside an ink ring
            elif abs(dy) <= R * band_k:
                col = INK                                      # the band
            else:
                shade = math.hypot(dx + 0.48 * R, dy) > 1.07 * R
                if dy < 0:
                    col = RED_SHADE if shade else RED
                else:
                    col = WHITE_SHADE if shade else WHITE
            img.putpixel((x, y), col)
    return img


if __name__ == "__main__":
    b = make_ball()
    b.resize((b.width * 8, b.height * 8), Image.NEAREST).save("out/ball_preview.png")
