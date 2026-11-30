"""Annotated top-down maps of zones: the game's own render (tools/map_render.tscn) cleaned up, with buildings,
NPCs, signs, items, static Pokemon, story triggers and wild-encounter areas drawn on top from data/maps/*.json.
Run: python art/map_annotate.py <render.png> <out.png> <title> <zone_id,...> <x0,z0,x1,z1> <px per metre>
The render must cover exactly that box at that scale (see tools/map_render.gd)."""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = r"C:\Windows\Fonts\segoeuib.ttf"


def dehaze(im):
    """Removes the milky veil the ground shader leaves outside the full game scene."""
    a = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    dark = Image.fromarray((a.min(axis=2) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(41)).filter(ImageFilter.GaussianBlur(20))
    d = np.asarray(dark).astype(np.float32) / 255.0
    air = np.array([0.75, 0.76, 0.80], dtype=np.float32)
    t = np.clip(1.0 - 0.92 * d / air.mean(), 0.22, 1.0)[..., None]
    out = np.clip((a - air) / t + air, 0, 1)
    return ImageEnhance.Color(Image.fromarray((out * 255).astype(np.uint8))).enhance(1.4)


def label(d, xy, text, font, fill, bg=(0, 0, 0, 170), anchor="mm"):
    box = d.textbbox(xy, text, font=font, anchor=anchor)
    d.rounded_rectangle([box[0] - 5, box[1] - 3, box[2] + 5, box[3] + 3], radius=5, fill=bg)
    d.text(xy, text, font=font, fill=fill, anchor=anchor)


def main(src, dst, title, zones, box, ppm):
    x0, z0, x1, z1 = box
    px = lambda p: ((p[0] - x0) * ppm, (p[1] - z0) * ppm)   # noqa: E731
    im = dehaze(Image.open(src)).convert("RGBA")
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    f_big = ImageFont.truetype(FONT, 46)
    f = ImageFont.truetype(FONT, 17)
    f_small = ImageFont.truetype(FONT, 14)
    n = {"npc": 0, "sign": 0, "item": 0, "building": 0, "wild": 0, "trigger": 0, "static": 0}
    for zone in zones:
        m = json.load(open(os.path.join(ROOT, "data", "maps", zone + ".json"), encoding="utf-8"))
        for s in m.get("spawn_zones", []):
            cx, cz = px(s["pos"])
            sw, sh = [v * ppm for v in s.get("size", [4, 4])[:2]]
            d.rectangle([cx - sw / 2, cz - sh / 2, cx + sw / 2, cz + sh / 2], outline=(120, 255, 120, 210), width=2, fill=(80, 220, 80, 38))
            n["wild"] += 1
        for b in m.get("buildings", []):
            cx, cz = px(b["pos"])
            d.ellipse([cx - 9, cz - 9, cx + 9, cz + 9], fill=(235, 70, 60, 235), outline=(255, 255, 255, 255), width=2)
            label(d, (cx, cz - 26), b["id"].replace("_", " ").upper(), f, (255, 255, 255, 255), (150, 30, 30, 215))
            n["building"] += 1
        for t in m.get("triggers", []):
            cx, cz = px(t["pos"])
            sx, sz = t.get("size", [2, 2, 2])[0] * ppm, t.get("size", [2, 2, 2])[2] * ppm
            d.rectangle([cx - sx / 2, cz - sz / 2, cx + sx / 2, cz + sz / 2], outline=(255, 170, 40, 240), width=3)
            label(d, (cx - sx / 2 + 6, cz - sz / 2 - 14), t.get("event", "trigger"), f_small, (255, 220, 120, 255), (60, 40, 0, 200), anchor="lm")
            n["trigger"] += 1
        for s in m.get("signs", []):
            cx, cz = px(s["pos"])
            d.rectangle([cx - 7, cz - 7, cx + 7, cz + 7], fill=(250, 250, 250, 245), outline=(30, 30, 30, 255), width=2)
            n["sign"] += 1
        for it in m.get("items", []):
            cx, cz = px(it["pos"])
            d.polygon([(cx, cz - 10), (cx + 9, cz + 8), (cx - 9, cz + 8)], fill=(255, 215, 40, 245), outline=(80, 60, 0, 255))
            n["item"] += 1
        for st in m.get("statics", []):
            cx, cz = px(st["pos"])
            d.polygon([(cx, cz - 11), (cx + 11, cz), (cx, cz + 11), (cx - 11, cz)], fill=(190, 90, 240, 245), outline=(255, 255, 255, 255))
            label(d, (cx, cz + 24), f"{st['species']} Nv.{int(st.get('level', 0))}", f_small, (255, 255, 255, 255), (90, 40, 130, 220))
            n["static"] += 1
        for npc in m.get("npcs", []):
            cx, cz = px(npc["pos"])
            d.ellipse([cx - 8, cz - 8, cx + 8, cz + 8], fill=(60, 140, 255, 245), outline=(255, 255, 255, 255), width=2)
            label(d, (cx, cz + 22), npc.get("name", "NPC"), f_small, (255, 255, 255, 255), (20, 60, 140, 210))
            n["npc"] += 1
    label(d, (30, 40), title, f_big, (255, 255, 255, 255), (30, 40, 70, 225), anchor="lm")
    out = Image.alpha_composite(im, over).convert("RGB")

    strip = Image.new("RGB", (out.width, 195), (24, 28, 44))
    sd = ImageDraw.Draw(strip)
    items = [("NPC", (60, 140, 255), "c"), ("Placa", (250, 250, 250), "s"), ("Item", (255, 215, 40), "t"), ("Prédio / porta", (235, 70, 60), "c"),
             ("Pokémon fixo", (190, 90, 240), "d"), ("Gatilho de história", (255, 170, 40), "r"), ("Área selvagem", (80, 220, 80), "r")]
    fb = ImageFont.truetype(FONT, 24)
    x, y = 24, 30
    for name, col, shape in items:
        need = 34 + int(sd.textlength(name, font=fb)) + 28
        if x + need > strip.width - 10:
            x, y = 24, y + 46
        if shape == "c":
            sd.ellipse([x, y, x + 24, y + 24], fill=col, outline="white", width=2)
        elif shape == "s":
            sd.rectangle([x, y, x + 24, y + 24], fill=col, outline=(30, 30, 30), width=2)
        elif shape == "t":
            sd.polygon([(x + 12, y - 2), (x + 25, y + 26), (x - 1, y + 26)], fill=col)
        elif shape == "d":
            sd.polygon([(x + 12, y - 2), (x + 26, y + 12), (x + 12, y + 26), (x - 2, y + 12)], fill=col, outline="white")
        else:
            sd.rectangle([x, y, x + 24, y + 24], outline=col, width=3)
        sd.text((x + 34, y + 12), name, font=fb, fill="white", anchor="lm")
        x += need
    summary = [f"{n['npc']} NPCs", f"{n['sign']} placas", f"{n['item']} itens", f"{n['building']} prédios", f"{n['static']} Pokémon fixos",
               f"{n['trigger']} gatilhos", f"{n['wild']} áreas selvagens"]
    sd.text((24, 160), f"Escala: {int(ppm)} px = 1 m · norte para cima · " + ", ".join(summary), font=ImageFont.truetype(FONT, 18), fill=(190, 200, 225), anchor="lm")
    final = Image.new("RGB", (out.width, out.height + strip.height), (24, 28, 44))
    final.paste(out, (0, 0))
    final.paste(strip, (0, out.height))
    final.save(dst)
    print("wrote", dst, final.size, n)


if __name__ == "__main__":
    a = sys.argv
    main(a[1], a[2], a[3], a[4].split(","), [float(v) for v in a[5].split(",")], float(a[6]))
