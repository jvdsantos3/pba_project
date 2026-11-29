@tool
extends Node3D




const BASE: = "res://assets/models/gym_kit/"
const DORMANT: = Color(0.227, 0.204, 0.063)


@export var arena_size: = Vector2(15.0, 10.0)
@export var band: = 0.6
@export var lift: = 0.02


func _ready() -> void :
	_rebuild()


func _rebuild() -> void :
	if not is_inside_tree():
		return
	for c in get_children():
		remove_child(c)
		c.free()
	var hx: = arena_size.x * 0.5
	var hz: = arena_size.y * 0.5

	_corner("RingCornerNW", Vector3( - hx, lift, - hz), -90.0)
	_corner("RingCornerNE", Vector3(hx, lift, - hz), 180.0)
	_corner("RingCornerSW", Vector3( - hx, lift, hz), 0.0)
	_corner("RingCornerSE", Vector3(hx, lift, hz), 90.0)

	var rx: = arena_size.x - 2.0
	var rz: = arena_size.y - 2.0
	_run("RingN", Vector3(0, lift, - hz + band * 0.5), 0.0, rx)
	_run("RingS", Vector3(0, lift, hz - band * 0.5), 0.0, rx)
	_run("RingW", Vector3( - hx + band * 0.5, lift, 0), 90.0, rz)
	_run("RingE", Vector3(hx - band * 0.5, lift, 0), 90.0, rz)


func _corner(n: String, pos: Vector3, rot_deg: float) -> void :
	var inst: = _place("conduit_corner", n, pos, rot_deg)
	inst.scale = Vector3.ONE


func _run(n: String, pos: Vector3, rot_deg: float, length: float) -> void :
	var inst: = _place("conduit", n, pos, rot_deg)
	inst.scale = Vector3(length, 1.0, 1.0)


func _place(model: String, n: String, pos: Vector3, rot_deg: float) -> Node3D:
	var inst: Node3D = load(BASE + model + ".glb").instantiate()
	inst.name = n
	add_child(inst)
	inst.position = pos
	inst.rotation_degrees.y = rot_deg
	var strip: = inst.find_child("Strip", true, false) as MeshInstance3D
	if strip != null:
		for i in strip.mesh.get_surface_count():
			var m: = strip.get_active_material(i)
			if m is StandardMaterial3D:
				var d: StandardMaterial3D = m.duplicate()
				d.emission_energy_multiplier = 0.0
				d.albedo_color = DORMANT
				strip.set_surface_override_material(i, d)
	return inst
