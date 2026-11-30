"""Coverage check for the Pallet Town translation: every player-visible English text of Pallet Town (data/maps,
the zone and interior scenes, and the story functions of the opening) must have an entry in data/i18n/pt_BR.json.
Exit code 0 when nothing is missing."""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
tr = json.load(open("data/i18n/pt_BR.json", encoding="utf-8"))
missing = []


def need(where, s):
    s = s.strip("\n") if s.endswith("\n") else s
    if s and s not in tr:
        missing.append(f"{where}: {s!r}")


# keep names that are the same in both languages
SAME = {"Lily", "Daisy", "Blue", "Pidgey: Pidge! Pidge!", "Pidgey: Pidge...", "Rattata: Ratta! Rattata!", "PALLET TOWN", "Haha!"}


def need_text(where, s):
    if s not in SAME:
        need(where, s)


d = json.load(open("data/maps/pallet_town.json", encoding="utf-8"))
for n in d["npcs"]:
    need_text("npc", n["name"])
    for l in n.get("lines", []):
        need_text("npc " + n["name"], l)
for s in d["signs"]:
    need_text("sign title", s.get("title", ""))
    for l in s.get("lines", []):
        need_text("sign " + s["name"], l)
for b in d["buildings"]:
    for l in (b.get("door") or {}).get("locked_lines", []):
        need_text("door " + b["id"], l)


def scene_texts(path):
    s = open(path, encoding="utf-8").read()
    for m in re.finditer(r'^(npc_name|owner_name|title) = "([^"]*)"', s, re.M):
        need_text(path + " " + m.group(1), m.group(2).replace("\\'", "'"))
    for m in re.finditer(r'^(lines|talk_lines|after_heal_lines|locked_lines) = PackedStringArray\((.*)\)$', s, re.M):
        for q in re.finditer(r'"((?:[^"\\]|\\.)*)"', m.group(2)):
            need_text(path + " " + m.group(1), q.group(1).replace("\\'", "'").replace("\\n", "\n"))


scene_texts("scenes/world/zones/pallet_town.tscn")
for room in ("PlayerHouse", "RivalHouse", "Lab", "Bedroom"):
    scene_texts(f"scenes/interiors/pallet/{room}.tscn")

# story: string literals of the opening functions that look like sentences
story = open("scripts/story/story.gd", encoding="utf-8").read()
for fn in ("oak_stop", "lab_intro", "parcel_deliver", "pick_starter", "lab_exit", "rival_battle"):
    m = re.search(r"^func %s\(.*?(?=^func )" % fn, story, re.M | re.S)
    body = m.group(0)
    for q in re.finditer(r'"((?:[^"\\]|\\.)*)"', body):
        lit = q.group(1).replace("\\n", "\n").replace("\\'", "'")
        if lit.startswith(("res://", "sfx/", "music/", "[story]", "rival", "starter", "has_", "oak", "parcel", "tut_", "Starter_", "Rival")):
            continue
        if re.search(r"[A-Za-z]{3}", lit) and (" " in lit or lit.endswith(("!", ".", "?"))) and "%" not in lit.replace("%s", "").replace("%d", "") and not lit.startswith("["):
            if lit in ("Check", "Lab", "Pokedex*", "Node3D"):
                continue
            need_text("story." + fn, lit)
# the opening texts that are built with % and the starter questions
for k in ("I see! BULBASAUR", "Ah! CHARMANDER", "Hm! SQUIRTLE"):
    if not any(key.startswith(k) for key in tr):
        missing.append("starter question " + k)

if missing:
    print("MISSING", len(missing))
    for x in missing:
        print("  ", x)
    sys.exit(1)
print("OK every Pallet Town text has a translation")
