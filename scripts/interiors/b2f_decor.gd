extends Node3D
# Decoration of the Seafoam B2F (feature seafoam-b2f-visuals): ice crystals and rocks scattered with ProtonScatter along the
# margins of the room, never on the cells the puzzle needs. Everything here is scenery: remove this node and the room still works.
const CRYSTALS: = "res://assets/models/cave_kit/cave-crystals.glb"
const ROCKS: = "res://assets/models/cave_kit/cave-rocks.glb"
const MODS: = "res://addons/proton_scatter/src/modifiers/"
const SEED: = 7
const COUNT: = 44

# Where things may stand: strips along the four walls of the 21.6 x 14.4 m room (x, z, width, depth; room centre = 0,0).
const MARGINS: = [Rect2(-10.8, -7.2, 21.6, 1.8), Rect2(-10.8, 5.4, 21.6, 1.8), Rect2(-10.8, -5.4, 1.8, 10.8), Rect2(9.0, -5.4, 1.8, 10.8)]
# Where nothing may stand: the stairs, the push route of boulder A and the gate corridor, the routes of boulders B and C and the holes.
const KEEP_CLEAR: = [Rect2(-10.8, -1.8, 3.6, 4.5), Rect2(7.2, -1.8, 3.6, 4.5), Rect2(-8.55, -0.9, 9.9, 2.7), Rect2(0.9, -5.4, 9.0, 2.7), Rect2(0.9, 2.7, 9.0, 2.7)]

var scatter: Node3D
var built: = false


func _ready() -> void :
	if not ResourceLoader.exists("res://addons/proton_scatter/src/scatter.gd"):
		return                                   # the add-on is missing: the room stays as it is, without decoration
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
	scatter.rebuild()
	await scatter.build_completed
	built = true


func _shape(ShapeScript, BoxScript, r: Rect2, negative: bool) -> Node3D:
	var node = ShapeScript.new()
	node.name = ("Clear_" if negative else "Margin_") + str(int(r.position.x * 10)) + "_" + str(int(r.position.y * 10))
	node.negative = negative
	var box = BoxScript.new()
	box.size = Vector3(r.size.x, 1.0, r.size.y)
	node.shape = box
	node.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
	return node
