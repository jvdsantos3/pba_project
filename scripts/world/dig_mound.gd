extends Node3D









const BURST_DIST: = 2.0
const PropModel: = preload("res://scripts/interiors/prop_model.gd")

@export var species: = "Dugtrio"
@export var level: = 22
@export var uid: = "dc_dugtrio"
@export var arena_center: = Vector3.INF
@export var arena_size: = Vector2.ZERO

@export var real: = false

@export var rot_deg: = 0.0

var _used: = false


func _ready() -> void :
	add_to_group("npc")


	var pm: Node3D = PropModel.new()
	pm.base = "res://assets/models/"
	pm.model = "hgss/common/dirt_pile"
	pm.model_scale = 0.22
	pm.collide = false
	pm.position = Vector3(0, -0.06, 0)
	pm.rotation_degrees = Vector3(0, rot_deg, 0)
	add_child(pm)


var npc_name: String:
	get:
		return "Dirt mound"


func _party_can_dig() -> bool:
	for m in Game.state.party:
		if m.get("moves", []).has("dig"):
			return true
	return false


func prompt_verb() -> String:
	return "Dig"


func prompt_hidden() -> bool:
	return _used


func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 0.6, 0)


func interact(player: Node3D) -> void :
	var h: = Game.get_hud()
	if h == null:
		return
	if not real:
		h.open_dialog(npc_name, PackedStringArray(["A heap of loose soil.", 
			"Something dug here, but whatever made it is long gone."]))
		await h.dialog_closed
		return
	if not _party_can_dig():
		h.open_dialog(npc_name, PackedStringArray(["Packed earth. Too hard to move by hand.", 
			"Something with DIG could open this up."]))
		await h.dialog_closed
		return
	h.open_dialog(npc_name, PackedStringArray(["The earth here is warm, and it is moving."]))
	await h.dialog_closed
	if not await h.ask_yes_no("", "Use DIG?"):
		return
	_used = true
	remove_from_group("npc")
	for c in get_children():
		c.queue_free()
	_dig(player)


func _dig(player: Node3D) -> void :
	Audio.play_at("sfx/world/land", global_position, -4.0)
	var dirt: = Vfx.emitter(Color(0.45, 0.34, 0.22), 24, 2.2, 0.22, 0.13, 30.0, 
		Vector3.UP, Vector3(0, 0.4, 0), 0.8)
	dirt.position = global_position + Vector3(0, 0.2, 0)
	get_parent().add_child(dirt)
	dirt.emitting = true

	var spot: Vector3 = player.global_position + player.facing_vector() * BURST_DIST
	spot.y = Transitions.ground_y(spot, player.global_position.y)
	var c: Creature = Encounters.spawn_creature(
		{"species": species, "level": level, "behaviour": "aggressive"}, get_parent(), 
		spot + Vector3(0, -0.8, 0))
	c.static_uid = uid
	c.static_arena_center = get_parent().to_global(arena_center)
	c.static_arena_size = arena_size
	await get_tree().create_timer(0.45).timeout
	var tw: = create_tween()
	tw.tween_property(c, "position", spot + Vector3(0, 1.2, 0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", spot, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if arena_size.x > 0.0 and arena_center.is_finite():
		Battle.wild_arena = arena_size
		Battle.wild_arena_center = get_parent().to_global(arena_center)
	var was: = Battle.in_battle
	Battle.start_battle(c)
	if not was and Battle.in_battle:
		await Game.battle_ended
	Battle.wild_arena = Vector2.ZERO
	Battle.wild_arena_center = Vector3.INF
	queue_free()
