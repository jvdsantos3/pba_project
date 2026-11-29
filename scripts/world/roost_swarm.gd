extends Node3D









const BURST_HEIGHT: = 3.2
const BURST_DIST: = 2.4

@export var uids: PackedStringArray = PackedStringArray()
@export var species: = "Golbat"
@export var level: = 20
@export var uid: = "dc_golbat"
@export var arena_center: = Vector3.INF
@export var arena_size: = Vector2.ZERO

var _fired: = false


func _ready() -> void :
	if Game.flags.get("static_" + uid, false):
		return
	Game.battle_ended.connect(_check)
	_check()


func _cleared() -> bool:
	for u in uids:
		if not Game.flags.get("static_" + u, false):
			return false
	return true


func _check() -> void :
	if _fired or Game.is_busy() or not _cleared():
		return
	var p: = _player()
	if p == null:
		return
	_fired = true
	_awaken(p)


func _player() -> Node3D:
	var ps: = get_tree().get_nodes_in_group("player")
	return ps[0] if ps else null


func _awaken(p: Node3D) -> void :
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	Audio.cry(species)

	var spot: = global_position + (p.global_position - global_position).normalized() * BURST_DIST
	var body: Creature = Encounters.spawn_creature(
		{"species": species, "level": level, "behaviour": "passive"}, get_parent(), 
		spot + Vector3(0, BURST_HEIGHT, 0))
	body.static_uid = uid
	body.static_arena_center = get_parent().to_global(arena_center)
	body.static_arena_size = arena_size
	body.mode = Creature.Mode.IDLE
	if arena_size.x > 0.0 and arena_center.is_finite():
		Battle.wild_arena = arena_size
		Battle.wild_arena_center = get_parent().to_global(arena_center)
	var tw: = create_tween()
	tw.tween_property(body, "position", spot, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	var was: = Battle.in_battle
	Battle.start_battle(body)
	if not was and Battle.in_battle:
		await Game.battle_ended
	Battle.wild_arena = Vector2.ZERO
	Battle.wild_arena_center = Vector3.INF
