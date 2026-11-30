"""Writes the wall ring of the Seafoam B2F (feature seafoam-b2f-visuals) into scenes/interiors/seafoam/SeafoamB2F.tscn.

Two layers of kit pieces (assets/models/hgss/seafoam/wall_env_*) on the cells just outside the room rectangle
(24 x 16 cells of 0.9 m, centred on the room origin). The name of a piece lists the sides it shows: wall_env_s is a wall of
the north side (open to the south), wall_env_ew is seen from both sides, wall_env_nsew is an isolated pillar; _hi is the tall
back layer. The pieces do not collide: the Room walls close the room. Re-running replaces the previous WallRing and its
divider/pillar companions.
Run: python tools/gen_b2f_walls.py
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCENE = os.path.join(ROOT, "scenes", "interiors", "seafoam", "SeafoamB2F.tscn")
COLS, ROWS, T = 24, 16, 0.9


def centre(c, r):
    return (-COLS * T / 2 + (c + 0.5) * T, -ROWS * T / 2 + (r + 0.5) * T)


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


def node(name, x, z, model):
    return ('\n[node name="%s" type="Node3D" parent="WallRing"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\n'
            'script = ExtResource("6")\nbase = "res://assets/models/"\nmodel = "hgss/seafoam/%s"\nmodel_scale = 0.9\ncollide = false\n') % (name, x, z, model)


PILLARS = [(5, 3), (5, 4), (6, 3), (16, 7), (17, 7), (16, 9), (17, 9), (8, 12), (9, 12)]
GATE = (11, 8)


def ice_cells():
    cells = set((11, r) for r in range(ROWS) if (11, r) != GATE)
    cells |= set(PILLARS)
    return cells


def exposure_model(cell, walls):
    """wall_env_<exposed sides>_hi for a cell of the divider or a pillar; a side is exposed when its neighbour is not a wall."""
    c, r = cell
    ring = lambda cc, rr: not (0 <= cc < COLS and 0 <= rr < ROWS)          # the ring counts as wall
    letters = ""
    for letter, (dc, dr) in (("n", (0, -1)), ("s", (0, 1)), ("e", (1, 0)), ("w", (-1, 0))):
        nc, nr = c + dc, r + dr
        if not (ring(nc, nr) or (nc, nr) in walls):
            letters += letter
    return ("wall_env_%s_hi" % letters) if letters else "rock_fill"


def ice_node(cell, x, z, model):
    return (
        "\n[node name=%sCell_%d_%d%s type=%sNode3D%s parent=%sIceWall%s]\n" % (chr(34), cell[0], cell[1], chr(34), chr(34), chr(34), chr(34), chr(34))
        + "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 0, %g)\n" % (x, z)
        + 'script = ExtResource(%s6%s)\n' % (chr(34), chr(34))
        + 'base = %sres://assets/models/%s\n' % (chr(34), chr(34))
        + 'model = %shgss/seafoam/%s%s\n' % (chr(34), model, chr(34))
        + "model_scale = 0.9\ncollide = false\n")


def build_ice():
    walls = ice_cells()
    out = "\n[node name=%sIceWall%s type=%sNode3D%s parent=%s.%s]\n" % (chr(34), chr(34), chr(34), chr(34), chr(34), chr(34))
    for cell in sorted(walls):
        x, z = centre(*cell)
        out += ice_node(cell, x, z, exposure_model(cell, walls))
    return out


def build():
    out = '\n[node name="WallRing" type="Node3D" parent="."]\n'
    for c in range(-2, COLS + 2):
        for r in range(-2, ROWS + 2):
            if 0 <= c < COLS and 0 <= r < ROWS:
                continue
            x, z = centre(c, r)
            out += node("Wall_%d_%d" % (c + 2, r + 2), x, z, ring_model(c, r))
    return out


if __name__ == "__main__":
    with open(SCENE, encoding="utf-8", newline="") as fh:
        s = fh.read()
    s = re.sub(r'\n\[node name="WallRing" type="Node3D" parent="\."\]\n.*?(?=\n\[node name="(?!Wall_)|\Z)', "\n", s, flags=re.S)
    s = re.sub(r'\n\[node name="IceWall" type="Node3D" parent="\."\]\n.*?(?=\n\[node name="(?!Cell_)|\Z)', "\n", s, flags=re.S)
    s = s.rstrip("\n") + "\n" + build() + build_ice()
    with open(SCENE, "w", encoding="utf-8", newline="") as fh:
        fh.write(s)
    print("wrote WallRing with", (COLS + 4) * (ROWS + 4) - COLS * ROWS, "pieces and IceWall with", len(ice_cells()), "pieces")
