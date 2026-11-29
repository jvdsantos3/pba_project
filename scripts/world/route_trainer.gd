extends "res://scripts/trainer.gd"

@export var encounter_radius: = 5.0
@export var field_center: = Vector3.ZERO
@export var practice_species: = ""


@export var field_axis: = Vector3.RIGHT


@export var auto_axis: = false



@export var axis_lock: = ""
var companion: Node3D

func _ready() -> void :
	super ()
	if practice_species != "": preload("res://scripts/world/spawn_queue.gd").push(_practice_mon)



func _practice_entry() -> Array:
	var orig: Array = _def.get("party", [])
	var now: = current_party()
	for i in mini(orig.size(), now.size()):
		if orig[i] is Array and String(orig[i][0]) == practice_species:
			return [String(now[i][0]), int(now[i][1])]
	return [practice_species, 8]

func _practice_mon() -> void :
	if not is_inside_tree(): return
	var e: = _practice_entry()
	if is_instance_valid(companion):
		if companion.species == e[0]: return
		companion.queue_free()
	var buddy = load("res://scenes/creature.tscn").instantiate()
	buddy.set_script(load("res://scripts/world/npc_companion.gd"))
	buddy.name = String(name) + "PracticeMon"
	buddy.species = e[0]
	buddy.level = e[1]
	buddy.is_wild = false
	buddy.trainer_owned = true
	buddy.owner_name = npc_name
	buddy.trainer = self
	buddy.position = position + Vector3(-1.1, 0, 0.7)
	get_parent().add_child(buddy)
	companion = buddy

func _refresh_rematch_icon() -> void :
	super ()
	if is_instance_valid(companion) and _def.has("rematch") and not Battle.in_battle: _practice_mon()

func _in_corridor(p: Node3D) -> bool:
	return Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() <= encounter_radius

func _spot_sequence() -> void :
	if _spotting: return
	var p: = Dialogue.player()
	if p == null: return
	_spotting = true
	Game.cutscene = true
	p.controls_enabled = false
	p.velocity = Vector3.ZERO

	p.face_toward(global_position)
	face(p.global_position - global_position)
	_alert.visible = true
	var sting: = String(EYES_MEET.get(String(_def.get("class", "")), "music/eyes_meet"))
	Audio.jingle(Audio.resolve([sting, "music/eyes_meet", "music/encounter"]))
	await get_tree().create_timer(0.7).timeout
	_alert.visible = false
	script_speed = 2.8
	var toward: Vector3 = p.global_position - global_position
	toward.y = 0
	if toward.length() > 1.3: await walk_to(p.global_position - toward.normalized() * 1.3, 8.0)
	face(p.global_position - global_position)
	p.face_toward(global_position)
	await _battle_sequence(true)



func _side_axis(p: Node3D) -> Vector3:
	var d: = p.global_position - field_center
	if axis_lock == "x":
		return Vector3( - signf(d.x) if d.x != 0.0 else 1.0, 0, 0)
	if axis_lock == "z":
		return Vector3(0, 0, - signf(d.z) if d.z != 0.0 else 1.0)
	if absf(d.x) >= absf(d.z):
		return Vector3( - signf(d.x) if d.x != 0.0 else 1.0, 0, 0)
	return Vector3(0, 0, - signf(d.z))

func _battle_opts(p: Node3D) -> Dictionary:
	var opts: = super (p)

	var a: Array = _def.get("arena", [8, 8])
	opts["arena"] = Vector2(float(a[0]), float(a[1]))
	opts["center"] = field_center
	opts["axis"] = _side_axis(p) if auto_axis else field_axis
	if is_instance_valid(companion): companion.hide()

	_cleared.clear()
	for other in get_parent().get_children():
		if other == companion or not (other is Node3D) or not other.visible: continue
		if other.get("trainer_owned") != true: continue
		var d: Vector3 = other.global_position - field_center
		if absf(d.x) < 4.6 and absf(d.z) < 4.6:
			other.hide()
			_cleared.append(other)
	return opts

var _cleared: Array = []

func _battle_sequence(show_intro: bool) -> String:
	var result: String = await super (show_intro)
	if is_instance_valid(companion): companion.show()
	for other in _cleared:
		if is_instance_valid(other): other.show()
	_cleared.clear()
	return result
