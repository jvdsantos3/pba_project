"""Writes the three Cerulean Cave floors (scenes/interiors/cerulean_cave/CeruleanCave{1F,2F,B1F}.tscn).

Scaffolding: the scenes were generated once from the Seafoam room pattern (Room, ladder props, stair doors, spawn
markers, one wild SpawnZone) and are edited by hand afterwards. Do not run this again over edited scenes.
Run: python tools/gen_cave_rooms.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "scenes", "interiors", "cerulean_cave")
SET = "res://scenes/interiors/cerulean_cave_interiors.tscn"

# name: room centre x in the set, size, floor band texture, stairs and markers (local x, z, facing: 3 = up)
FLOORS = {
    "CeruleanCave1F": dict(cx=0.0, size=(20.0, 14.0), band="cave_band_1f",
        down=("CcStairDown", (6.0, -3.0), "cc_2f_up"), up=None,
        markers=[("cc_1f_in", (0.0, 4.5)), ("cc_1f_down", (6.0, -1.9))], exit=True, zone=(-3.0, 0.0)),
    "CeruleanCave2F": dict(cx=56.0, size=(20.0, 14.0), band="cave_band_b1f",
        down=("CcStairDown", (6.0, -3.0), "cc_b1f_up"), up=("CcStairUp", (-6.0, -3.0), "cc_1f_down"),
        markers=[("cc_2f_up", (-6.0, -1.9)), ("cc_2f_down", (6.0, -1.9))], exit=False, zone=(0.0, 2.0)),
    "CeruleanCaveB1F": dict(cx=112.0, size=(24.0, 16.0), band="cave_band_b2f",
        down=None, up=("CcStairUp", (-8.0, -4.0), "cc_2f_down"),
        markers=[("cc_b1f_up", (-8.0, -2.9))], exit=False, zone=(-4.0, 3.5)),
}

HEADER = """[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/room.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/cave_floor_slate.png" id="2"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/{band}.png" id="3"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/cave_wall.png" id="4"]
[ext_resource type="Script" path="res://scripts/prop.gd" id="5"]
[ext_resource type="Script" path="res://scripts/interiors/prop_model.gd" id="6"]
[ext_resource type="PackedScene" path="res://scenes/door.tscn" id="7"]
[ext_resource type="Script" path="res://scripts/spawn_point.gd" id="8"]
[ext_resource type="Script" path="res://scripts/spawn_zone.gd" id="9"]

[node name="{name}" type="Node3D"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {cx}, 0, 0)
metadata/music = "music/indoors"
metadata/env = "res://resources/look/cave_env.tres"
metadata/sun_scale = 0.0
metadata/field = "rock"

[node name="Room" type="Node3D" parent="."]
script = ExtResource("1")
size = Vector2({w}, {h})
floor_texture = ExtResource("2")
floor_band_texture = ExtResource("3")
wall_texture = ExtResource("4")
wall_tint = Color(0, 0, 0, 1)
exit_width = 0.0

[node name="Props" type="Node3D" parent="."]
"""


def tf(x, y, z):
    return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)" % (x, y, z)


def prop_model(name, pos, model, scale, y=0.0, stretch=None):
    s = '\n[node name="%s" type="Node3D" parent="Props"]\ntransform = %s\nscript = ExtResource("6")\nbase = "res://assets/models/"\nmodel = "%s"\nmodel_scale = %g\n' % (name, tf(pos[0], y, pos[1]), model, scale)
    if stretch:
        s += "model_stretch = Vector3(1, %g, 1)\n" % stretch
    return s + "collide = false\n"


def door(name, pos, scene, spawn):
    return '\n[node name="%s" parent="." instance=ExtResource("7")]\ntransform = %s\ntarget_scene = "%s"\ntarget_spawn = "%s"\n' % (name, tf(pos[0], 0, pos[1]), scene, spawn)


def marker(name, pos):
    return '\n[node name="%s" type="Marker3D" parent="."]\ntransform = %s\nscript = ExtResource("8")\nfacing = 3\n' % (name, tf(pos[0], 0, pos[1]))


def build(name, f):
    w, h = f["size"]
    s = HEADER.format(name=name, cx=f["cx"], w=w, h=h, band=f["band"])
    if f["down"]:
        _, pos, _ = f["down"]
        s += '\n[node name="StairDownShadow" type="Node3D" parent="Props"]\ntransform = %s\nscript = ExtResource("5")\nshape = 1\nsize = Vector3(1.3, 0.02, 1.3)\ncolor = Color(0.04, 0.04, 0.045, 1)\ncollide = false\n' % tf(pos[0], 0.01, pos[1])
        s += prop_model("StairDownHole", pos, "hgss/seafoam/stair_hole", 0.9, -0.48, 0.35)
        s += prop_model("StairDownDown", pos, "hgss/seafoam/ladder_down", 0.45, -0.4)
    if f["up"]:
        _, pos, _ = f["up"]
        s += prop_model("StairUpLadder", pos, "hgss/seafoam/ladder_up", 0.45)
    s += '\n[node name="Lamp0" type="OmniLight3D" parent="."]\ntransform = %s\nlight_color = Color(0.78, 0.84, 1, 1)\nlight_energy = 2.0\nlight_size = 0.5\nshadow_enabled = true\nomni_range = 10.0\n' % tf(-w / 4, 1.8, 0)
    s += '\n[node name="Lamp1" type="OmniLight3D" parent="."]\ntransform = %s\nlight_color = Color(0.78, 0.84, 1, 1)\nlight_energy = 2.0\nlight_size = 0.5\nshadow_enabled = true\nomni_range = 10.0\n' % tf(w / 4, 1.8, 0)
    zx, zz = f["zone"]
    s += '\n[node name="CaveZone" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("9")\nencounter_table = "res://data/encounters/cerulean_cave.json"\nsize = Vector2(8, 6)\nmax_alive = 2\nroam_radius = 4.0\n' % tf(zx, 0, zz)
    if f["down"]:
        n, pos, spawn = f["down"]
        s += door(n, pos, SET, spawn)
    if f["up"]:
        n, pos, spawn = f["up"]
        s += door(n, pos, SET, spawn)
    for n, pos in f["markers"]:
        s += marker(n, pos)
    if f["exit"]:
        s += door("ExitDoor", (0.0, h / 2 - 1.44), "res://scenes/world/overworld.tscn", "ce_cave_exit")
    return s


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, f in FLOORS.items():
        with open(os.path.join(OUT, name + ".tscn"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(build(name, f))
        print("wrote", name)
