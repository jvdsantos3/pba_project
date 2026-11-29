extends Control







const Flail: = preload("res://scripts/flail.gd")
const AquaWave: = preload("res://scripts/vfx_aqua_wave.gd")
const WaterDef: = preload("res://scripts/world/water.gd")
const SPLASH_LIFE: = 0.95

var combat: RefCounted = null
var body: Node3D = null
var body_h: = 1.0
var k: = 1.0
var _prep_gen: = -1
var _started: = false
var _post: = -1.0
var _travel_t: = 0.0
var _t: = 0.0
var _leap_seen: = false
var _takeoff: = Vector3.ZERO
var _takeoff_t: = -1.0
var _land: = Vector3.ZERO
var _land_t: = -1.0
var _contact: = Vector3.ZERO
var _contact_t: = -1.0
var _contact_water: = false
var _moves: Node = null


func _ready() -> void :
	_prep_gen = int(combat.prepare_gen) if combat != null else -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_flail")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(body) and int(body.max_hp) > 0:
		k = Flail.visual_k(Flail.power(int(body.hp), int(body.max_hp)))
	if is_instance_valid(body) and body.has_method("_moves"):
		_moves = body._moves()
		if is_instance_valid(_moves):
			_moves.hit_landed.connect(_on_hit_landed)
			_moves.move_released.connect(_on_move_released)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	_t += delta
	if _post >= 0.0:
		_post += delta
	if _takeoff_t >= 0.0:
		_takeoff_t += delta
	if _land_t >= 0.0:
		_land_t += delta
	if _contact_t >= 0.0:
		_contact_t += delta
	if _leap_seen and _land_t < 0.0 and not combat.is_leaping():
		_land = body.global_position
		_land_t = 0.0
	if _post < 0.0:
		if combat.prepare_t > 0.0:
			if int(combat.prepare_gen) != _prep_gen:
				queue_free()
				return
		elif combat.is_leaping():
			_started = true
			if not _leap_seen:
				_leap_seen = true
				_takeoff = body.global_position
				_takeoff_t = 0.0
			_travel_t += delta
		elif combat.has_method("water_leap_busy") and combat.water_leap_busy():
			_started = true
		elif float(combat.dash_t) > 0.0:
			_started = true
			_travel_t += delta
		elif _started:
			_post = 0.0
		else:
			if int(combat.prepare_gen) != _prep_gen:
				queue_free()
				return
	queue_redraw()
	var splashes_live: = (_takeoff_t >= 0.0 and _takeoff_t <= SPLASH_LIFE)\
	or (_land_t >= 0.0 and _land_t <= SPLASH_LIFE)\
	or (_contact_water and _contact_t >= 0.0 and _contact_t <= SPLASH_LIFE)
	if _post > 0.7 and not splashes_live:
		queue_free()



func _on_move_released(user, move: Dictionary) -> void :
	if user == body and String(move.get("id", "")) in ["flail", "reversal"]\
	and int(combat.prepare_gen) == _prep_gen + 1:
		_started = true



func _on_hit_landed(user, target, info: Dictionary) -> void :
	if _contact_t >= 0.0 or not _started or int(combat.prepare_gen) != _prep_gen + 1:
		return
	if user != body or target != body.opponent:
		return
	if String(info.get("move", "")) not in ["flail", "reversal"] or int(info.get("damage", 0)) <= 0:
		return
	_post = 0.0
	var face: Vector3 = body.facing
	if face.length_squared() < 0.0001:
		face = Vector3.RIGHT
	_contact = target.global_position - face.normalized() * (0.4 * body_h)
	_contact_water = target.combat.surface() == WaterDef.Surface.DEEP
	_contact_t = 0.0


func _exit_tree() -> void :
	if is_instance_valid(_moves) and _moves.hit_landed.is_connected(_on_hit_landed):
		_moves.hit_landed.disconnect(_on_hit_landed)
	if is_instance_valid(_moves) and _moves.move_released.is_connected(_on_move_released):
		_moves.move_released.disconnect(_on_move_released)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var sprite = body.get("sprite")
	var origin: Vector3 = sprite.global_position if sprite is Node3D else body.global_position
	var hpx: = absf(cam.unproject_position(origin - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(origin + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	if _low_hp():
		_ticks(cam, origin, hpx)
	if _spin_live():
		_orbit(cam, origin, hpx)
	if _travel_t > 0.0 and _post < 0.0 and not combat.is_leaping()\
	and combat.surface() == WaterDef.Surface.DEEP:
		var dir: Vector3 = body.facing
		if dir.length_squared() > 0.0001:
			dir = Vector3(dir.x, 0.0, dir.z).normalized()
		AquaWave.draw_wake(self, cam, origin, dir, hpx, _travel_t, body_h)
	if _takeoff_t >= 0.0:
		AquaWave.draw_wsplash(self, cam, _takeoff, hpx, _takeoff_t, 1.0)
	if _land_t >= 0.0:
		AquaWave.draw_wsplash(self, cam, _land, hpx, _land_t, 1.3)
	if _contact_water and _contact_t >= 0.0:
		AquaWave.draw_wsplash(self, cam, _contact, hpx, _contact_t, 0.6)



func _low_hp() -> bool:
	return int(body.max_hp) > 0 and float(body.hp) / float(body.max_hp) < 0.2



func _spin_live() -> bool:
	if _post >= 0.0:
		return false
	if combat.is_leaping():
		return not bool(combat.get("_leap_hit"))
	return float(combat.dash_t) > 0.0 or bool(combat.get("_dash_coasting"))




func _orbit(cam: Camera3D, origin: Vector3, hpx: float) -> void :
	var r: = 0.0
	if combat.is_leaping():
		var f1: = maxf(float(combat.get("_leap_f1")), 0.001)
		r = clampf(float(combat.get("_leap_u")) / f1, 0.0, 1.0)
	else:
		r = float(combat.dash_progress())
	var c: = cam.unproject_position(origin + Vector3(0, body_h * 0.45, 0))
	for i in 3:
		var a0: = r * 8.0 + float(i)
		var rad: = (0.5 + float(i) * 0.14) * hpx
		var pts: = PackedVector2Array()
		for j in 13:
			var ang: = a0 + 1.3 * float(j) / 12.0
			pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		draw_polyline(pts, Color(1, 1, 1, 0.5 * (1.0 - float(i) * 0.25)), 
			maxf(1.5, hpx / 30.0), true)




func _ticks(cam: Camera3D, origin: Vector3, hpx: float) -> void :
	var p: = cam.unproject_position(origin)
	var w: = maxf(2.0, hpx / 22.0)
	var sz: = maxf(3.0, hpx / 16.0)
	for i in 3:
		var q: = fmod(_t * 3.0 + float(i) * 0.3, 1.0)
		var pos: = p + Vector2((-0.3 + float(i) * 0.3) * hpx, - (0.8 + q * 0.3) * hpx)
		draw_rect(Rect2(pos, Vector2(w, sz)), Color(1.0, 0.416, 0.353))
