extends "res://scripts/creature.gd"

var caster: Node3D
var _cloth: ShaderMaterial
var _breaking: = false
var _break_age: = 0.0

static func create(user: Node3D) -> Node3D:
	var decoy = load("res://scenes/creature.tscn").instantiate()
	decoy.set_script(load("res://scripts/substitute.gd"))
	decoy.caster = user
	decoy.mon = load("res://scripts/stats/mon.gd").from_dict(user.mon.to_dict())
	decoy.mon.held = ""
	decoy.mon.status = ""
	decoy.is_wild = false
	decoy.set_meta("substitute_decoy", true)
	user.get_tree().current_scene.add_child(decoy)
	decoy.add_to_group("combatant")
	decoy.global_position = user.global_position
	decoy.facing = user.facing
	decoy.side = user.side
	decoy.stats = user.stats.duplicate()
	decoy.stages = user.stages.duplicate()
	decoy.types = user.types.duplicate()
	decoy.max_hp = maxi(1, user.max_hp / 4)
	decoy.hp = decoy.max_hp
	decoy.mon.hp = decoy.hp
	user.hp -= decoy.max_hp
	user.mon.hp = user.hp
	user.combat.substitute = decoy
	decoy.refresh_label()
	user.refresh_label()
	for enemy in user.get_tree().get_nodes_in_group("combatant"):
		if enemy != decoy and enemy.side != user.side and enemy.opponent == user:
			enemy.opponent = decoy
	return decoy

func _ready() -> void :
	super._ready()
	Creatures.remove(self)
	mode = Mode.DUMMY
	ai_uses_moves = false
	collision_layer = 0
	collision_mask = 0
	sprite.texture = caster.sprite.texture
	sprite.hframes = caster.sprite.hframes
	sprite.vframes = caster.sprite.vframes
	sprite.frame = caster.sprite.frame
	sprite.pixel_size = caster.sprite.pixel_size
	sprite.offset = caster.sprite.offset
	sprite.billboard = caster.sprite.billboard
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://shaders/substitute_cloth.gdshader")
	_cloth.set_shader_parameter("source_tex", sprite.texture)
	_cloth.set_shader_parameter("billboard_mode", int(sprite.billboard))
	var fs: = Vector2(1.0 / sprite.hframes, 1.0 / sprite.vframes)
	_cloth.set_shader_parameter("frame_uv", Vector4(sprite.frame_coords.x * fs.x, sprite.frame_coords.y * fs.y, fs.x, fs.y))
	sprite.material_override = _cloth
	label.font_size = 16
	label.outline_size = 3
	label.pixel_size = 0.004
	label.position = Vector3.UP * (look_height() + 0.15)

func sim(_delta: float) -> void :
	pass

func _process(delta: float) -> void :
	if not is_instance_valid(caster) or not caster.alive() or caster.recalling or not _battle().in_battle:
		dismiss()
	if _breaking:
		_break_age += delta * _battle().fight_speed()
		_cloth.set_shader_parameter("fade", clampf(1.0 - _break_age / 0.25, 0.0, 1.0))
		if _break_age >= 0.25:
			queue_free()

func refresh_label() -> void :
	if is_instance_valid(label):
		label.text = "SUBSTITUTE %d/%d" % [hp, max_hp]

func apply_status(_status: String, _source: Creature = null) -> bool:
	return false

func take_damage(amount: int, _dir: Vector3, _knock: = 8.0, opts: = {}) -> float:
	if _breaking:
		return 0.0
	var dealt: = mini(hp, maxi(0, amount))
	hp -= dealt
	mon.hp = hp
	damage_applied.emit(dealt, opts)
	refresh_label()
	if hp <= 0:
		dismiss()
	return 0.0

func dismiss(visual: = true) -> void :
	if _breaking:
		return
	_breaking = true
	mode = Mode.FAINTED
	remove_from_group("combatant")
	if is_instance_valid(caster) and caster.combat.substitute == self:
		caster.combat.substitute = null
	for enemy in get_tree().get_nodes_in_group("combatant"):
		if enemy.opponent == self:
			enemy.opponent = caster if is_instance_valid(caster) and caster.alive() else null
	if visual:
		_vfx().style_a_dust(global_position, look_height(), Vector3.ZERO, 4, 0.7, 0.6)

func _exit_tree() -> void :
	if is_inside_tree() and not _breaking:
		dismiss(false)
	super._exit_tree()
