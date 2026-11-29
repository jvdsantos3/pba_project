extends Node

const Proto: = preload("res://scripts/net/battle_proto.gd")
const SNAP_HZ: = 20
const INPUT_HZ: = 30
const MAX_CAPTURE_MS: = 600000
const MAX_FRAMES: = 12002
const MAX_EVENTS: = 20000

var game: Node
var battle: Node
var moves: Node
var header: = {}
var frames: Array = []
var events: Array = []
var inputs: Array = []
var _active: = false
var _start_us: = 0
var _last_snap: = -1000
var _last_input: = -1000
var _ids: = {}
var _watched: = {}
var capture_us: = 0
var max_capture_us: = 0
var snapshot_fields: Array = []

func begin(g: Node, b: Node, m: Node, tier: String) -> void :
	game = g
	battle = b
	moves = m
	header = {"schema": "daily-replay-1", "difficulty": tier, 
		"snapshot_hz": SNAP_HZ, "input_hz": INPUT_HZ, "driver": "autopilot" if b.autopilot else "player", 
		"build_version": ProjectSettings.get_setting("application/config/version", ""), 
		"day": String(get_node("/root/BattleTower").current.get("id", "")).trim_prefix("daily_tower_"), 
		"snapshot_precision": 0.001, "teams": []}
	game.battle_started.connect(_started)
	game.battle_ended.connect(_ended)
	battle.combatant_joined.connect(_joined)
	moves.move_used.connect(_cast)
	moves.move_released.connect(_released)
	moves.hit_landed.connect(_hit)
	moves.accuracy_failed.connect(_miss)
	moves.effect_applied.connect(_effect)

func _safe_mon(mon: RefCounted) -> Dictionary:
	return {"species": mon.species, "level": mon.level, "nature": mon.nature, 
		"ivs": mon.ivs.duplicate(), "evs": mon.evs.duplicate(), "stats": mon.stats.duplicate(), 
		"moves": mon.moves.duplicate(), "ability_slot": mon.ability_slot, 
		"gender": mon.gender, "hp": mon.hp, "pp": mon.pp}

func _started(_a, _b) -> void :
	_start_us = Time.get_ticks_usec()
	_active = true
	header["attempt_id"] = get_node("/root/BattleTower").attempt.attempt_id
	var sides: Array = [game.party, battle.trainer_battle.get("mons", [])]
	for side in 2:
		var team: Array = []
		for mon in sides[side]:
			_ids[mon.get_instance_id()] = side * 3 + team.size()
			team.append(_safe_mon(mon))
		header.teams.append(team)
	header["arena"] = _jsonable(battle.arena_rect)
	header["balance_data_hash"] = load("res://scripts/challenges/daily_balance.gd").data_hash()
	for body in [battle.partner, battle.wild]:
		_joined(body)
	_snapshot()

func _id(body) -> int:
	return int(_ids.get(body.mon.get_instance_id(), -1)) if is_instance_valid(body) and body.mon != null else -1

func _time() -> int:
	return int((Time.get_ticks_usec() - _start_us) / 1000)

func _event(kind: String, payload: Dictionary) -> void :
	if _active:
		if events.size() < MAX_EVENTS:
			events.append([_time(), kind, _jsonable(payload, true)])
		else:
			header["truncated"] = true

func _joined(body: Node) -> void :
	if not is_instance_valid(body) or _id(body) < 0:
		return
	if _active:
		_event("send", {"actor": _id(body)})
	if _watched.has(body.get_instance_id()):
		return
	_watched[body.get_instance_id()] = weakref(body)
	body.fainted.connect(_faint)
	body.damage_applied.connect(_damage.bind(body))
	body.healing_applied.connect(_heal.bind(body))

func _cast(user, mv: Dictionary) -> void :
	_event("cast", {"actor": _id(user), "move": mv.id, "cast": mv.get("_cast_id", 0)})

func _released(user, mv: Dictionary) -> void :
	_event("release", {"actor": _id(user), "move": mv.id, "cast": mv.get("_cast_id", 0), "facing": _jsonable(user.facing)})

func _hit(user, target, info: Dictionary) -> void :
	_event("hit", {"actor": _id(user), "target": _id(target), "info": {"move": info.get("move", ""), "cast_id": info.get("cast_id", 0), "crit": info.get("crit", false), "eff": info.get("eff", 1.0)}})

func _miss(user, target, mv: Dictionary) -> void :
	_event("accuracy_miss", {"actor": _id(user), "target": _id(target), "move": mv.id, "cast": mv.get("_cast_id", 0)})

func _effect(user, target, move_id: String, effect: String, value: int) -> void :
	_event("effect", {"actor": _id(user), "target": _id(target), "move": move_id, "effect": effect, "value": value})

func _faint(body) -> void :
	_event("faint", {"actor": _id(body)})

func _damage(amount: int, info: Dictionary, body: Node) -> void :
	_event("damage", {"actor": _id(info.get("source")), "target": _id(body), "amount": amount, 
		"hp": body.hp, "move": info.get("move", ""), "kind": info.get("kind", "other")})

func _heal(amount: int, info: Dictionary, body: Node) -> void :
	_event("heal", {"actor": _id(body), "amount": amount, "hp": body.hp, 
		"move": info.get("move", ""), "kind": info.get("kind", "other")})

func _ended(result: String) -> void :
	_event("end", {"result": result})
	header["duration_ms"] = _time()
	header["result"] = result
	_active = false
	_disconnect()

func _disconnect() -> void :
	for pair in [[game.battle_started, _started], [game.battle_ended, _ended], 
		[battle.combatant_joined, _joined], [moves.move_used, _cast], [moves.move_released, _released], 
		[moves.hit_landed, _hit], [moves.accuracy_failed, _miss], [moves.effect_applied, _effect]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])
	for ref in _watched.values():
		var body: Node = ref.get_ref()
		if is_instance_valid(body):
			body.fainted.disconnect(_faint)
			body.damage_applied.disconnect(_damage.bind(body))
			body.healing_applied.disconnect(_heal.bind(body))
	_watched.clear()

func _exit_tree() -> void :
	if game != null:
		_disconnect()


func _process(_delta: float) -> void :
	if not _active:
		return
	var now: = _time()
	if now > MAX_CAPTURE_MS:
		header["truncated"] = true
		return
	if now - _last_snap >= 1000.0 / SNAP_HZ:
		_snapshot()
	if now - _last_input >= 1000.0 / INPUT_HZ:
		_last_input = now
		var stick: = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var buttons: = 0
		for i in 4:
			if Input.is_action_pressed("move_%d" % (i + 1)):
				buttons |= 1 << i
		if Input.is_action_pressed("sprint"):
			buttons |= 16
		if Input.is_action_pressed("jump"):
			buttons |= 32
		inputs.append([now, int(round(stick.x * 1000)), int(round(stick.y * 1000)), buttons])

func _fighter(body, side: int) -> Dictionary:
	if not is_instance_valid(body):
		return {}
	var snap: Dictionary = Proto.snap_fighter(body, side)
	snap.merge({"actor": _id(body), "stages": body.stages.duplicate(), "crit_stage": body.crit_stage, 
		"status_t": body.status_t, "confusion_t": body.combat.confusion_t, 
		"evasion_t": body.evasion_t, "evasion": body.evasion, 
		"air_h": body.combat.air_h, "flight": body.combat.flight, 
		"evade_t": body.combat.evade_t, "impact_t": body.combat.impact_t, 
		"impact_role": body.combat.impact_role, "dash_t": body.dash_t, 
		"root_t": body.root_t, "screens": body.combat.screens.keys(), 
		"binding": is_instance_valid(body.combat.binding), 
		"throwing": is_instance_valid(body.combat.seismic_throw), 
		"transformed_species": body.transformed_species})
	if snapshot_fields.is_empty():
		snapshot_fields = snap.keys()
	return {"values": snapshot_fields.map( func(key): return _jsonable(snap.get(key), true))}

func _snapshot() -> void :
	var start: = Time.get_ticks_usec()
	_last_snap = _time()
	if frames.size() >= MAX_FRAMES:
		header["truncated"] = true
		return
	frames.append([_last_snap, _fighter(battle.partner, 0).get("values", []), _fighter(battle.wild, 1).get("values", []), 
		battle._battle_paused, battle._ending, Engine.time_scale, battle.speed])
	var us: = Time.get_ticks_usec() - start
	capture_us += us
	max_capture_us = maxi(max_capture_us, us)

func _jsonable(value: Variant, compact: = false) -> Variant:
	if value is Vector3:
		return [_jsonable(value.x, compact), _jsonable(value.y, compact), _jsonable(value.z, compact)]
	if value is Rect2:
		return [value.position.x, value.position.y, value.size.x, value.size.y]
	if value is Dictionary:
		var dict: = {}
		for key in value:
			dict[key] = _jsonable(value[key], compact)
		return dict
	if value is Array:
		return value.map( func(v): return _jsonable(v, compact))
	if value is float and compact:
		return snappedf(value, 0.001)
	return value


func finish(outcome: String, time_ms: int) -> Dictionary:
	_active = false
	_disconnect()
	if frames.is_empty():
		return {}
	header["result"] = "abandoned" if outcome == "aborted" else outcome
	header["time_ms"] = time_ms
	var raw: = JSON.stringify({"header": header, "snapshot_fields": snapshot_fields, 
		"snapshots": frames, "events": events, "inputs": inputs}).to_utf8_buffer()
	if raw.size() > 16000000:
		return {}
	var compressed: = raw.compress(FileAccess.COMPRESSION_GZIP)
	if compressed.is_empty() or compressed.size() > 1100000:
		return {}
	return {"attempt_id": header.attempt_id, "schema": header.schema, "encoding": "gzip+base64", 
		"duration_ms": header.duration_ms, "difficulty": header.difficulty, "raw_bytes": raw.size(), 
		"sha256": raw.get_string_from_utf8().sha256_text(), "payload": Marshalls.raw_to_base64(compressed)}
