extends Node3D

const FLOORS_SCENE: = "res://scenes/interiors/silph_co_interiors.tscn"
const FINALE_SCENE: = "res://scenes/interiors/saffron/SilphFinalFloor.tscn"
@export_range(1, 10) var floor_number: = 1
@export var executive: = false
var npc_name: = "Silph elevator"
const KEYS: = ["silph_key_red", "silph_key_blue", "silph_key_gold"]
var _doors: Array[MeshInstance3D] = []
var _using: = false

func _ready() -> void :
	add_to_group("npc")
	var steel: = _material("res://assets/textures/interior/wall_steel.png", Color(0.72, 0.81, 0.88))
	var wall: = _material("res://assets/textures/interior/wall_lab.png", Color(0.86, 0.93, 0.97))

	_box(Vector3(0, 0, - 0.7), Vector3(3.7, 2.0, 1.2), wall, true)

	for x in [-1.25, 1.25]:
		_box(Vector3(x, 0, 0), Vector3(1.1, 2.0, 0.2), wall, true)
	_box(Vector3(0, 1.42, 0), Vector3(1.4, 0.58, 0.2), wall, true)
	for x in [ - 0.3, 0.3]:
		_doors.append(_box(Vector3(x, 0, 0.13), Vector3(0.59, 1.42, 0.06), steel, true))
	var call: = StandardMaterial3D.new()
	call.albedo_color = Color(0.2, 0.75, 0.9)
	call.emission_enabled = true
	call.emission = call.albedo_color
	_box(Vector3(0.95, 0.8, 0.16), Vector3(0.12, 0.22, 0.08), call, false)

func _material(path: String, tint: Color) -> ShaderMaterial:
	var material: = ShaderMaterial.new()
	material.shader = preload("res://shaders/interior_surface.gdshader")
	material.set_shader_parameter("albedo_tex", load(path))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("tiles_per_meter", 0.5)
	return material

func _box(at: Vector3, size: Vector3, material: Material, collide: bool) -> MeshInstance3D:
	var mesh: = MeshInstance3D.new()
	var cube: = BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = material
	mesh.position = at + Vector3.UP * size.y / 2
	add_child(mesh)
	if collide:
		var body: = StaticBody3D.new()
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		mesh.add_child(body)
	return mesh

func prompt_verb() -> String:
	return "Use"

func prompt_anchor() -> Vector3:
	return global_position + Vector3.UP * 1.7

func destination(number: int) -> String:
	return "silph_%df_lift" % number

func missing_keys() -> PackedStringArray:
	var missing: = PackedStringArray()
	for key in KEYS:
		if Game.state.item_count(key) == 0:
			missing.append(preload("res://scripts/items.gd").item_name(key))
	return missing

func interact(_player: Node3D) -> void :
	if _using or Battle.in_battle:
		return
	_using = true
	var hud: = Game.get_hud()
	if hud == null:
		_using = false
		return
	if executive and not missing_keys().is_empty():
		hud.open_dialog("SILPH SECURITY", PackedStringArray(["Three security keys are required. Missing: %s. The executives are on 3F, 5F and 9F." % ", ".join(missing_keys())]))
		await hud.dialog_closed
		_using = false
		return
	var choices: Array = []
	if executive:
		choices.append({"id": "11", "label": "11F / EXECUTIVE LAB"})
	else:
		for number in range(1, 11):
			if number != floor_number:
				choices.append({"id": str(number), "label": "%dF" % number})
	choices.append({"id": "cancel", "label": "CANCEL"})
	var chosen: String = await hud.ask_choice("SILPH ELEVATOR", "Which floor?", choices)
	if chosen == "" or chosen == "cancel":
		_using = false
		return
	var player: = Game.get_player()
	if player:
		player.controls_enabled = false
	var open: = create_tween().set_parallel(true)
	open.tween_property(_doors[0], "position:x", - 0.9, 0.35)
	open.tween_property(_doors[1], "position:x", 0.9, 0.35)
	await open.finished
	for door in _doors:
		door.hide()
	Audio.play("sfx/world/door")


	var close: = create_tween()
	close.tween_interval(0.35)
	close.tween_callback( func():
		for i in _doors.size():
			_doors[i].position.x = - 0.3 if i == 0 else 0.3
			_doors[i].show()
		_using = false)
	Transitions.go_to(FINALE_SCENE if executive else FLOORS_SCENE, 
		"ElevatorArrival" if executive else destination(int(chosen)), true)
