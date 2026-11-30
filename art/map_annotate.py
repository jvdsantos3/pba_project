"""Annotated map of Pallet Town and Route 1: the top-down render of the game (tools/map_render.tscn) with
buildings, NPCs, signs, items, triggers and wild-encounter areas drawn on top from data/maps/*.json.
Run: python art/map_annotate.py <render.png> <out.png>
The render must cover x -34..34, z -106..21 metres at 20 px per metre."""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
X0, Z0, PPM = -34.0, -106.0, 20.0
FONT = r"C:\Windows\Fonts\segoeuib.ttf"


def dehaze(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    dark = Image.fromarray((a.min(axis=2) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(41)).filter(ImageFilter.GaussianBlur(20))
    d = np.asarray(dark).astype(np.float32) / 255.0
    air = np.array([0.75, 0.76, 0.80], dtype=np.float32)
    t = np.clip(1.0 - 0.92 * d / air.mean(), 0.22, 1.0)[..., None]
    out = np.clip((a - air) / t + air, 0, 1)
    return ImageEnhance.Color(Image.fromarray((out * 255).astype(np.uint8))).enhance(1.4)


def px(p):
    return ((p[0] - X0) * PPM, (p[1] - Z0) * PPM)


def label(d, xy, text, font, fill, bg=(0, 0, 0, 170), anchor="mm"):
    box = d.textbbox(xy, text, font=font, anchor=anchor)
    d.rounded_rectangle([box[0] - 5, box[1] - 3, box[2] + 5, box[3] + 3], radius=5, fill=bg)
    d.text(xy, text, font=font, fill=fill, anchor=anchor)


def main(src, dst):
    im = dehaze(Image.open(src)).convert("RGBA")
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    f_big = ImageFont.truetype(FONT, 46)
    f = ImageFont.truetype(FONT, 17)
    f_small = ImageFont.truetype(FONT, 14)
    legend = {"npc": 0, "sign": 0, "item": 0, "building": 0, "wild": 0, "trigger": 0}
    for zone in ("route_1", "pallet_town"):
        m = json.load(open(os.path.join(ROOT, "data", "maps", zone + ".json"), encoding="utf-8"))
        rx, rz, rw, rh = None, None, None, None
        # wild encounter areas (translucent green with the table name)
        for s in m.get("spawn_zones", []):
            cx, cz = px(s["pos"])
            sw, sh = [v * PPM for v in s.get("size", [4, 4])[:2]]
            d.rectangle([cx - sw / 2, cz - sh / 2, cx + sw / 2, cz + sh / 2], outline=(120, 255, 120, 210), width=2, fill=(80, 220, 80, 38))
            legend["wild"] += 1
        for b in m.get("buildings", []):
            cx, cz = px(b["pos"])
            d.ellipse([cx - 9, cz - 9, cx + 9, cz + 9], fill=(235, 70, 60, 235), outline=(255, 255, 255, 255), width=2)
            label(d, (cx, cz - 26), b["id"].replace("_", " ").upper(), f, (255, 255, 255, 255), (150, 30, 30, 215))
            legend["building"] += 1
        for t in m.get("triggers", []):
            cx, cz = px(t["pos"])
            sx, sz = (t.get("size", [2, 2, 2])[0] * PPM, t.get("size", [2, 2, 2])[2] * PPM)
            d.rectangle([cx - sx / 2, cz - sz / 2, cx + sx / 2, cz + sz / 2], outline=(255, 170, 40, 240), width=3)
            label(d, (cx - sx / 2 + 6, cz - sz / 2 - 14), t.get("event", "trigger"), f_small, (255, 220, 120, 255), (60, 40, 0, 200), anchor="lm")
            legend["trigger"] += 1
        for s in m.get("signs", []):
            cx, cz = px(s["pos"])
            d.rectangle([cx - 7, cz - 7, cx + 7, cz + 7], fill=(250, 250, 250, 245), outline=(30, 30, 30, 255), width=2)
            legend["sign"] += 1
        for it in m.get("items", []):
            cx, cz = px(it["pos"])
            d.polygon([(cx, cz - 10), (cx + 9, cz + 8), (cx - 9, cz + 8)], fill=(255, 215, 40, 245), outline=(80, 60, 0, 255))
            legend["item"] += 1
        for n in m.get("npcs", []):
            cx, cz = px(n["pos"])
            d.ellipse([cx - 8, cz - 8, cx + 8, cz + 8], fill=(60, 140, 255, 245), outline=(255, 255, 255, 255), width=2)
            legend["npc"] += 1
            label(d, (cx, cz + 22), n.get("name", "NPC"), f_small, (255, 255, 255, 255), (20, 60, 140, 210))
    # zone names and the boundary between them
    y_split = (-19.75 - Z0) * PPM
    d.line([(0, y_split), (im.width, y_split)], fill=(255, 255, 255, 200), width=3)
    label(d, (170, 50), "ROUTE 1", f_big, (255, 255, 255, 255), (20, 70, 30, 220))
    label(d, (230, y_split + 40), "PALLET TOWN", f_big, (255, 255, 255, 255), (150, 30, 30, 220))
    out = Image.alpha_composite(im, over).convert("RGB")
    # legend strip
    strip = Image.new("RGB", (out.width, 150), (24, 28, 44))
    sd = ImageDraw.Draw(strip)
    items = [("NPC", (60, 140, 255), "c"), ("Placa", (250, 250, 250), "s"), ("Item", (255, 215, 40), "t"), ("Prédio / porta", (235, 70, 60), "c"),
             ("Gatilho de história", (255, 170, 40), "r"), ("Área de encontro selvagem", (80, 220, 80), "r")]
    fb = ImageFont.truetype(FONT, 26)
    x = 24
    for name, col, shape in items:
        if shape == "c":
            sd.ellipse([x, 30, x + 24, 54], fill=col, outline="white", width=2)
        elif shape == "s":
            sd.rectangle([x, 30, x + 24, 54], fill=col, outline=(30, 30, 30), width=2)
        elif shape == "t":
            sd.polygon([(x + 12, 28), (x + 25, 56), (x - 1, 56)], fill=col)
        else:
            sd.rectangle([x, 30, x + 24, 54], outline=col, width=3)
        sd.text((x + 34, 42), name, font=fb, fill="white", anchor="lm")
        x += 34 + int(sd.textlength(name, font=fb)) + 36
    sd.text((24, 105), f"Escala: 20 px = 1 m  ·  Norte para cima  ·  {legend['npc']} NPCs, {legend['sign']} placas, {legend['item']} itens, "
            f"{legend['building']} prédios, {legend['trigger']} gatilhos, {legend['wild']} áreas selvagens", font=ImageFont.truetype(FONT, 22), fill=(190, 200, 225), anchor="lm")
    final = Image.new("RGB", (out.width, out.height + strip.height))
    final.paste(out, (0, 0))
    final.paste(strip, (0, out.height))
    final.save(dst)
    print("wrote", dst, final.size, legend)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
