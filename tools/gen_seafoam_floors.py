"""Writes the three new Seafoam floors (scenes/interiors/seafoam/SeafoamB2F.tscn, SeafoamB3F.tscn, SeafoamB4F.tscn).

Scaffolding: the scenes were generated once from the Seafoam room pattern (Room, ladder props, stair doors, spawn markers,
one wild SpawnZone) and are edited by hand afterwards (puzzle, river, platform). Do not run this again over edited scenes.
Run: python tools/gen_seafoam_floors.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "scenes", "interiors", "seafoam")
SET = "res://scenes/interiors/seafoam_interiors.tscn"

# facing: 0 down, 1 left, 2 right, 3 up
FLOORS = {
    "SeafoamB2F": dict(cx=168.0, size=(21.6, 14.4), band="cave_band_sf_east",
        up=("SfStairUp", (-9.45, 0.45), "sf_b1f_down"), down=("SfStairDown", (9.45, 0.45), "sf_b3f_up"),
        markers=[("sf_b2f_up", (-8.15, 0.45), 2), ("sf_b2f_down", (8.15, 0.45), 1)], zone=(-5.5, 4.6, 5.0, 4.0)),
    "SeafoamB3F": dict(cx=224.0, size=(22.0, 14.0), band="cave_band_sf_west",
        up=("SfStairUp", (-9.0, 0.0), "sf_b2f_down"), down=("SfStairDown", (8.5, 0.0), "sf_b4f_up"),
        markers=[("sf_b3f_up", (-7.7, 0.0), 2), ("sf_b3f_down", (7.2, 0.0), 1)], zone=(-6.5, 4.5, 5.0, 4.0)),
    "SeafoamB4F": dict(cx=280.0, size=(38.0, 28.0), band="cave_band_sf_b1f",
        up=("SfStairUp", (-16.0, 9.6), "sf_b3f_down"), down=None,
        markers=[("sf_b4f_up", (-14.7, 9.6), 2)], zone=(-15.0, 3.5, 5.0, 4.0)),
}

HEADER = """[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/room.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/cave_floor_ice.png" id="2"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/{band}.png" id="3"]
[ext_resource type="Texture2D" path="res://assets/textures/interior/cave_wall.png" id="4"]
[ext_resource type="Script" path="res://scripts/prop.gd" id="5"]
[ext_resource type="Script" path="res://scripts/interiors/prop_model.gd" id="6"]
[ext_resource type="PackedScene" path="res://scenes/door.tscn" id="7"]
[ext_resource type="Script" path="res://scripts/spawn_point.gd" id="8"]
[ext_resource type="Script" path="res://scripts/spawn_zone.gd" id="9"]

[node name="{name}" type="Node3D"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {cx}, 0, 0)
metadata/music = "music/viridian_forest"
metadata/env = "res://resources/look/seafoam_env.tres"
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


def door(name, pos, spawn):
    return '\n[node name="%s" parent="." instance=ExtResource("7")]\ntransform = %s\ntarget_scene = "%s"\ntarget_spawn = "%s"\n' % (name, tf(pos[0], 0, pos[1]), SET, spawn)


def marker(name, pos, facing):
    return '\n[node name="%s" type="Marker3D" parent="."]\ntransform = %s\nscript = ExtResource("8")\nfacing = %d\n' % (name, tf(pos[0], 0, pos[1]), facing)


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
    for i, x in enumerate((-w / 4, w / 4)):
        s += '\n[node name="Lamp%d" type="OmniLight3D" parent="."]\ntransform = %s\nlight_color = Color(0.82, 0.88, 1, 1)\nlight_energy = 2.2\nlight_size = 0.5\nshadow_enabled = true\nomni_range = 9.0\n' % (i, tf(x, 1.8, 0))
    zx, zz, zw, zh = f["zone"]
    s += '\n[node name="WildZone" type="Node3D" parent="."]\ntransform = %s\nscript = ExtResource("9")\nencounter_table = "res://data/encounters/seafoam.json"\nsize = Vector2(%g, %g)\nmax_alive = 2\nroam_radius = 2.0\n' % (tf(zx, 0, zz), zw, zh)
    if f["up"]:
        n, pos, spawn = f["up"]
        s += door(n, pos, spawn)
    if f["down"]:
        n, pos, spawn = f["down"]
        s += door(n, pos, spawn)
    for n, pos, facing in f["markers"]:
        s += marker(n, pos, facing)
    return s


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, f in FLOORS.items():
        with open(os.path.join(OUT, name + ".tscn"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(build(name, f))
        print("wrote", name)
