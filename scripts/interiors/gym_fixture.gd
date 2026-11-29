@tool
extends Node3D




const BASE: = "res://assets/models/gym_kit/"
const DORMANT: = Color(0.227, 0.204, 0.063)

@export var model: = "wall_panel":
	set(v):
		model = v
		_rebuild()
@export var model_scale: = 1.0:
	set(v):
		model_scale = v
		_rebuild()

@export var rot: = 0.0:
	set(v):
		rot = v
		_rebuild()

@export var dim_part: = "":
	set(v):
		dim_part = v
		_rebuild()

@export var light_energy: = 0.0:
	set(v):
		light_energy = v
		_rebuild()
@export var light_color: = Color(1.0, 0.93, 0.8):
	set(v):
		light_color = v
		_rebuild()
@export var light_range: = 12.0:
	set(v):
		light_range = v
		_rebuild()


func _ready() -> void :
	_rebuild()


func _rebuild() -> void :
	if not is_inside_tree():
		return
	for c in get_children():
		remove_child(c)
		c.free()
	if model.is_empty():
		return

	var inst: Node3D = load(BASE + model + ".glb").instantiate()
	inst.name = "_gen_model"
	inst.scale = Vector3.ONE * model_scale
	inst.rotation_degrees.y = rot
	add_child(inst)
	if dim_part != "":
		var part: = inst.find_child(dim_part, true, false) as MeshInstance3D
		if part != null:
			for i in part.mesh.get_surface_count():
				var m: = part.get_active_material(i)
				if m is StandardMaterial3D:
					var d: StandardMaterial3D = m.duplicate()
					d.emission_energy_multiplier = 0.0
					d.albedo_color = DORMANT
					part.set_surface_override_material(i, d)
	if light_energy > 0.0:

		var body: = inst.find_child("Body", true, false) as MeshInstance3D
		if body != null:
			for i in body.mesh.get_surface_count():
				var bm: = body.get_active_material(i)
				if bm is StandardMaterial3D:
					var bd: StandardMaterial3D = bm.duplicate()
					bd.emission_enabled = true
					bd.emission = Color(1.0, 0.88, 0.66)
					bd.emission_energy_multiplier = 0.35
					body.set_surface_override_material(i, bd)
		var l: = OmniLight3D.new()
		l.name = "Light"
		l.light_color = light_color
		l.light_energy = light_energy
		l.omni_range = light_range
		l.position = Vector3(0, -0.12, 0)
		add_child(l)
