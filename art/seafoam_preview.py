"""Schematic previews of the planned Seafoam Islands floors (feature seafoam-floors).
Top-down blueprints drawn from the numbers in .specs/features/seafoam-floors/design.md (not renders of the game).
Run: python art/seafoam_preview.py   -> docs/preview/seafoam/*.png
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "preview", "seafoam")
FONT = r"C:\Windows\Fonts\segoeuib.ttf"
S = 22                                     # px per metre
BG = (22, 30, 48)
FLOOR = (196, 222, 236)
FLOOR2 = (176, 206, 224)
WALL = (46, 58, 84)
WATER = (62, 140, 214)
WATER_DEEP = (44, 108, 190)
PLAT = (232, 244, 250)
INK = (255, 255, 255)


def f(n):
    return ImageFont.truetype(FONT, n)


class Floor:
    def __init__(self, w, h, title, subtitle, pad=40, head=140):
        self.w, self.h, self.pad, self.head = w, h, pad, head
        self.W = max(int(w * S) + 2 * pad, 1200)
        self.ox = (self.W - w * S) / 2
        self.im = Image.new("RGB", (self.W, int(h * S) + head + pad + 230), BG)
        self.d = ImageDraw.Draw(self.im, "RGBA")
        self.d.text((pad, 24), title, font=f(40), fill=INK)
        import textwrap
        for i, part in enumerate(textwrap.wrap(subtitle, 100)):
            self.d.text((pad, 74 + i * 24), part, font=f(20), fill=(170, 190, 220))
        self.d.rectangle(self.rect(-w / 2, -h / 2, w, h), fill=FLOOR, outline=WALL, width=8)
        self.notes = []

    def xy(self, x, z):                    # metres (room centre = 0,0) -> px
        return (self.ox + (x + self.w / 2) * S, self.head + (z + self.h / 2) * S)

    def rect(self, x, z, w, h):
        a = self.xy(x, z)
        return [a[0], a[1], a[0] + w * S, a[1] + h * S]

    def box(self, x, z, w, h, fill, outline=None, width=2, dash=False):
        r = self.rect(x, z, w, h)
        self.d.rectangle(r, fill=fill, outline=outline, width=width)

    def label(self, x, z, text, fill=INK, size=18, bg=(0, 0, 0, 150), anchor="mm"):
        p = self.xy(x, z)
        fnt = f(size)
        b = self.d.textbbox(p, text, font=fnt, anchor=anchor)
        self.d.rounded_rectangle([b[0] - 5, b[1] - 3, b[2] + 5, b[3] + 3], radius=5, fill=bg)
        self.d.text(p, text, font=fnt, fill=fill, anchor=anchor)

    def stair(self, x, z, down, text):
        p = self.xy(x, z)
        self.d.rectangle([p[0] - 17, p[1] - 17, p[0] + 17, p[1] + 17], fill=(40, 40, 60), outline=(255, 210, 90), width=3)
        tri = [(p[0], p[1] + 10), (p[0] - 10, p[1] - 8), (p[0] + 10, p[1] - 8)] if down else [(p[0], p[1] - 10), (p[0] - 10, p[1] + 8), (p[0] + 10, p[1] + 8)]
        self.d.polygon(tri, fill=(255, 210, 90))
        self.label(x, z + 1.7, text, size=15)

    def boulder(self, x, z, text=""):
        p = self.xy(x, z)
        self.d.ellipse([p[0] - 14, p[1] - 14, p[0] + 14, p[1] + 14], fill=(120, 120, 130), outline=(30, 30, 40), width=3)
        if text:
            self.d.text(p, text, font=f(16), fill=INK, anchor="mm")

    def hole(self, x, z, text=""):
        p = self.xy(x, z)
        self.d.ellipse([p[0] - 16, p[1] - 16, p[0] + 16, p[1] + 16], fill=(10, 10, 16), outline=(255, 140, 60), width=3)
        if text:
            self.d.text(p, text, font=f(16), fill=INK, anchor="mm")

    def switch(self, x, z):
        p = self.xy(x, z)
        self.d.ellipse([p[0] - 12, p[1] - 12, p[0] + 12, p[1] + 12], fill=(255, 210, 60), outline=(120, 90, 0), width=3)

    def barrier(self, x, z, w, h):
        self.box(x, z, w, h, (230, 120, 50, 230), (120, 50, 10), 3)

    def item(self, x, z, text):
        p = self.xy(x, z)
        self.d.polygon([(p[0], p[1] - 13), (p[0] + 12, p[1] + 10), (p[0] - 12, p[1] + 10)], fill=(255, 215, 40), outline=(90, 60, 0))
        self.label(x, z + 1.6, text, size=15)

    def arrow(self, pts, color=(255, 80, 120, 230), width=5):
        px = [self.xy(*p) for p in pts]
        self.d.line(px, fill=color, width=width, joint="curve")
        a, b = px[-2], px[-1]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = max((dx * dx + dy * dy) ** 0.5, 1)
        ux, uy = dx / n, dy / n
        self.d.polygon([(b[0], b[1]), (b[0] - 18 * ux + 9 * uy, b[1] - 18 * uy - 9 * ux), (b[0] - 18 * ux - 9 * uy, b[1] - 18 * uy + 9 * ux)], fill=color)

    def step(self, x, z, n):
        p = self.xy(x, z)
        self.d.ellipse([p[0] - 13, p[1] - 13, p[0] + 13, p[1] + 13], fill=(255, 80, 120), outline=INK, width=2)
        self.d.text(p, str(n), font=f(16), fill=INK, anchor="mm")

    def flow(self, x, z, w, h, n=6, horizontal=False):
        for i in range(n):
            if horizontal:
                self.arrow([(x + 0.4, z + (i + 0.5) * h / n), (x + w - 0.4, z + (i + 0.5) * h / n)], (230, 245, 255, 190), 3)
            else:
                self.arrow([(x + (i + 0.5) * w / n, z + 0.4), (x + (i + 0.5) * w / n, z + h - 0.4)], (230, 245, 255, 190), 3)

    def legend(self, lines):
        y = self.head + int(self.h * S) + 22
        self.d.line([(self.pad, y - 8), (self.im.width - self.pad, y - 8)], fill=(70, 86, 120), width=2)
        import textwrap
        row = 0
        for t in lines:
            for part in textwrap.wrap(t, 118):
                self.d.text((self.pad, y + row * 26), part, font=f(18), fill=(205, 218, 240))
                row += 1

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        p = os.path.join(OUT, name)
        self.im.save(p)
        print("wrote", p, self.im.size)


def tile(fl, tx, ty, cols=24, rows=16, t=0.9):             # B2F grid tile -> metres (room centre = 0,0)
    return (-cols * t / 2 + (tx + 0.5) * t, -rows * t / 2 + (ty + 0.5) * t)


def b1f():
    fl = Floor(46.8, 30.6, "B1F  Frozen Lake", "The old Lake room, now a floor. New stair down at the south end of the lake. Articuno moved out.")
    fl.box(-11.7, -9.9, 24.3, 20.7, WATER, (30, 80, 150), 4)
    fl.flow(-11.7, -9.9, 24.3, 20.7, n=1)
    fl.label(0.5, 0, "LAKE (ride a water Pokemon)", size=22)
    fl.box(-4, 10.6, 9, 4, FLOOR2, WALL, 3)
    fl.box(-4, -14.2, 9, 4, FLOOR2, WALL, 3)
    fl.stair(17.55, -5.4, False, "up to 1F East")
    fl.stair(-17.55, -5.4, False, "up to 1F West")
    fl.stair(0.45, 12.9, True, "DOWN to B2F (new)")
    fl.item(0.45, -12.6, "Water Stone (exists)")
    fl.item(-19.35, 4.05, "item (exists)")
    fl.box(-16, 1.5, 8.5, 6.5, (80, 200, 120, 60), (80, 200, 120), 2)
    fl.label(-11.7, 4.7, "wild zone", size=15)
    fl.arrow([(15.8, -4), (13.5, 0), (8, 6), (2.2, 11.8)])
    fl.step(14.5, -2, 1)
    fl.step(4.6, 8, 2)
    fl.legend(["1  from the east stair, take the shore and ride the lake south.",
               "2  the south nook holds the stair down. Option: put a water gap between the banks and the nook so a water ride (Lapras) is needed. Whether the banks already allow walking there is to be confirmed in the engine.",
               "Existing: Water Stone, banks, wild zones. New: the stair down and its marker (sf_b1f_down)."])
    fl.save("b1f_frozen_lake.png")


def b2f():
    cols, rows = 24, 16
    fl = Floor(cols * 0.9, rows * 0.9, "B2F  Boulder Hall", "Two rooms split by an ice wall. A switch opens the gate, then two boulders go into two holes (flags sf_current_1 and sf_current_2).")
    for ty in range(rows):                                         # ice wall at tile column 11 with a gate at row 8
        if ty != 8:
            x, z = tile(fl, 11, ty)
            fl.box(x - 0.45, z - 0.45, 0.9, 0.9, WALL)
    for tx, ty in [(5, 3), (5, 4), (6, 3), (16, 7), (17, 7), (16, 9), (17, 9), (8, 12), (9, 12)]:   # a few ice pillars
        x, z = tile(fl, tx, ty)
        fl.box(x - 0.45, z - 0.45, 0.9, 0.9, WALL)
    gx, gz = tile(fl, 11, 8)
    fl.barrier(gx - 0.45, gz - 0.45, 0.9, 0.9)
    fl.label(gx, gz - 1.4, "gate", size=15)
    sx, sz = tile(fl, 9, 8)
    fl.switch(sx, sz)
    fl.label(sx, sz + 1.1, "switch", size=15)
    ax, az = tile(fl, 4, 8)
    fl.boulder(ax, az, "A")
    bx, bz = tile(fl, 14, 3)
    fl.boulder(bx, bz, "B")
    cx, cz = tile(fl, 14, 12)
    fl.boulder(cx, cz, "C")
    h1 = tile(fl, 21, 4)
    h2 = tile(fl, 21, 11)
    fl.hole(*h1, "1")
    fl.hole(*h2, "2")
    ux, uz = tile(fl, 1, 8)
    fl.stair(ux, uz, False, "UP to B1F")
    dx, dz = tile(fl, 22, 8)
    fl.stair(dx, dz, True, "DOWN to B3F")
    fl.box(-4.5, -6.6, 3.2, 2.2, (80, 200, 120, 60), (80, 200, 120), 2)
    fl.label(-2.9, -5.5, "wild", size=14)
    fl.arrow([tile(fl, 2, 8), tile(fl, 3, 8)], (255, 80, 120, 230), 4)
    fl.step(*tile(fl, 3, 8), 1)
    fl.arrow([tile(fl, 4, 9), tile(fl, 4, 9)], (255, 80, 120, 0), 1)
    fl.arrow([tile(fl, 3, 8), tile(fl, 8, 8)], (255, 80, 120, 230), 4)
    fl.step(*tile(fl, 8, 7), 2)
    fl.arrow([tile(fl, 10, 7), tile(fl, 13, 7), tile(fl, 14, 4)], (255, 80, 120, 230), 4)
    fl.step(*tile(fl, 13, 6), 3)
    fl.step(*tile(fl, 14, 1), 4)
    fl.step(*tile(fl, 13, 13), 5)
    fl.legend(["1  push boulder A east onto the switch: the gate in the ice wall sinks.",
               "2  go through the gate. 3  push B down one tile, then east along its row into hole 1.  4  same for C into hole 2 (push up, then east).",
               "5  both flags set: the way to the B3F river is clear. Needs a Pokemon with Strength (data/strength_species.json). Wild Pokemon roam the room."])
    fl.save("b2f_boulder_hall.png")


def b3f():
    fl = Floor(22, 14, "B3F  Underground River", "A fast current fills the room. Until both holes upstairs are plugged you cannot cross; then the current stops and an ice bridge forms.")
    fl.box(-3.5, -7, 7, 14, WATER_DEEP, (30, 80, 150), 4)
    fl.flow(-3.5, -7, 7, 14, n=1, horizontal=False)
    fl.flow(-3.5, -7, 7, 14, n=5, horizontal=False)
    fl.label(0, -4.2, "STRONG CURRENT (moving water)", size=16)
    fl.box(-3.5, -1.0, 7, 2.0, (236, 248, 255, 200), (255, 255, 255), 2)
    fl.label(0, 0, "ice bridge appears when both flags are set", size=14)
    fl.stair(-9, 0, False, "UP to B2F")
    fl.stair(8.5, 0, True, "DOWN to B4F (locked)")
    fl.box(-9.8, 3.5, 5, 3, (80, 200, 120, 60), (80, 200, 120), 2)
    fl.label(-7.3, 5, "wild", size=14)
    fl.arrow([(-7.6, 0), (-3.8, 0), (3.8, 0), (7.2, 0)])
    fl.step(-6, -1, 1)
    fl.step(0, 1.5, 2)
    fl.legend(["1  arrive from the B2F on the west bank. With the flags off, the current blocks the river and the stair on the east bank refuses with a line.",
               "2  with sf_current_1 and sf_current_2 set the water goes still and an ice bridge connects the banks. The stair down opens.",
               "No water Pokemon needed here: the bridge keeps the dungeon walkable for the whole party."])
    fl.save("b3f_underground_river.png")


def b4f():
    fl = Floor(38, 28, "B4F  Articuno's Platform", "A big frozen platform in a dark lake. The arena (22 x 20 m) lies on the platform so the big flier has room.")
    fl.box(-19, -14, 38, 28, WATER_DEEP)
    fl.flow(-19, -14, 38, 28, n=8, horizontal=True)
    fl.box(-19, -14, 8, 28, FLOOR, None, 0)                          # west shore
    fl.box(-12, -3, 4, 3.6, PLAT, (255, 255, 255), 2)                # causeway
    fl.box(-9, -11, 24, 22, PLAT, WALL, 5)                           # platform 24 x 22
    fl.box(-8, -10, 22, 20, (170, 220, 255, 90), (90, 170, 240), 3)  # arena 22 x 20
    fl.label(3, -8.4, "ARENA 22 x 20 m", size=20)
    p = fl.xy(3, 0)
    fl.d.polygon([(p[0], p[1] - 22), (p[0] + 22, p[1]), (p[0], p[1] + 22), (p[0] - 22, p[1])], fill=(100, 170, 255), outline=INK)
    fl.label(3, 2.2, "ARTICUNO Lv 65", size=18)
    fl.label(8, 4.6, "Dewgong x2 (support)", size=14)
    fl.stair(-16, 9.6, False, "UP to B3F")
    fl.item(-17.2, -12, "hidden Ultra Ball")
    fl.box(-18.5, 1.5, 5.5, 4.5, (80, 200, 120, 60), (80, 200, 120), 2)
    fl.label(-15.7, 3.7, "wild", size=14)
    fl.arrow([(-15.5, 8), (-13.6, -1.2), (-8, -1.2), (-1, 0)])
    fl.step(-14.8, 6.4, 1)
    fl.step(-10.5, -1.2, 2)
    fl.legend(["1  arrive on the west shore. 2  cross the ice causeway onto the platform; the fight starts when you attack Articuno (static encounter, like the Zapdos).",
               "The hidden Ultra Ball sits in the far north-west corner of the shore (sparkle). Wild zone and stair are outside the arena.",
               "If you flee or lose, Articuno heals and waits; if you win or catch it, it does not come back."])
    fl.save("b4f_articuno_platform.png")


def overview():
    w, h = 1500, 980
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im, "RGBA")
    d.text((40, 24), "Seafoam Islands: five floors", font=f(44), fill=INK)
    d.text((40, 82), "Stairs, gates and flags. Existing rooms in blue, new rooms in orange.", font=f(20), fill=(170, 190, 220))
    boxes = [("1F  East + West\n(Route 19 / 20)", 60, 150, False), ("B1F  Frozen Lake\n(old Lake room)", 60, 340, False), ("B2F  Boulder Hall\nswitch + 2 boulders", 60, 530, True),
             ("B3F  Underground River\ncurrent + ice bridge", 60, 720, True), ("B4F  Articuno's Platform\nboss + hidden Ultra Ball", 760, 720, True)]
    for t, x, y, new in boxes:
        d.rounded_rectangle([x, y, x + 560, y + 120], radius=14, fill=(255, 150, 60, 60) if new else (80, 150, 230, 60), outline=(255, 150, 60) if new else (80, 150, 230), width=4)
        d.multiline_text((x + 20, y + 18), t, font=f(26), fill=INK, spacing=8)
    for y in (270, 460, 650):
        d.line([(340, y), (340, y + 70)], fill=(255, 210, 90), width=6)
        d.polygon([(340, y + 80), (326, y + 56), (354, y + 56)], fill=(255, 210, 90))
    d.line([(620, 780), (760, 780)], fill=(255, 210, 90), width=6)
    d.polygon([(770, 780), (746, 766), (746, 794)], fill=(255, 210, 90))
    d.rounded_rectangle([680, 520, 1440, 690], radius=14, fill=(255, 80, 120, 40), outline=(255, 80, 120), width=3)
    d.multiline_text((700, 536), "B2F pushes two boulders into two holes:\n  sf_current_1  and  sf_current_2\nBoth set: the B3F current stops, the ice bridge forms,\nthe stair down to the B4F opens.", font=f(22), fill=INK, spacing=8)
    d.rounded_rectangle([680, 150, 1440, 460], radius=14, fill=(0, 0, 0, 90), outline=(70, 86, 120), width=3)
    d.multiline_text((700, 166), "What the player needs\n  Strength Pokemon: the B2F boulders\n  Water ride (Lapras, Seaking...): only if we gate the B1F south nook (option)\n  Silph Co. finished: Articuno only shows up after it\n\nNew pieces to build\n  3 floors, stairs, boulder puzzle on the B2F,\n  moving-water current + ice bridge on the B3F,\n  a big platform on the B4F", font=f(22), fill=INK, spacing=8)
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, "overview.png"))
    print("wrote overview")


if __name__ == "__main__":
    overview()
    b1f()
    b2f()
    b3f()
    b4f()
