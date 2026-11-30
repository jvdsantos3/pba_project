"""Writes scenes/interiors/seafoam/SeafoamB2F.tscn (features seafoam-b2f-visuals and seafoam-b2f-rework).

The room is COLS x ROWS cells of 0.9 m centred on the room origin, with a two-cell ring of kit wall pieces just outside it
(wall_env_<exposed sides n,s,e,w>[_hi], wall_envd_* corners, rock_fill). The ring and the inner walls do not collide:
the Room walls, the invisible Edge blocks and the invisible Solid blocks do. Three chambers (CHAMBERS) side by side
are separated by inner walls with one gate each; every chamber is a strength_puzzle.gd node.
Run: python tools/gen_b2f_walls.py   (rewrites the whole scene)
"""
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCENE = os.path.join(ROOT, "scenes", "interiors", "seafoam", "SeafoamB2F.tscn")
COLS, ROWS, T = 36, 24, 0.9
HALF_X, HALF_Z = COLS * T / 2, ROWS * T / 2
STAIR_ROW = ROWS // 2                      # the stairs sit on this row, 1.5 cells from the west / east wall
STAIR_X = HALF_X - 1.5 * T

# Chambers west to east, designed and proved solvable with a push search (see tools/checks/seafoam_harness.gd). Cells are (column, row).
# Dividers at columns 9, 19 and 29 each hold one gate; the chamber before a divider owns its gate, switch and hole.
ALL_CHAMBERS = [
    {"gate": (9, 18), "switch": (1, 20), "flag": "sf_b2f_switch_1", "hole": (2, 5), "hole_flag": "sf_b2f_hole_1",
     "boulders": [((5, 16), ""), ((2, 4), "hidden_by:sf_b2f_hole_1")],
     "solid": [(1, 1), (1, 2), (2, 1), (2, 2), (3, 8), (3, 9), (3, 14), (3, 15), (4, 14), (4, 20), (4, 21), (4, 22), (5, 9), (6, 9), (6, 10), (6, 15),
               (6, 16), (6, 17), (6, 18), (6, 19), (7, 15), (7, 16), (7, 17), (7, 19), (7, 20)]},
    {"gate": (19, 5), "switch": (16, 11), "flag": "sf_b2f_switch_2", "hole": (15, 18), "hole_flag": "sf_current_1",
     "boulders": [((17, 3), ""), ((11, 15), "hidden_by:sf_current_1")],
     "solid": [(10, 9), (10, 10), (10, 22), (11, 6), (11, 9), (11, 10), (11, 11), (11, 20), (11, 21), (11, 22), (12, 6), (12, 7), (12, 8), (12, 17), (12, 22),
               (13, 7), (13, 8), (13, 9), (14, 8), (16, 14), (17, 9), (17, 14), (17, 18), (17, 21), (17, 22), (18, 9), (18, 14), (18, 21), (18, 22)]},
    {"gate": (29, 12), "switch": (28, 15), "flag": "sf_b2f_switch_3", "hole": (21, 14), "hole_flag": "sf_current_2",
     "boulders": [((26, 7), ""), ((23, 9), ""), ((20, 11), "hidden_by:sf_current_2")],
     "solid": [(20, 9), (20, 10), (21, 7), (21, 9), (21, 10), (22, 7), (22, 22), (23, 7), (23, 14), (23, 19), (23, 21), (23, 22), (24, 4), (24, 14), (24, 19),
               (24, 21), (25, 14), (26, 9), (27, 7), (27, 8), (27, 9), (27, 10), (28, 1), (28, 2), (28, 3), (28, 7), (28, 8)]},
]
ACTIVE = 3                                 # how many chambers the scene holds (the rework adds them one task at a time)
CHAMBERS = ALL_CHAMBERS[:ACTIVE]
DIVIDERS = [9, 19, 29][:ACTIVE]
OBSTACLES = [c for ch in CHAMBERS for c in ch["solid"]]


def centre(c, r):
    return (-HALF_X + (c + 0.5) * T, -HALF_Z + (r + 0.5) * T)


def ring_model(c, r):
    """Kit model for the ring cell (c, r); cells lie outside 0..COLS-1 x 0..ROWS-1, up to two cells away."""
    west, east = c < 0, c >= COLS
    north, south = r < 0, r >= ROWS
    d_c = -c - 1 if west else (c - COLS if east else 0)       # 0 = adjacent layer, 1 = back layer
    d_r = -r - 1 if north else (r - ROWS if south else 0)
    hi = "_hi" if max(d_c, d_r) == 1 else ""
    if (west or east) and (north or south):                   # corner block
        v = "s" if north else "n"
        h = "e" if west else "w"
        if d_c == 0 and d_r == 0:
            return "wall_env_%s%s" % (v, h)                    # inner corner
        if d_c == 1 and d_r == 1:
            return "wall_envd_%s%s_hi" % (v, h)                # outer corner
        return "wall_env_%s_hi" % (h if d_r == 0 else v)       # edge cell of the block, back layer
    if north:
        return "wall_env_s" + hi
    if south:
        return "wall_env_n" + hi
    if west:
        return "wall_env_e" + hi
    return "wall_env_w" + hi


SEED = 20261130
# Kit pieces that can stand in for a straight wall piece of the same exposure (same footprint and side).
ALTERNATIVES = {
    "wall_env_n": ["wall_tier_n", "wall_env_n"], "wall_env_s": ["wall_tier_s", "wall_env_s"],
    "wall_env_e": ["wall_tier_e", "wall_env_e"], "wall_env_w": ["wall_tier_w", "wall_env_w"],
    "wall_env_n_hi": ["rock_fill", "wall_env_n_hi"], "wall_env_s_hi": ["rock_fill", "wall_env_s_hi"],
    "wall_env_e_hi": ["rock_fill", "wall_env_e_hi"], "wall_env_w_hi": ["rock_fill", "wall_env_w_hi"],
    "wall_env_ew_hi": ["wall_env_ew", "rock_fill", "wall_env_ew_hi"], "wall_env_ns_hi": ["wall_env_ns", "rock_fill", "wall_env_ns_hi"],
}


def vary(models, line_of):
    """models: {cell: model}; line_of(cell) -> (line id, position along the line). Swaps pieces for kit alternatives by a fixed
    seed, then breaks every run of more than three identical neighbours on a line."""
    rng = random.Random(SEED)
    out = dict(models)
    for cell in sorted(out):
        options = ALTERNATIVES.get(out[cell])
        if options and rng.random() < 0.45:
            out[cell] = rng.choice(options)
    lines = {}
    for cell in out:
        line, pos = line_of(cell)
        lines.setdefault(line, []).append((pos, cell))
    for line, items in lines.items():
        items.sort()
        run = 0
        prev = None
        for pos, cell in items:
            if out[cell] == prev:
                run += 1
            else:
                run = 1
            prev = out[cell]
            if run > 3:
                base = models[cell]
                options = [m for m in ALTERNATIVES.get(base, []) if m != out[cell]]
                if options:
                    out[cell] = options[0]
                    prev = out[cell]
                    run = 1
    return out


def gates():
    return [tuple(ch["gate"]) for ch in CHAMBERS]


def solid_cells():
    """Cells of the inner walls (gates excluded) and of the extra obstacles."""
    out = set()
    for col in DIVIDERS:
        for r in range(ROWS):
            out.add((col, r))
    out -= set(gates())
    out |= set(tuple(o) for o in OBSTACLES)
    return out


def exposure_model(cell, walls):
    """wall_env_<exposed sides>_hi for a solid cell; a side is exposed when its neighbour is not a wall (the ring counts as wall)."""
    c, r = cell
    ring = lambda cc, rr: not (0 <= cc < COLS and 0 <= rr < ROWS)
    letters = ""
    for letter, (dc, dr) in (("n", (0, -1)), ("s", (0, 1)), ("e", (1, 0)), ("w", (-1, 0))):
        nc, nr = c + dc, r + dr
        if not (ring(nc, nr) or (nc, nr) in walls):
            letters += letter
    return ("wall_env_%s_hi" % letters) if letters else "rock_fill"


def levels():
    rows = []
    walls = solid_cells()
    gate_set = set(gates())            # gate tiles carry level 2 so that a boulder never crosses a gate
    for r in range(ROWS):
        row = ""
        for c in range(COLS):
            row += "#" if (c in (0, COLS - 1) or r in (0, ROWS - 1) or (c, r) in walls) else ("2" if (c, r) in gate_set else "3")
        rows.append(row)
    return rows


def prop_box(name, x, y, z, sx, sy, sz, visible=False, color="Color(0, 0, 0, 1)", parent="Props"):
    return ('\n[node name="%s" type="Node3D" parent="%s"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)\n%sscript = ExtResource("5")\n'
            'size = Vector3(%g, %g, %g)\ncolor = %s\n') % (name, parent, x, y, z, "" if visible else "visible = false\n", sx, sy, sz, color)


def model_prop(name, x, y, z, model, scale, parent="Props", extra=""):
    return ('\n[node name="%s" type="Node3D" parent="%s"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)\nscript = ExtResource("6")\n'
            'base = "res://assets/models/"\nmodel = "%s"\nmodel_scale = %g\n%scollide = false\n') % (name, parent, x, y, z, model, scale, extra)


def hole_props(tag, c, r):
    x, z = centre(c, r)
    return (('\n[node name="%sShadow" type="Node3D" parent="Props"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0.01, %g)\nscript = ExtResource("5")\n'
             'shape = 1\nsize = Vector3(1.3, 0.02, 1.3)\ncolor = Color(0.04, 0.04, 0.045, 1)\ncollide = false\n') % (tag, x, z)
            + model_prop(tag + "Pit", x, -0.48, z, "hgss/seafoam/stair_hole", 0.9, extra="model_stretch = Vector3(1, 0.35, 1)\n"))


def solid_blocks():
    """Invisible collision blocks for the solid cells: vertical runs of one column merged into one box."""
    out = ""
    walls = solid_cells()
    for c in range(COLS):
        r = 0
        while r < ROWS:
            if (c, r) in walls:
                r2 = r
                while (c, r2 + 1) in walls:
                    r2 += 1
                x, z0 = centre(c, r)
                _, z1 = centre(c, r2)
                out += prop_box("Solid_%d_%d_%d" % (c, r, r2), x, 1.1, (z0 + z1) / 2, T, 2.2, (r2 - r + 1) * T)
                r = r2 + 1
            else:
                r += 1
    return out


def build_puzzle(i, ch):
    out = '\n[node name="StrengthPuzzle%s" type="Node3D" parent="."]\nscript = ExtResource("10")\norigin = Vector2(%g, %g)\n' % (chr(ord("A") + i), -HALF_X, -HALF_Z)
    out += "levels = PackedStringArray(%s)\n" % ", ".join('"%s"' % row for row in levels())
    boulders = ch.get("boulders", [])
    if boulders:
        out += "boulders = PackedVector2Array(%s)\n" % ", ".join("%d, %d" % (b[0][0], b[0][1]) for b in boulders)
        out += "boulder_rules = PackedStringArray(%s)\n" % ", ".join('"%s"' % b[1] for b in boulders)
    out += "switches = PackedVector2Array(%d, %d)\nswitch_flags = PackedStringArray(\"%s\")\n" % (ch["switch"][0], ch["switch"][1], ch["flag"])
    out += "barriers = PackedVector2Array(%d, %d)\nbarrier_switch = PackedInt32Array(0)\n" % (ch["gate"][0], ch["gate"][1])
    out += 'hole = Vector2(%d, %d)\nhole_flag = "%s"\n' % (ch["hole"][0], ch["hole"][1], ch["hole_flag"])
    return out


def build_scene():
    s = '[gd_scene format=3]\n\n'
    resources = [(1, "Script", "res://scripts/room.gd"), (2, "Texture2D", "res://assets/textures/interior/cave_floor_ice.png"),
                 (4, "Texture2D", "res://assets/textures/interior/cave_wall.png"), (5, "Script", "res://scripts/prop.gd"),
                 (6, "Script", "res://scripts/interiors/prop_model.gd"), (7, "PackedScene", "res://scenes/door.tscn"),
                 (8, "Script", "res://scripts/spawn_point.gd"), (9, "Script", "res://scripts/spawn_zone.gd"),
                 (10, "Script", "res://scripts/world/strength_puzzle.gd"), (12, "Script", "res://scripts/interiors/b2f_decor.gd")]
    for rid, kind, path in resources:
        s += '[ext_resource type="%s" path="%s" id="%d"]\n' % (kind, path, rid)
    s += ('\n[node name="SeafoamB2F" type="Node3D"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 168, 0, 0)\n'
          'metadata/music = "music/viridian_forest"\nmetadata/env = "res://resources/look/seafoam_env.tres"\nmetadata/sun_scale = 0.0\nmetadata/field = "rock"\n')
    s += ('\n[node name="Room" type="Node3D" parent="."]\nscript = ExtResource("1")\nsize = Vector2(%g, %g)\nfloor_texture = ExtResource("2")\n'
          'wall_texture = ExtResource("4")\nwall_tint = Color(0, 0, 0, 1)\nexit_width = 0.0\n') % (COLS * T + 3.6, ROWS * T + 3.6)
    s += '\n[node name="Props" type="Node3D" parent="."]\n'
    sz = STAIR_ROW
    zc = centre(0, sz)[1]
    s += ('\n[node name="StairDownShadow" type="Node3D" parent="Props"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0.01, %g)\nscript = ExtResource("5")\n'
          'shape = 1\nsize = Vector3(1.3, 0.02, 1.3)\ncolor = Color(0.04, 0.04, 0.045, 1)\ncollide = false\n') % (STAIR_X, zc)
    s += model_prop("StairDownHole", STAIR_X, -0.48, zc, "hgss/seafoam/stair_hole", 0.9, extra="model_stretch = Vector3(1, 0.35, 1)\n")
    s += model_prop("StairDownDown", STAIR_X, -0.4, zc, "hgss/seafoam/ladder_down", 0.45)
    s += model_prop("StairUpLadder", -STAIR_X, 0, zc, "hgss/seafoam/ladder_up", 0.45)
    for i, ch in enumerate(CHAMBERS):
        s += hole_props("Hole%d" % (i + 1), ch["hole"][0], ch["hole"][1])
    ex, ez = HALF_X + 0.9, HALF_Z + 0.9
    s += prop_box("EdgeNorth", 0, 0.9, -ez, COLS * T + 3.6, 1.8, 1.8)
    s += prop_box("EdgeSouth", 0, 0.9, ez, COLS * T + 3.6, 1.8, 1.8)
    s += prop_box("EdgeWest", -ex, 0.9, 0, 1.8, 1.8, ROWS * T + 3.6)
    s += prop_box("EdgeEast", ex, 0.9, 0, 1.8, 1.8, ROWS * T + 3.6)
    s += solid_blocks()
    for i, (x, shadow) in enumerate([(-HALF_X * 0.65, True), (0.0, False), (HALF_X * 0.65, True)]):
        s += ('\n[node name="Lamp%d" type="OmniLight3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 1.8, 0)\nlight_color = Color(0.82, 0.88, 1, 1)\n'
              'light_energy = 2.2\nlight_size = 0.5\n%somni_range = 12\n') % (i, x, "shadow_enabled = true\n" if shadow else "")
    s += ('\n[node name="WildZone" type="Node3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\nscript = ExtResource("9")\n'
          'encounter_table = "res://data/encounters/seafoam.json"\nsize = Vector2(5, 4)\nmax_alive = 2\nroam_radius = 2.0\n') % (-HALF_X + 6.5, HALF_Z - 3.2)
    s += ('\n[node name="SfStairUp" parent="." instance=ExtResource("7")]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\n'
          'target_scene = "res://scenes/interiors/seafoam_interiors.tscn"\ntarget_spawn = "sf_b1f_down"\n') % (-STAIR_X, zc)
    s += ('\n[node name="SfStairDown" parent="." instance=ExtResource("7")]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\n'
          'target_scene = "res://scenes/interiors/seafoam_interiors.tscn"\ntarget_spawn = "sf_b3f_up"\n') % (STAIR_X, zc)
    s += ('\n[node name="sf_b2f_up" type="Marker3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\nscript = ExtResource("8")\nfacing = 2\n') % (-STAIR_X + 1.3, zc)
    s += ('\n[node name="sf_b2f_down" type="Marker3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\nscript = ExtResource("8")\nfacing = 1\n') % (STAIR_X - 1.3, zc)
    for i, ch in enumerate(CHAMBERS):
        s += build_puzzle(i, ch)
    s += '\n[node name="WallRing" type="Node3D" parent="."]\n'
    ring = {}
    for c in range(-2, COLS + 2):
        for r in range(-2, ROWS + 2):
            if not (0 <= c < COLS and 0 <= r < ROWS):
                ring[(c, r)] = ring_model(c, r)
    # straight runs: top and bottom rows run along x, left and right columns along z
    ring = vary(ring, lambda cell: (("h", cell[1]), cell[0]) if (cell[1] < 0 or cell[1] >= ROWS) else (("v", cell[0]), cell[1]))
    for (c, r), model in sorted(ring.items()):
        x, z = centre(c, r)
        s += model_prop("Wall_%d_%d" % (c + 2, r + 2), x, 0, z, "hgss/seafoam/" + model, 0.9, parent="WallRing")
    s += '\n[node name="IceWall" type="Node3D" parent="."]\n'
    walls = solid_cells()
    inner = {cell: exposure_model(cell, walls) for cell in walls}
    inner = vary(inner, lambda cell: (("v", cell[0]), cell[1]))
    for cell in sorted(walls):
        x, z = centre(*cell)
        s += model_prop("Cell_%d_%d" % cell, x, 0, z, "hgss/seafoam/" + inner[cell], 0.9, parent="IceWall")
    s += '\n[node name="Decor" type="Node3D" parent="."]\nscript = ExtResource("12")\n'
    return s


if __name__ == "__main__":
    with open(SCENE, "w", encoding="utf-8", newline="") as fh:
        fh.write(build_scene())
    print("wrote", SCENE, "ring", (COLS + 4) * (ROWS + 4) - COLS * ROWS, "inner", len(solid_cells()))
