@tool
extends Node3D







const Props: = preload("res://scripts/world/props.gd")



const CAVE_ROCK: = preload("res://resources/look/cave_rock.tres")




const PALETTE: = {

	"wood": Color(0.74, 0.54, 0.32), 
	"woodDark": Color(0.52, 0.36, 0.22), 
	"carpet": Color(0.34, 0.6, 0.45), 
	"carpetBlue": Color(0.34, 0.44, 0.68), 
	"carpetDarker": Color(0.26, 0.44, 0.36), 
	"plant": Color(0.3, 0.58, 0.3), 
	"lamp": Color(0.95, 0.88, 0.68), 


	"dirt": Color(0.561, 0.573, 0.58), 
	"grass": Color(0.463, 0.49, 0.471), 

	"M_Week2": Color(0.72, 0.73, 0.76), 
	"M_FloorGrey": Color(0.6, 0.63, 0.66), 
	"M_SolidGrey": Color(0.66, 0.68, 0.71), 
	"M_SolidDarkGrey": Color(0.33, 0.36, 0.4), 
	"M_SolidDarkGrey_4": Color(0.3, 0.33, 0.37), 
	"M_SolidDarkerGrey": Color(0.21, 0.23, 0.26), 
	"M_SolidBlack": Color(0.11, 0.12, 0.14), 
	"M_SolidBlack_3": Color(0.13, 0.14, 0.16), 
	"M_Glass": Color(0.72, 0.88, 0.94), 
	"M_BookRed": Color(0.72, 0.26, 0.24), 
	"M_BookBlue": Color(0.28, 0.42, 0.72), 
	"M_BookGreen": Color(0.3, 0.6, 0.38), 
	"M_DeskTeal": Color(0.3, 0.62, 0.6), 
	"M_DeskTeal_1": Color(0.26, 0.56, 0.55), 
	"M_DeskDrawerBlue": Color(0.34, 0.46, 0.7), 
	"M_DeskKnobGold": Color(0.85, 0.7, 0.3), 
	"M_CupCream": Color(0.94, 0.92, 0.84), 
	"M_PencilYellow": Color(0.92, 0.78, 0.28), 
	"M_EraserPink": Color(0.9, 0.6, 0.65), 
	"M_PicturePinRed": Color(0.8, 0.28, 0.24), 
	"M_PictureFrameBrown": Color(0.52, 0.36, 0.22), 
	"M_PictureStringGrey": Color(0.55, 0.55, 0.58), 
	"M_CardboardBrown": Color(0.72, 0.56, 0.36), 
	"M_PokemonTableGreen": Color(0.34, 0.66, 0.44), 
}

@export var base: = "res://assets/models/kenney/":
	set(v):
		base = v
		_rebuild()
@export var model: = "furniture/bedSingle":
	set(v):
		model = v
		_rebuild()
@export var rot: = 0.0:
	set(v):
		rot = v
		_rebuild()
@export var model_scale: = 1.0:
	set(v):
		model_scale = v
		_rebuild()



@export var model_stretch: = Vector3.ONE:
	set(v):
		model_stretch = v
		_rebuild()



@export var model_uv_scale: = Vector2.ONE:
	set(v):
		model_uv_scale = v
		_rebuild()
@export var collide: = true:
	set(v):
		collide = v
		_rebuild()


@export var fade_when_blocking: = false:
	set(v):
		fade_when_blocking = v
		_rebuild()

@export var emission: = 0.0:
	set(v):
		emission = v
		_rebuild()

@export var rock: = false:
	set(v):
		rock = v
		_rebuild()


@export var billboard: = false:
	set(v):
		billboard = v
		_rebuild()


@export var carpet_color: = Color(0, 0, 0, 0):
	set(v):
		carpet_color = v
		_rebuild()


@export var leaf_color: = Color(0, 0, 0, 0):
	set(v):
		leaf_color = v
		_rebuild()



@export var requires_flag: = ""

@export var hidden_by_flag: = ""



@export var arena_clear: = false

var arena_hidden: = false



@export var water_disc: = Vector3.ZERO:
	set(v):
		water_disc = v
		_rebuild()
const WATER_MAT: = preload("res://resources/look/water.tres")


func _ready() -> void :
	if not Engine.is_editor_hint() and not _flags_allow():
		queue_free()
		return
	if arena_clear:
		add_to_group("arena_clear")
	var _p1: = Time.get_ticks_usec()
	_build()
	if fade_when_blocking and not Engine.is_editor_hint():
		_register_fader()
	P1Prof.acc("interior furniture build (.glb -> props)", Time.get_ticks_usec() - _p1)



func _flags_allow() -> bool:
	var g: = get_node_or_null("/root/Game")
	if g == null:
		return true
	if requires_flag != "" and not g.flags.get(requires_flag, false):
		return false
	if hidden_by_flag != "" and g.flags.get(hidden_by_flag, false):
		return false
	return true



func arena_rect() -> Rect2:
	var inst: = get_node_or_null("_gen_model")
	if inst == null:
		return Rect2(global_position.x, global_position.z, 0.0, 0.0)
	var bb: = Props.bounds(inst)
	return Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)




func arena_hide(on: bool) -> void :
	if on == arena_hidden:
		return
	arena_hidden = on
	for c in get_children():
		if c is CollisionObject3D:
			if on:
				c.set_meta("arena_layer", c.collision_layer)
				c.collision_layer = 0
			else:
				c.collision_layer = int(c.get_meta("arena_layer", 1))
	for mi in Props.meshes(self):
		if mi is GeometryInstance3D:
			create_tween().tween_property(mi, "transparency", 1.0 if on else 0.0, 0.25)


func _rebuild() -> void :
	if is_inside_tree():
		_build()


func _build() -> void :
	for c in get_children():
		remove_child(c)
		c.free()
	if model.is_empty():
		return
	var off: = _footprint_offset(base + model + ".glb")
	var pal: = PALETTE.duplicate()
	if carpet_color.a > 0.0:
		pal["carpet"] = carpet_color
	if leaf_color.a > 0.0:
		pal["grass"] = leaf_color
		pal["leafsGreen"] = leaf_color
		pal["leafsDark"] = leaf_color.darkened(0.3)
	if rock:

		pal["dirt"] = CAVE_ROCK
		pal["grass"] = CAVE_ROCK
	var inst: = Props.place(self, model, global_position - off, {
		"root": base, 
		"rot": rot, 
		"scale": model_scale, 
		"palette": pal, 
		"billboard": billboard, 
		"sway": 0.0, 
		"collide": "box" if collide else "", 


		"stylize": not base.ends_with("gym_kit/"), 
	})
	if model_stretch != Vector3.ONE:
		inst.scale = Vector3.ONE * model_scale * model_stretch
	inst.name = "_gen_model"
	if model_uv_scale != Vector2.ONE:
		_uv_scale(inst)
	if emission > 0.0:
		_glow(inst)
	if water_disc.x > 0.0:
		var plane: = PlaneMesh.new()
		plane.size = Vector2(water_disc.x, water_disc.z)
		var water: = MeshInstance3D.new()
		water.name = "_gen_water"
		water.mesh = plane
		water.material_override = WATER_MAT
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.position = Vector3(0.0, water_disc.y, 0.0)
		water.rotation.y = deg_to_rad(rot)
		add_child(water)





func _footprint_offset(path: String) -> Vector3:
	var scene: = load(path) as PackedScene
	if scene == null:
		return Vector3.ZERO
	var probe: Node3D = scene.instantiate()
	add_child(probe)
	probe.transform = Transform3D.IDENTITY
	probe.scale = Vector3.ONE * model_scale * model_stretch
	probe.rotation_degrees.y = rot
	var box: = Props.bounds(probe)
	remove_child(probe)
	probe.free()
	return Vector3(box.get_center().x, box.position.y, box.get_center().z) - global_position






func _register_fader() -> void :
	var inst: = get_node_or_null("_gen_model") as Node3D
	if inst == null:
		return
	var meshes: = Props.meshes(inst)
	if meshes.is_empty():
		return
	var bb: = Props.bounds(inst)
	var rect: = Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)
	set_meta("geoms", meshes)
	set_meta("rect", rect)
	set_meta("height", bb.size.y)
	Props.register_fader(self, rect)




func _uv_scale(inst: Node3D) -> void :
	for mi: MeshInstance3D in Props.meshes(inst):
		for i in mi.mesh.get_surface_count():
			var m: = mi.get_active_material(i)
			if not m is StandardMaterial3D:
				continue
			var dup: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
			dup.uv1_scale = Vector3(model_uv_scale.x, model_uv_scale.y, 1.0)
			mi.set_surface_override_material(i, dup)


func _glow(inst: Node3D) -> void :
	for mi: MeshInstance3D in Props.meshes(inst):
		for i in mi.mesh.get_surface_count():
			var m: = mi.get_active_material(i)
			if not m is ShaderMaterial:
				continue
			var n: = String(m.resource_name).to_lower()
			if not (n.contains("screen") or n.contains("glass") or n.contains("lamp") or n.contains("neon")):
				continue
			var dup: ShaderMaterial = m.duplicate()
			dup.set_shader_parameter("emission_color", Color(0.75, 0.9, 1.0, 1.0))
			dup.set_shader_parameter("emission_energy", emission)
			mi.set_surface_override_material(i, dup)
