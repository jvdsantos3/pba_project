extends Node3D
# Decoration of the Seafoam B2F (feature seafoam-b2f-visuals): ice crystals and rocks scattered with ProtonScatter along the
# margins of the room, never on the cells the puzzle needs. Everything here is scenery: remove this node and the room still works.
const CRYSTALS: = "res://assets/models/cave_kit/cave-crystals.glb"
const ROCKS: = "res://assets/models/cave_kit/cave-rocks.glb"
const MODS: = "res://addons/proton_scatter/src/modifiers/"
const SEED: = 7
const COUNT: = 110

# Where things may stand: the one-cell border band along the four walls of the 32.4 x 21.6 m room (never puzzle floor) (x, z, width, depth; room centre = 0,0).
const MARGINS: = [Rect2(-16.2, -10.8, 32.4, 0.9), Rect2(-16.2, 9.9, 32.4, 0.9), Rect2(-16.2, -9.9, 0.9, 19.8), Rect2(15.3, -9.9, 0.9, 19.8)]
# Where nothing may stand: the two stair landings.
const KEEP_CLEAR: = [Rect2(-16.2, -1.8, 3.6, 4.5), Rect2(12.6, -1.8, 3.6, 4.5)]

@export var addon_path: = "res://addons/proton_scatter/src/scatter.gd"
var scatter: Node3D
var built: = false


func _ready() -> void :
	if not ResourceLoader.exists(addon_path):
		return                                   # the add-on is missing: the room stays as it is, without decoration
	_atmosphere()
	_build.call_deferred()


func transform_count() -> int:
	if scatter == null or scatter.get("transforms") == null:
		return 0
	return int(scatter.transforms.size())


func _build() -> void :
	var ScatterScript = load("res://addons/proton_scatter/src/scatter.gd")
	var ItemScript = load("res://addons/proton_scatter/src/scatter_item.gd")
	var ShapeScript = load("res://addons/proton_scatter/src/scatter_shape.gd")
	var BoxScript = load("res://addons/proton_scatter/src/shapes/box_shape.gd")
	var StackScript = load("res://addons/proton_scatter/src/stack/modifier_stack.gd")
	scatter = ScatterScript.new()
	scatter.name = "Scatter"
	scatter.global_seed = SEED
	scatter.dbg_disable_thread = true
	scatter.enable_updates_in_game = false
	var stack = StackScript.new()
	var create = load(MODS + "create_inside_random.gd").new()
	create.amount = COUNT
	var rot = load(MODS + "randomize_transforms.gd").new()
	rot.rotation = Vector3(0, 360, 0)
	rot.scale = Vector3(0.45, 0.45, 0.45)
	stack.stack.append(create)
	stack.stack.append(rot)
	scatter.modifier_stack = stack
	add_child(scatter)
	for path in [[CRYSTALS, 70, 0.55], [ROCKS, 30, 0.35]]:
		var item = ItemScript.new()
		item.name = path[0].get_file().get_basename()
		item.source = 1
		item.path = path[0]
		item.proportion = path[1]
		item.source_scale_multiplier = path[2]
		scatter.add_child(item)
	for r in MARGINS:
		scatter.add_child(_shape(ShapeScript, BoxScript, r, false))
	for r in KEEP_CLEAR:
		scatter.add_child(_shape(ShapeScript, BoxScript, r, true))
	for pair in _puzzle_rects():                 # dead corners of the chambers get decoration; the cells the puzzle uses stay clear
		scatter.add_child(_shape(ShapeScript, BoxScript, pair[0], pair[1]))
	scatter.rebuild()
	await scatter.build_completed
	built = true


func _shape(ShapeScript, BoxScript, r: Rect2, negative: bool) -> Node3D:
	var node = ShapeScript.new()
	node.name = ("Clear_" if negative else "Margin_") + str(int(r.position.x * 10)) + "_" + str(int(r.position.y * 10))
	node.negative = negative
	var box = BoxScript.new()
	box.size = Vector3(r.size.x, 0.02, r.size.y)
	node.shape = box
	node.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
	return node


# Low mist, two cold lights, glowing crystals with a small light, and drips near the walls.
func _atmosphere() -> void :
	var mist := MeshInstance3D.new()
	mist.name = "FloorMist"
	mist.set_script(load("res://scripts/interiors/floor_mist.gd"))
	mist.size = Vector2(36.0, 25.2)
	add_child(mist)
	for i in 6:
		var lamp := OmniLight3D.new()
		lamp.name = "BlueLamp%d" % i
		lamp.position = Vector3([-8.1, 8.1, -13.5, 13.5, 0.0, 0.0][i], 1.6, [0.0, 0.0, -6.0, 6.0, -8.0, 8.0][i])
		lamp.light_color = Color(0.62, 0.8, 1.0)
		lamp.light_energy = 1.6
		lamp.omni_range = 9.0
		add_child(lamp)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.55, 0.85, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.4, 0.8, 1.0)
	glow.emission_energy_multiplier = 1.8
	for i in 4:
		var crystal := MeshInstance3D.new()
		crystal.name = "GlowCrystal%d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.22
		cone.height = 0.9
		crystal.mesh = cone
		crystal.material_override = glow
		crystal.position = Vector3([-15.0, 15.0, -15.0, 15.0][i], 0.45, [-9.8, -9.8, 9.8, 9.8][i])
		crystal.rotation = Vector3(0, i * 1.3, 0.08)
		add_child(crystal)
		if i < 2:
			var light := OmniLight3D.new()
			light.name = "GlowLight%d" % i
			light.position = crystal.position + Vector3(0, 0.7, 0)
			light.light_color = Color(0.5, 0.85, 1.0)
			light.light_energy = 0.8
			light.omni_range = 3.5
			add_child(light)
	for i in 4:
		var drip := CPUParticles3D.new()
		drip.name = "Drip%d" % i
		drip.position = Vector3([-10.0, 10.0, -3.0, 4.0][i], 2.2, [-10.2, -10.2, 10.2, 10.2][i])
		drip.amount = 6
		drip.lifetime = 1.1
		drip.direction = Vector3(0, -1, 0)
		drip.spread = 2.0
		drip.initial_velocity_min = 1.0
		drip.initial_velocity_max = 1.5
		drip.gravity = Vector3(0, -6.0, 0)
		var bead := SphereMesh.new()
		bead.radius = 0.025
		bead.height = 0.06
		drip.mesh = bead
		drip.material_override = glow
		add_child(drip)


# Rects (x, z, w, d) from the chamber nodes of this room, with the flag "negative": a 3 x 3 cell keep-clear block around every boulder start,
# switch, gate and hole, and a one-cell patch on every dead corner (floor with a blocked side along each axis) of the chambers.
func _puzzle_rects() -> Array:
	var out := []
	var done := {}
	for pz in get_parent().get_children():
		var sc = pz.get_script()
		if sc == null or not String(sc.resource_path).ends_with("strength_puzzle.gd"):
			continue
		var tile: float = pz.tile
		var specials := [Vector2i(pz.switches[0]), Vector2i(pz.barriers[0]), Vector2i(pz.hole)]
		for b in pz.boulders:
			specials.append(Vector2i(b))
		for c in specials:
			var at: Vector2 = pz.origin + (Vector2(c) + Vector2(0.5, 0.5)) * tile
			out.append([Rect2(at.x - 1.5 * tile, at.y - 1.5 * tile, 3.0 * tile, 3.0 * tile), true])
		if done.is_empty():
			done[0] = true
			for y in range(1, 23):
				for x in range(1, 35):
					var cell := Vector2i(x, y)
					if pz.level(cell) != "3":
						continue
					var vert: bool = pz.level(cell + Vector2i(0, -1)) != "3" or pz.level(cell + Vector2i(0, 1)) != "3"
					var horiz: bool = pz.level(cell + Vector2i(-1, 0)) != "3" or pz.level(cell + Vector2i(1, 0)) != "3"
					if vert and horiz:
						var at: Vector2 = pz.origin + (Vector2(cell) + Vector2(0.5, 0.5)) * tile
						out.append([Rect2(at.x - 0.5 * tile, at.y - 0.5 * tile, tile, tile), false])
	return out
