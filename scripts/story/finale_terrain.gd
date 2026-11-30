extends Node3D

const Creature: = preload("res://scripts/creature.gd")
const Weather: = preload("res://scripts/story/finale_weather.gd")
const RECT: = Rect2(-11.0, -7.0, 22.0, 14.0)
const BOLT_EVERY: = 3.0
const BOLT_WARN: = 1.2
const BOLT_RADIUS: = 1.6
const BOLT_DAMAGE: = 0.12
const ZONE_COUNT: = 4
const ZONE_RADIUS: = 1.9
const ZONE_MOVE_EVERY: = 7.0
const ZONE_WARN: = 1.2
const BURN_AFTER: = 2.0
var kind: = ""
var cinematic: = false


var origin: = Vector3.ZERO
var half: = Vector2(9.5, 5.5)
var zones: Array[Dictionary] = []
var weather: Control
var _bolt_t: = 1.5
var _zone_t: = 7.0
var _generation: = 0
var floor_material: ShaderMaterial

func _ready() -> void :
	var layer: = CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	weather = Weather.new()
	weather.terrain = self
	layer.add_child(weather)

func apply(new_kind: String, _origin: = Vector3(7, 0.1, 0)) -> void :
	_generation += 1
	kind = new_kind
	if floor_material != null:
		floor_material.set_shader_parameter("weather_kind", maxi(["", "ice", "thunder", "fire"].find(kind), 0))
	zones.clear()
	weather.warnings.clear()
	weather.casting = false
	weather.bird = null
	weather.progress = 1.0
	weather.time = 0.0
	_bolt_t = 1.5
	_zone_t = ZONE_MOVE_EVERY
	Battle.field_type_mult = {}
	Battle.ally_acc_mult = 1.0
	match kind:
		"ice":
			Battle.field_type_mult = {"fire": 0.5}
			Battle.ally_acc_mult = 0.8
		"thunder":
			Battle.field_type_mult = {"electric": 1.25}
		"psychic":
			Battle.field_type_mult = {"psychic": 1.25}
		"fire":
			Battle.field_type_mult = {"fire": 1.25, "water": 0.5}
			for i in ZONE_COUNT:
				zones.append({"center": Vector3([-5, 0, 5, 1][i], 0.12, [-3, 3, -1, -4][i]), "active": false, "age": 0.0, "time": {}})

func clear() -> void :
	apply("")
	cinematic = false

func _exit_tree() -> void :
	Battle.field_type_mult = {}
	Battle.ally_acc_mult = 1.0

func _process(delta: float) -> void :
	if floor_material != null:
		floor_material.set_shader_parameter("weather_progress", weather.progress)
	if not Battle.in_battle or Battle._intro or cinematic or Battle._battle_paused:
		return
	if kind == "thunder":
		_bolt_t -= delta
		if _bolt_t <= 0:
			_bolt_t = BOLT_EVERY
			_bolt()
	elif kind == "fire":
		_zone_t -= delta
		if _zone_t <= 0:
			_zone_t = ZONE_MOVE_EVERY
			for z in zones:
				z.center = _random_point()
				z.active = false
				z.age = 0.0
				z.time = {}
		for z in zones:
			z.age += delta
			z.active = z.age >= ZONE_WARN
			if not z.active:
				continue
			for f in _fighters():
				if "fire" in f.types:
					continue
				var flat: Vector3 = f.global_position - z.center
				flat.y = 0
				if flat.length() > ZONE_RADIUS:
					z.time.erase(f)
					continue
				z.time[f] = float(z.time.get(f, 0)) + delta
				if z.time[f] >= BURN_AFTER:
					z.time[f] = 0.0
					f.apply_status("burn")

const FinaleAi: = preload("res://scripts/story/finale_ai.gd")


func dangers() -> Array:
	var out: Array = []
	if kind == "thunder" and weather != null:
		for w in weather.warnings:
			if float(w.age) < BOLT_WARN + 0.2:
				out.append({"center": origin + w.at, "radius": BOLT_RADIUS, "eta": BOLT_WARN - float(w.age), "bolt": true})
	elif kind == "fire":
		for z in zones:
			out.append({"center": z.center, "radius": ZONE_RADIUS, "eta": maxf(ZONE_WARN - float(z.age), 0.0), "bolt": false})
	return out




func ai_hazard(f: Node, _want: Vector3) -> Dictionary:
	if cinematic or not Battle.allies.has(f):
		return {}
	var list: = dangers()
	var away: = FinaleAi.avoid(f.global_position, list, 1.0)
	if away == Vector3.ZERO:
		return {}
	var urgent: = false
	for d in list:
		var flat: Vector3 = f.global_position - d.center
		flat.y = 0.0
		if d.bolt and float(d.eta) < 0.8 and flat.length() < float(d.radius) + 0.5:
			urgent = true
	return {"want": away, "evade": urgent}


func _fighters() -> Array:
	var out: Array = []
	for f in Battle.allies + Battle.foes():
		if is_instance_valid(f) and f.mode != Creature.Mode.FAINTED and f.alive():
			out.append(f)
	return out

func _random_point() -> Vector3:
	return Vector3(randf_range( - half.x, half.x), 0.12, randf_range( - half.y, half.y))

func _bolt() -> void :
	var gen: = _generation
	var at: = _random_point()
	weather.warnings.append({"at": at, "age": 0.0})
	Audio.play_at("sfx/moves/beam_charge", origin + at, -8.0, 1.6)
	await get_tree().create_timer(BOLT_WARN).timeout
	if not is_inside_tree() or kind != "thunder" or gen != _generation or cinematic or Battle._battle_paused:
		return
	Audio.play_at("sfx/moves/thunder", origin + at, -2.0, 1.1)
	for f in _fighters():
		var flat: Vector3 = f.global_position - (origin + at)
		flat.y = 0
		if flat.length() <= BOLT_RADIUS and not "electric" in f.types:
			f.take_damage(maxi(1, int(f.max_hp * BOLT_DAMAGE)), flat.normalized() if flat.length() > 0.05 else Vector3.BACK, 5.0, {})
