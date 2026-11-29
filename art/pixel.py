"""Small pixel-art toolkit: draw on a 64x64 grid, scale up with nearest neighbour.
Everything here is plain Pillow, so every icon is rebuilt with one command."""
import math
from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 256         # grid size: 256 cells of 2px give much rounder shapes than the old 64 x 8px
SCALE = 2       # 256 * 2 = 512, the size of icon.png
INK = (5, 13, 49, 255)        # outline colour used by the current icon
RED = (205, 60, 51, 255)
RED_HI = (236, 104, 92, 255)
RED_LO = (160, 40, 44, 255)
WHITE = (255, 255, 255, 255)
SHADE = (205, 214, 232, 255)


def new(size=S):
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


def px(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def gradient(stops, bands=7, size=S):
    """Vertical gradient quantised into `bands` flat bands (the pixel-art look)."""
    img = new(size)
    for y in range(size):
        t = int(y / size * bands) / max(bands - 1, 1)
        t = min(t, 1.0)
        seg = min(int(t * (len(stops) - 1)), len(stops) - 2)
        lt = t * (len(stops) - 1) - seg
        c = lerp(stops[seg], stops[seg + 1], lt)
        for x in range(size):
            img.putpixel((x, y), c)
    return img


def outline(img, color=INK, thick=1):
    """Add a 1px outline around every opaque pixel."""
    a = img.getchannel("A").point(lambda v: 255 if v > 0 else 0)
    grown = a.filter(ImageFilter.MaxFilter(2 * thick + 1))
    ring = ImageChops.subtract(grown, a)
    ol = Image.new("RGBA", img.size, color)
    ol.putalpha(ring)
    return Image.alpha_composite(ol, img)


def disc(img, cx, cy, r, color):
    for y in range(max(0, int(cy - r) - 1), min(img.height, int(cy + r) + 2)):
        for x in range(max(0, int(cx - r) - 1), min(img.width, int(cx + r) + 2)):
            if math.hypot(x + 0.5 - cx, y + 0.5 - cy) <= r:
                img.putpixel((x, y), color)


def cloud(img, x, y, w, h, top=WHITE, under=SHADE):
    """A flat-bottomed cloud: a row of discs, lighter on top, shaded underside."""
    layer = new(img.width)
    n = max(3, w // 7)
    base = y + h                      # flat bottom of the cloud
    for i in range(n):
        cx = x + (i + 0.5) * w / n
        bump = math.sin(math.pi * (i + 0.5) / n)
        r = h * (0.32 + 0.33 * bump)
        disc(layer, cx, base - r * 0.55, r, top)
    ImageDraw.Draw(layer).rectangle([x + w * 0.08, base - h * 0.3, x + w * 0.92, base], fill=top)
    for yy in range(layer.height):
        for xx in range(layer.width):
            if yy > base:
                layer.putpixel((xx, yy), (0, 0, 0, 0))
            elif layer.getpixel((xx, yy))[3] and yy >= base - 2:
                layer.putpixel((xx, yy), under)
    img.alpha_composite(layer)


def pokeball(img, cx, cy, r, top=RED, hi=RED_HI, lo=RED_LO):
    """Pixel-art Poke Ball with a thick ink outline, highlight and shaded rim."""
    for y in range(img.height):
        for x in range(img.width):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d > r:
                continue
            if d > r - 1.2:
                c = INK
            elif abs(dy) < 1.3:
                c = INK
            elif d < r * 0.30 and d > r * 0.16 + 0.4:
                c = INK
            elif d <= r * 0.16 + 0.4:
                c = WHITE if d < r * 0.12 + 0.3 else SHADE
            elif dy < 0:
                c = lo if (dx > r * 0.35 and dy > -r * 0.55) else top
                if dx < -r * 0.25 and dy < -r * 0.45 and dx > -r * 0.7:
                    c = hi
            else:
                c = SHADE if (dx > r * 0.3 and dy > r * 0.25) else WHITE
            img.putpixel((x, y), c)


def feather_wing(img, sx, sy, side=-1, fill=WHITE, shade=SHADE, lift=0.0):
    """A wing made of overlapping feathers fanning out from the shoulder (sx, sy).
    side=-1 is the left wing, +1 the right one."""
    layer = new(img.width)
    d = ImageDraw.Draw(layer)
    # (angle above horizontal in degrees, length, width) - the upper feathers are the longest
    feathers = [(8, 15, 5), (24, 19, 6), (40, 22, 6), (56, 22, 6), (72, 18, 6)]
    for ang, length, wd in feathers:
        a = math.radians(ang)
        ux, uy = side * math.cos(a), -math.sin(a)          # direction of the feather
        nx, ny = -uy, ux                                    # its normal
        tip = (sx + ux * length, sy + uy * length)
        b1 = (sx + nx * wd / 2, sy + ny * wd / 2)
        b2 = (sx - nx * wd / 2, sy - ny * wd / 2)
        mid = (sx + ux * length * 0.55 + nx * wd * 0.62, sy + uy * length * 0.55 + ny * wd * 0.62)
        mid2 = (sx + ux * length * 0.55 - nx * wd * 0.62, sy + uy * length * 0.55 - ny * wd * 0.62)
        d.polygon([b1, mid, tip, mid2, b2], fill=fill)
        d.line([(sx + ux * 3, sy + uy * 3), tip], fill=shade, width=1)   # feather spine
    d.ellipse([sx - 4, sy - 4, sx + 4, sy + 4], fill=fill)
    img.alpha_composite(outline(layer))


def sparkle(img, x, y, color=WHITE, arm=3, width=1):
    """A plus-shaped twinkle: arms `arm` cells long, `width` cells thick."""
    for i in range(-arm, arm + 1):
        for w in range(width):
            px(img, x + i, y + w, color)
            px(img, x + w, y + i, color)


def rounded(img512, radius=64):
    """Clip to the rounded square the original icon uses."""
    mask = Image.new("L", img512.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img512.width - 1, img512.height - 1], radius=radius, fill=255)
    out = Image.new("RGBA", img512.size, (0, 0, 0, 0))
    out.paste(img512, (0, 0), mask)
    return out


def finish(img64):
    big = img64.resize((S * SCALE, S * SCALE), Image.NEAREST)
    return rounded(big)


def puffy_cloud(img, x, y, w, h, light, mid, shadow, seed=1, unit=1):
    """A scalloped, three-tone cloud: bright top edge, soft mid body, shadowed underside.
    (x, y) is the top-left of its bounding box, flat bottom at y + h."""
    import random
    rnd = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    base = y + h
    n = max(3, int(w // (8 * unit)))
    for i in range(n):
        cx = x + (i + 0.5) * w / n
        bump = math.sin(math.pi * (i + 0.5) / n)
        r = h * (0.28 + 0.34 * bump) * rnd.uniform(0.85, 1.1)
        disc(layer, cx, base - r * 0.62, r, mid)
    ImageDraw.Draw(layer).rectangle([x + w * 0.06, base - h * 0.26, x + w * 0.94, base], fill=mid)
    top = {}
    for xx in range(layer.width):
        for yy in range(layer.height):
            if layer.getpixel((xx, yy))[3]:
                top[xx] = yy
                break
    for xx, ty in top.items():
        for yy in range(ty, min(int(base) + 1, layer.height)):
            if layer.getpixel((xx, yy))[3] == 0:
                continue
            if yy < ty + unit:
                layer.putpixel((xx, yy), light)
            elif yy >= base - unit:
                layer.putpixel((xx, yy), shadow)
    for yy in range(int(base) + 1, layer.height):
        for xx in range(layer.width):
            layer.putpixel((xx, yy), (0, 0, 0, 0))
    img.alpha_composite(layer)
