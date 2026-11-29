extends Node












const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")

const CRUISE_MIN: = 3.0
const CRUISE_MAX: = 5.0
const CLIMB_SPEED: = 2.5
const SPEED: = 4.5
const EDGE_MARGIN: = 10.0
const STARTLE_M: = 4.5
const STARTLE_DELAY: = 0.4
const AWAY_MIN: = 60.0
const AWAY_MAX: = 180.0


var state: = "ground"
var bodies: Array = []
var rect: = Rect2()
var home: = Vector3.ZERO
var cruise: = 4.0
var come_back: = true

var _ground: Array = []
var _start: Array = []
var _target: Array = []
var _t: = 0.0
var _away_t: = 0.0
var _auto_t: = 0.0
var _startle_t: = 0.0





static func away_time(roll: float) -> float:
	return lerpf(AWAY_MIN, AWAY_MAX, clampf(roll, 0.0, 1.0))




static func exit_point(pos: Vector3, zone: Rect2) -> Vector3:
	return _beyond(pos, zone)




static func entry_point(home_pos: Vector3, zone: Rect2) -> Vector3:
	return _beyond(home_pos, zone)


static func _beyond(pos: Vector3, zone: Rect2) -> Vector3:
	var c: = zone.get_center()
	var d: = Vector2(pos.x - c.x, pos.z - c.y)
	if d.length() < 0.01:
		d = Vector2(0, 1)
	var half: = zone.size * 0.5

	var sx: = INF if absf(d.x) < 0.001 else (half.x + EDGE_MARGIN) / absf(d.x)
	var sz: = INF if absf(d.y) < 0.001 else (half.y + EDGE_MARGIN) / absf(d.y)
	var k: = minf(sx, sz)
	if not is_finite(k):
		k = 1.0
	var out: = c + d * k
	return Vector3(out.x, pos.y, out.y)



static func engageable(flying: bool, away: bool) -> bool:
	return not flying and not away




func setup(zone_bodies: Array, zone_rect: Rect2, spawn_home: Vector3, ground: Array = []) -> void :
	bodies = zone_bodies.duplicate()
	rect = zone_rect
	home = spawn_home
	cruise = randf_range(CRUISE_MIN, CRUISE_MAX)
	_ground.clear()
	for i in bodies.size():
		_ground.append(float(ground[i]) if i < ground.size() else bodies[i].global_position.y)
	_auto_t = randf_range(AWAY_MIN, AWAY_MAX)


func is_busy() -> bool:
	return state != "ground"



func take_off(back: = true) -> void :
	if state != "ground" or bodies.is_empty():
		return
	come_back = back
	state = "out"
	_target.clear()
	for i in bodies.size():
		var b = bodies[i]
		if not is_instance_valid(b):
			_target.append(Vector3.INF)
			continue
		b.flying = true
		b.away = false
		b.visible = true
		if b.label:
			b.label.visible = false
		b._amb_end()
		var can: = PokemonSprites.resolve_chain(b.look_species(), ["Fly", "Hover"])
		if can != "":
			b._pmd_play(can, false)
		_target.append(exit_point(b.global_position, rect))



func fly_in() -> void :
	if bodies.is_empty():
		return
	state = "back"
	var entry: Vector3 = entry_point(home, rect)
	_start.clear()
	_target.clear()
	for i in bodies.size():
		var b = bodies[i]
		if not is_instance_valid(b):
			_start.append(Vector3.INF)
			_target.append(Vector3.INF)
			continue
		var at: = entry + Vector3(0.0, 0.0, i * 1.2)
		b.flying = true
		b.away = false
		b.visible = true
		if b.label:
			b.label.visible = false
		b.global_position = Vector3(at.x, _ground[i] + cruise, at.z)
		var can: = PokemonSprites.resolve_chain(b.look_species(), ["Fly", "Hover"])
		if can != "":
			b._pmd_play(can, false)
		_start.append(b.global_position)
		_target.append(home + Vector3(0.0, 0.0, i * 1.2))
	_t = 0.0


func _process(delta: float) -> void :
	match state:
		"ground":
			_ground_tick(delta)
		"out", "back":
			_fly_tick(delta)
		"away":
			_away_t -= delta
			if _away_t <= 0.0:
				fly_in()
		"land":
			_land_tick(delta)



func _ground_tick(delta: float) -> void :

	var player: = get_tree().get_first_node_in_group("player") as Node3D
	var close: = false
	if player != null and not Battle.in_battle:
		for b in bodies:
			if is_instance_valid(b) and b.behaviour == 1 and not b.leaving and b.mode == 0\
			and Vector2(b.global_position.x - player.global_position.x, 
					b.global_position.z - player.global_position.z).length() < STARTLE_M:
				close = true
				break
	if close:
		_startle_t += delta
		if _startle_t >= STARTLE_DELAY:
			_startle_t = 0.0
			take_off(true)
			return
	else:
		_startle_t = 0.0
	_auto_t -= delta
	if _auto_t > 0.0:
		return
	_auto_t = randf_range(AWAY_MIN, AWAY_MAX)
	for b in bodies:
		if not is_instance_valid(b) or b.leaving or b.mode != 0 or b.peace_timer > 0.0:
			return
	take_off(true)


func _fly_tick(delta: float) -> void :
	var all_there: = true
	for i in bodies.size():
		var b = bodies[i]
		if not is_instance_valid(b):
			continue
		if b.has_method("_pmd_tick"):
			b._pmd_tick(delta)
		var tgt: Vector3 = _target[i]
		if not tgt.is_finite():
			continue
		var flat: = Vector3(tgt.x - b.global_position.x, 0.0, tgt.z - b.global_position.z)
		var dest_y: float = _ground[i] + cruise
		if flat.length() > 0.2:
			b.facing = flat.normalized()
			all_there = false
			var step: = minf(SPEED * delta, flat.length())
			b.global_position += flat.normalized() * step
		b.global_position.y = move_toward(b.global_position.y, dest_y, CLIMB_SPEED * delta)
		if b.global_position.y < dest_y - 0.05:
			all_there = false
	if state == "out":
		if all_there:
			_park()
		return

	var at_home: = true
	for i in bodies.size():
		var b = bodies[i]
		if not is_instance_valid(b):
			continue
		if Vector2(b.global_position.x - _target[i].x, b.global_position.z - _target[i].z).length() > 0.35:
			at_home = false
	if at_home:
		state = "land"
		_t = 0.0


func _land_tick(delta: float) -> void :
	_t += delta
	var done: = true
	for i in bodies.size():
		var b = bodies[i]
		if not is_instance_valid(b):
			continue
		if b.has_method("_pmd_tick"):
			b._pmd_tick(delta)
		if b.global_position.y > _ground[i] + 0.02:
			b.global_position.y = move_toward(b.global_position.y, _ground[i], CLIMB_SPEED * delta)
			done = false
	if done:
		state = "ground"
		_auto_t = randf_range(AWAY_MIN, AWAY_MAX)
		for b in bodies:
			if not is_instance_valid(b):
				continue
			b.flying = false
			b.away = false
			b.visible = true
			if b.label:
				b.label.visible = true
			var idle: = PokemonSprites.resolve_chain(b.look_species(), ["Idle"])
			if idle != "":
				b._pmd_play(idle, false)


func _park() -> void :
	state = "away"
	for b in bodies:
		if not is_instance_valid(b):
			continue
		b.away = true
		b.visible = false
		if b.label:
			b.label.visible = false
	if not come_back:
		for b in bodies:
			if is_instance_valid(b):
				b.queue_free()
		bodies = []
		queue_free()
		return
	_away_t = away_time(randf())
