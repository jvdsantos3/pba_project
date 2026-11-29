extends Control

const STEP: = 0.014
const MAX_POINTS: = 16
const TELL_FROM: = 0.6
const TAIL_LIFE: = 0.16
const STAR_LIFE: = 0.42
var body: Node3D
var generation: = 0
var points: Array[Vector3] = []
var sample_times: Array[float] = []
var anchor: = Vector3.ZERO
var body_h: = 1.0
var impact_h: = 1.0
var accepted: = false
var age: = 0.0
var _tip: = Vector3.ZERO
var _extension: = Vector3.ZERO
var _travel_started: = false
var _clock: = 0.0
var _next: = -1.0
var _previous: = Vector3.ZERO
var _previous_clock: = 0.0
var _has_previous: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	generation = body.combat.prepare_gen
	body_h = body.look_height()
	add_to_group("style_a_comet")

func _process(delta: float) -> void :
	if accepted:
		age += delta
		_clock += delta
		if age >= STAR_LIFE:
			queue_free()
	elif not is_instance_valid(body) or not body.alive():
		queue_free()
	else:
		var c = body.combat
		var preparing: bool = c.prepare_gen == generation and c.prepare_id == "comet_punch"
		var travelling: bool = c.prepare_gen == generation + 1 and not c.dash_over() and c.dash_move.get("id", "") == "comet_punch"
		if preparing:
			_clock = c.prepare_total - c.prepare_t
		elif travelling:
			if not _travel_started:
				_travel_started = true



				if is_instance_valid(body.opponent) and c.dash_miss == null and body.global_position.distance_to(body.opponent.global_position) <= c.dash_range + c.reach_to(body.opponent):
					var foe = body.opponent
					var h: float = foe.look_height()
					var contact_point: Vector3 = foe.global_position - c.dash_dir * h * 0.1 + Vector3.UP * h * 0.5
					var at_end: Vector3 = body.sprite.global_position + c._dash_from + c.dash_dir * c.dash_plan - body.global_position
					if c._dash_hop:
						at_end -= Vector3.UP * c._dash_hop_h * sin(PI * c.dash_progress())
					_extension = contact_point - _screen_fist(at_end)
			_clock = c.prepare_total + c.dash_total - c.dash_t
		else:
			queue_free()
			return
		if _clock >= c.prepare_total * TELL_FROM:
			_sample(_clock)
	queue_redraw()

func _fist() -> Vector3:
	var point: = _screen_fist(body.sprite.global_position)
	if _travel_started:
		point += _extension * pow(body.combat.dash_progress(), 2.2)
	return point

func _screen_fist(feet: Vector3) -> Vector3:
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return feet + body.aim_dir() * body_h * 0.62 + Vector3.UP * body_h * 0.6
	var origin: = cam.unproject_position(feet)
	var h: = _height(cam, feet, body_h)
	var side: = 1.0 if body.aim_dir().dot(cam.global_basis.x) >= 0 else -1.0
	return cam.project_position(origin + Vector2(side * h * 0.62, - h * 0.6), - cam.to_local(feet).z)

func _sample(clock: float) -> void :
	var fist: = _fist()
	_tip = fist
	if not _has_previous:
		_previous = fist
		_previous_clock = clock
		_next = clock
		_has_previous = true
	while _next <= clock + 1e-06:
		var q: = clampf((_next - _previous_clock) / maxf(clock - _previous_clock, 1e-06), 0.0, 1.0)
		points.push_front(_previous.lerp(fist, q))
		sample_times.push_front(_next)
		if points.size() > MAX_POINTS:
			points.pop_back()
			sample_times.pop_back()
		_next += STEP
	_previous = fist
	_previous_clock = clock

func contact(feet: Vector3, h: float, dir: Vector3) -> void :
	if accepted:
		return

	_sample(maxf(_clock, body.combat.prepare_total + body.combat.dash_total))
	anchor = feet - Vector3(dir.x, 0, dir.z).normalized() * h * 0.1 + Vector3.UP * h * 0.5
	_tip = anchor
	impact_h = h
	accepted = true
	age = 0.0
	add_to_group("style_a_comet_contact")
	queue_redraw()

func _height(cam: Camera3D, at: Vector3, h: float) -> float:
	return absf(cam.unproject_position(at + Vector3.UP * h * 0.5).y - cam.unproject_position(at - Vector3.UP * h * 0.5).y)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if points.size() >= 2 and ( not accepted or age < TAIL_LIFE):
		var path: Array[Vector3] = [_tip]
		path.append_array(points.slice(0, MAX_POINTS - 1))
		var h: = _height(cam, _tip, body_h)
		var a: = 1.0 - age / TAIL_LIFE if accepted else 1.0
		for i in range(path.size() - 1, 0, -1):
			var q: = float(i) / path.size()
			var col: = Color(roundf(120 + 135 * (1 - q)) / 255.0, roundf(180 + 60 * (1 - q)) / 255.0, 1, a * 0.8 * (1 - q))
			var width: = maxf(1.0, h * 0.4 * (1 - q))
			var p0: = cam.unproject_position(path[i])
			var p1: = cam.unproject_position(path[i - 1])
			draw_line(p0, p1, col, width, true)
			draw_circle(p0, width * 0.5, col)
			draw_circle(p1, width * 0.5, col)
		var head: = cam.unproject_position(_tip)
		draw_circle(head, h * 0.26, Color(140.0 / 255, 200.0 / 255, 1, 0.45 * a))
		_star(head, h * 0.24, Color(1, 1, 1, a), _clock * 10)
		_star(head, h * 0.12, Color(Color("#bfe0ff"), a), 0)
		for i in 6:
			var q: = fposmod(_clock * 4 + i * 0.17, 1.0)
			var p: = cam.unproject_position(path[mini(path.size() - 1, int(i * 2 + q * 3))])
			p += Vector2( - 0.02 + (_rand(i + floori(_clock / 0.06)) - 0.5) * 0.2, (_rand(i + 3 + floori(_clock / 0.06)) - 0.5) * 0.2) * h
			draw_rect(Rect2(p, Vector2.ONE * maxf(2, h / 22)), Color(Color.WHITE if i % 2 else Color("#8fc4ff"), a))
	if accepted and age < STAR_LIFE:
		var p: = cam.unproject_position(anchor)
		var h: = _height(cam, anchor, impact_h)
		var q: = age / STAR_LIFE
		for i in 10:
			var an: = i * 0.63
			var at: = p + Vector2(cos(an) * (0.2 + 0.8 * q), sin(an) * (0.2 + 0.7 * q) + 0.3 * q * q) * h
			draw_rect(Rect2(at, Vector2.ONE * maxf(2, h / 16)), Color(Color.WHITE if i % 2 else Color("#8fc4ff"), 1 - q))
		_star(p, h * 0.3 * (1 - q), Color(Color("#bfe0ff"), 1 - q), age * 10)

func _rand(n: int) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)

func _star(c: Vector2, radius: float, col: Color, rot: float) -> void :
	if radius < 0.5 or col.a <= 0.0:
		return
	draw_set_transform(c)
	for i in 12:
		var a0: = rot + i * PI / 6
		var a1: = rot + (i + 1) * PI / 6
		var r0: = radius * (0.35 if i % 2 else 1.0)
		var r1: = radius * (0.35 if (i + 1) % 2 else 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * r0, Vector2(cos(a1), sin(a1)) * r1]), col)
	draw_set_transform(Vector2.ZERO)
