extends Node3D

@export var guard_flags: = PackedStringArray()
@export var sideways: = false
var npc_name: = "Rocket security"
var _body: StaticBody3D
var _panel: MeshInstance3D
var _opened: = false

func _ready() -> void :
	add_to_group("npc")
	if sideways:
		rotation.y = PI / 2
	_body = StaticBody3D.new()
	add_child(_body)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(2.24, 2.0, 0.24)
	shape.shape = box
	shape.position.y = 1.0
	_body.add_child(shape)
	_panel = MeshInstance3D.new()
	var mesh: = BoxMesh.new()
	mesh.size = box.size
	_panel.mesh = mesh
	_panel.position.y = 1.0
	var material: = ShaderMaterial.new()
	material.shader = preload("res://shaders/interior_surface.gdshader")
	material.set_shader_parameter("albedo_tex", preload("res://assets/textures/interior/wall_steel.png"))
	material.set_shader_parameter("tint", Color(0.65, 0.24, 0.28))
	material.set_shader_parameter("tiles_per_meter", 0.5)
	_panel.material_override = material
	add_child(_panel)
	if unlocked():
		_opened = true
		_body.collision_layer = 0
		_panel.hide()

func unlocked() -> bool:
	for flag in guard_flags:
		if not Game.flags.get(flag, false):
			return false
	return not guard_flags.is_empty()

func _process(_delta: float) -> void :
	if not _opened and unlocked() and not Game.is_busy():
		_opened = true
		_body.collision_layer = 0
		Audio.play("sfx/world/door")
		var tween: = create_tween()
		tween.tween_property(_panel, "scale:y", 0.01, 0.4)
		tween.tween_callback(_panel.hide)

func prompt_verb() -> String:
	return "Inspect" if not _opened else ""

func prompt_anchor() -> Vector3:
	return global_position + Vector3.UP * 1.8

func interact(_player: Node3D) -> void :
	var hud: = Game.get_hud()
	if hud != null and not _opened:
		var remaining: = 0
		for flag in guard_flags:
			if not Game.flags.get(flag, false):
				remaining += 1
		hud.open_dialog("ROCKET SECURITY", PackedStringArray(["This department is sealed. Defeat the two security patrols on this floor. Remaining: %d." % remaining]))
		await hud.dialog_closed
