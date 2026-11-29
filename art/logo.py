"""Sky Guardians logo and splash prototypes, in the style of the user's reference (bold bubble letters,
thick dark outline, light inner rim, a wind swoosh behind). Fonts: Titan One and Lilita One (SIL OFL, art/src/fonts).
Run: python art/logo.py -> art/out/splash_a.png, splash_b.png, splash_c.png, splash_options.png, logo_sky_guardians.png"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = os.path.dirname(__file__)
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, "out")
FONT = os.path.join(HERE, "src", "fonts", "TitanOne-Regular.ttf")
FONT_LILITA = os.path.join(HERE, "src", "fonts", "LilitaOne-Regular.ttf")
os.makedirs(OUT, exist_ok=True)

NAVY = (22, 34, 104, 255)
RIM = (214, 238, 255, 255)
SS = 2   # supersampling for smooth edges
GOLD = [(255, 246, 150, 255), (255, 206, 52, 255), (244, 150, 20, 255)]
SKYWHITE = [(255, 255, 255, 255), (214, 240, 255, 255), (112, 190, 255, 255)]
DUSKWHITE = [(255, 255, 255, 255), (232, 226, 250, 255), (170, 160, 230, 255)]


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def vgrad(size, stops):
    """Vertical gradient with evenly spaced colour stops."""
    w, h = size
    img = Image.new("RGBA", size)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(h - 1, 1) * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        d.line([(0, y), (w, y)], fill=lerp(stops[i], stops[i + 1], t - i))
    return img


def text_mask(size, text, font, center, tracking, stroke):
    """White-on-black mask of `text`, centred on `center`, grown outward by `stroke` px."""
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    widths = [font.getlength(ch) for ch in text]
    total = sum(widths) + tracking * (len(text) - 1)
    x = center[0] - total / 2
    asc, desc = font.getmetrics()
    y = center[1] - (asc + desc) / 2
    for ch, w in zip(text, widths):
        d.text((x, y), ch, font=font, fill=255, stroke_width=stroke)
        x += w + tracking
    return m


def paste_colour(canvas, mask, colour):
    layer = Image.new("RGBA", canvas.size, colour)
    layer.putalpha(mask)
    canvas.alpha_composite(layer)


def lettering(canvas, text, size, center, tracking, fill_stops, outline=NAVY, rim=RIM, outer=26, rim_w=11, font_path=None):
    font = ImageFont.truetype(font_path or FONT, size)
    s = canvas.size
    m0 = text_mask(s, text, font, center, tracking, 0)
    m1 = text_mask(s, text, font, center, tracking, rim_w)
    m2 = text_mask(s, text, font, center, tracking, outer)
    sh = m2.filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.55))
    shadow = Image.new("RGBA", s, (10, 16, 60, 255))
    shadow.putalpha(ImageChops.offset(sh, 0, 16))
    canvas.alpha_composite(shadow)
    paste_colour(canvas, m2, outline)
    paste_colour(canvas, m1, rim)
    bbox = m0.getbbox()
    grad = vgrad((s[0], bbox[3] - bbox[1]), fill_stops)
    body = Image.new("RGBA", s, (0, 0, 0, 0))
    body.paste(grad, (0, bbox[1]))
    body.putalpha(ImageChops.multiply(body.getchannel("A"), m0))
    canvas.alpha_composite(body)
    hl = Image.new("L", s, 0)
    ImageDraw.Draw(hl).rectangle([0, bbox[1] + (bbox[3] - bbox[1]) * 0.06, s[0], bbox[1] + (bbox[3] - bbox[1]) * 0.30], fill=110)
    hl = ImageChops.multiply(hl.filter(ImageFilter.GaussianBlur(5)), m0)
    paste_colour(canvas, hl, (255, 255, 255, 255))
    return bbox


def swoosh(canvas, p0, p1, p2, width, top, bottom):
    """A tapering crescent along a quadratic curve p0 -> p1 -> p2 (a gust of wind)."""
    pts_a, pts_b = [], []
    n = 80
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
        dx = 2 * (1 - t) * (p1[0] - p0[0]) + 2 * t * (p2[0] - p1[0])
        dy = 2 * (1 - t) * (p1[1] - p0[1]) + 2 * t * (p2[1] - p1[1])
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = width * (math.sin(math.pi * t) ** 0.7)
        pts_a.append((x + nx * w, y + ny * w))
        pts_b.append((x - nx * w * 0.25, y - ny * w * 0.25))
    m = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(m).polygon(pts_a + pts_b[::-1], fill=255)
    bbox = m.getbbox()
    grad = vgrad((canvas.size[0], bbox[3] - bbox[1]), [top, bottom])
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    layer.paste(grad, (0, bbox[1]))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), m))
    edge = ImageChops.subtract(m, m.filter(ImageFilter.MinFilter(9)))
    canvas.alpha_composite(layer)
    paste_colour(canvas, edge, (255, 255, 255, 255))


def sparkle4(d, x, y, r):
    d.polygon([(x, y - r * 2), (x + r * 0.4, y - r * 0.4), (x + r * 2, y), (x + r * 0.4, y + r * 0.4),
               (x, y + r * 2), (x - r * 0.4, y + r * 0.4), (x - r * 2, y), (x - r * 0.4, y - r * 0.4)], fill=(255, 255, 255, 255))


def build_logo(font_path=None):
    """Two-line lockup: SKY (gold) over GUARDIANS (white to sky blue), wind swooshes behind."""
    W, H = 1500 * SS, 860 * SS
    img = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    cx = W // 2
    swoosh(img, (cx - 560 * SS, 700 * SS), (cx - 740 * SS, 260 * SS), (cx - 280 * SS, 80 * SS), 110 * SS,
           (170, 244, 255, 255), (60, 170, 240, 255))
    swoosh(img, (cx + 560 * SS, 700 * SS), (cx + 740 * SS, 260 * SS), (cx + 280 * SS, 80 * SS), 110 * SS,
           (170, 244, 255, 255), (60, 170, 240, 255))
    lettering(img, "SKY", 250 * SS, (cx, 240 * SS), 30 * SS, GOLD, outer=24 * SS, rim_w=10 * SS, font_path=font_path)
    lettering(img, "GUARDIANS", 205 * SS, (cx, 560 * SS), 6 * SS, SKYWHITE, outer=24 * SS, rim_w=10 * SS, font_path=font_path)
    d = ImageDraw.Draw(img)
    for (x, y, r) in [(cx - 560 * SS, 90 * SS, 26), (cx + 590 * SS, 150 * SS, 20), (cx + 470 * SS, 60 * SS, 14), (cx - 470 * SS, 790 * SS, 18)]:
        sparkle4(d, x, y, r * SS)
    return img.resize((W // SS, H // SS), Image.LANCZOS)


def cloud_layer(size, rnd, spots, colour, blur):
    layer = Image.new("RGBA", size, colour[:3] + (0,))
    d = ImageDraw.Draw(layer)
    for (x, y, w, h) in spots:
        for _ in range(9):
            ox, oy = rnd.uniform(-0.45, 0.45) * w, rnd.uniform(-0.25, 0.2) * h
            rw, rh = w * rnd.uniform(0.28, 0.5), h * rnd.uniform(0.5, 0.9)
            d.ellipse([x + ox - rw, y + oy - rh, x + ox + rw, y + oy + rh], fill=colour)
    return layer.filter(ImageFilter.GaussianBlur(blur))


def sky_scene(stops, glow_xy=None, glow_col=(255, 246, 210, 255), seed=7, far=(255, 255, 255, 150), near=(255, 255, 255, 235), base=(222, 232, 255, 255)):
    N = 1024
    img = vgrad((N, N), stops)
    if glow_xy:
        glow = Image.new("RGBA", (N, N), glow_col[:3] + (0,))
        ImageDraw.Draw(glow).ellipse([glow_xy[0] - 150, glow_xy[1] - 150, glow_xy[0] + 150, glow_xy[1] + 150], fill=glow_col)
        img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(60)))
    rnd = random.Random(seed)
    img.alpha_composite(cloud_layer((N, N), rnd, [(180, 150, 300, 70), (840, 200, 320, 80), (560, 90, 240, 50)], far, 7))
    img.alpha_composite(cloud_layer((N, N), rnd, [(150, 890, 480, 120), (520, 940, 560, 130), (900, 880, 420, 110)], near, 5))
    img.alpha_composite(cloud_layer((N, N), rnd, [(60, 975, 300, 90), (700, 1000, 600, 100)], base, 4))
    return img


def proto_a():
    """A - the reference style: bubble lettering and wind swooshes over a clear day sky."""
    logo = build_logo()
    img = sky_scene([(44, 110, 224, 255), (96, 168, 244, 255), (178, 222, 252, 255), (236, 246, 255, 255)], (512, 760))
    scale = 1024 * 1.0 / logo.width
    lg = logo.resize((int(logo.width * scale), int(logo.height * scale)), Image.LANCZOS)
    img.alpha_composite(lg, ((1024 - lg.width) // 2, 190))
    return img


def proto_b():
    """B - pixel art, the same world as the icon: sunrise rays, layered clouds, pixelated lettering and ball."""
    import icon_sky
    import pixel
    from ball import make_ball
    base = icon_sky.background()                      # 256 x 256 grid, 4px cells at 1024
    for x, y, w, h, pal, sd in [(-6, 33, 22, 10, icon_sky.FAR, 3), (46, 30, 24, 11, icon_sky.FAR, 5)]:
        pixel.puffy_cloud(base, x * 4, y * 4, w * 4, h * 4, *pal, seed=sd, unit=4)
    ball = make_ball(R=44)
    base.alpha_composite(ball, (128 - ball.width // 2, 66 - ball.height // 2))
    for x, y, w, h, pal, sd in [(-10, 40, 40, 17, icon_sky.MID, 7), (22, 42, 50, 16, icon_sky.MID, 11), (-6, 49, 38, 15, icon_sky.NEAR, 13),
                                (26, 51, 44, 14, icon_sky.NEAR, 17), (8, 57, 56, 10, icon_sky.NEAR, 19)]:
        pixel.puffy_cloud(base, x * 4, y * 4, w * 4, h * 4, *pal, seed=sd, unit=4)
    # lettering drawn on a 1024 canvas, then snapped to the 256 grid so it matches the scenery
    txt = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
    flat_gold = [(255, 240, 120, 255), (255, 206, 52, 255), (240, 140, 20, 255)]
    flat_white = [(255, 255, 255, 255), (255, 255, 255, 255), (150, 206, 255, 255)]
    lettering(txt, "SKY", 190, (512, 540), 24, flat_gold, outer=16, rim_w=7)
    lettering(txt, "GUARDIANS", 138, (512, 716), 2, flat_white, outer=16, rim_w=7)
    small = txt.resize((256, 256), Image.LANCZOS)
    r, g, b, a = small.split()
    a = a.point(lambda v: 255 if v > 120 else 0)
    small = Image.merge("RGBA", (*[ImageOps.posterize(ch, 4) for ch in (r, g, b)], a))
    base.alpha_composite(small)
    return base.resize((1024, 1024), Image.NEAREST)


def winged_ball(canvas, cx, cy, R):
    """A smooth Poke Ball with a pair of feathered wings, centred on (cx, cy)."""
    from ball import make_ball
    def leaf(sx, sy, ux, uy, length, wd, grow=0):
        """A rounded feather: an ellipse lying along (ux, uy) starting at the shoulder."""
        nx, ny = -uy, ux
        pts = []
        for i in range(48):
            t = 2 * math.pi * i / 48
            a_, b_ = (length / 2 + grow), (wd / 2 + grow)
            lx, ly = a_ * math.cos(t), b_ * math.sin(t)
            pts.append((sx + ux * length / 2 + ux * lx + nx * ly, sy + uy * length / 2 + uy * lx + ny * ly))
        return pts

    d = ImageDraw.Draw(canvas)
    sy = cy - R * 0.1
    for side in (-1, 1):
        sx = cx + side * R * 0.7
        # long feathers first (they sit behind), short ones on top, each with its own dark rim
        for ang, length, wd in [(62, R * 2.0, R * 0.62), (46, R * 2.15, R * 0.66), (30, R * 2.0, R * 0.66), (14, R * 1.7, R * 0.62), (-2, R * 1.35, R * 0.55)]:
            a = math.radians(ang)
            ux, uy = side * math.cos(a), -math.sin(a)
            d.polygon(leaf(sx, sy, ux, uy, length, wd, grow=6), fill=NAVY)
            d.polygon(leaf(sx, sy, ux, uy, length, wd), fill=(255, 255, 255, 255))
            d.polygon(leaf(sx + ux * length * 0.30, sy + uy * length * 0.30, ux, uy, length * 0.62, wd * 0.5), fill=(226, 232, 250, 255))
    ball = make_ball(R=int(R * 2))
    ball = ball.resize((int(R * 2 * 1.07), int(R * 2 * 1.07)), Image.LANCZOS)
    canvas.alpha_composite(ball, (cx - ball.width // 2, cy - ball.height // 2))


def proto_c():
    """C - emblem: a winged Poke Ball above a one-line title, dusk sky with stars."""
    img = sky_scene([(30, 32, 90, 255), (96, 66, 154, 255), (236, 122, 116, 255), (255, 190, 132, 255)], (512, 800), (255, 196, 140, 255),
                    far=(255, 214, 200, 130), near=(255, 224, 212, 235), base=(214, 150, 168, 255))
    d = ImageDraw.Draw(img)
    rnd = random.Random(3)
    for _ in range(40):
        x, y = rnd.randint(20, 1004), rnd.randint(20, 420)
        d.ellipse([x, y, x + rnd.choice([2, 3, 4]), y + rnd.choice([2, 3, 4])], fill=(255, 246, 222, 255))
    winged_ball(img, 512, 360, 118)
    size = 112
    font = ImageFont.truetype(FONT_LILITA, size)
    w_sky, w_g = font.getlength("SKY") + 8, font.getlength("GUARDIANS") + 32
    gap = 30
    x0 = 512 - (w_sky + gap + w_g) / 2
    lettering(img, "SKY", size, (int(x0 + w_sky / 2), 690), 4, GOLD, outer=13, rim_w=6, font_path=FONT_LILITA)
    lettering(img, "GUARDIANS", size, (int(x0 + w_sky + gap + w_g / 2), 690), 4, DUSKWHITE, outer=13, rim_w=6, font_path=FONT_LILITA)
    return img


if __name__ == "__main__":
    sheet = Image.new("RGB", (3 * 512 + 4 * 20, 512 + 40), (24, 24, 30))
    for i, (name, fn) in enumerate([("a", proto_a), ("b", proto_b), ("c", proto_c)]):
        im = fn().convert("RGB")
        im.save(os.path.join(OUT, f"splash_{name}.png"))
        sheet.paste(im.resize((512, 512), Image.LANCZOS), (20 + i * 532, 20))
    sheet.save(os.path.join(OUT, "splash_options.png"))
    build_logo().save(os.path.join(OUT, "logo_sky_guardians.png"))
    print("wrote splash a/b/c and the logo")
