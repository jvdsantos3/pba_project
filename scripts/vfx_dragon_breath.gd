extends Control

const CONTACT_SPARK: = preload("res://scripts/vfx_style_a.gd")
const STREAM_SHADER: = preload("res://shaders/dragon_breath.gdshader")
var user: Node3D
var target: Node3D
var aim: = Vector3.FORWARD
var mode: = "stream"
var point: = Vector3.ZERO
var body_h: = 1.0
var final: = false
var tick_index: = 0
var reach: = 8.4
var travel: = 0.36
var age: = 0.0
var ended: = -1.0
var _generation: = 0
var _had_target: = false
var _mouth: = Vector3.ZERO
var _end: = Vector3.ZERO
var _height: = 1.0
var _beam: Control
var _mat: ShaderMaterial

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("dragon_breath_fx")
	_generation = user.combat.prepare_gen
	_had_target = is_instance_valid(target)
	if mode == "stream":
		_beam = Control.new()
		_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = STREAM_SHADER
		_beam.material = _mat
		add_child(_beam)
		_beam.draw.connect(_draw_beam)
	if mode == "contact":
		var spark: = CONTACT_SPARK.new()
		spark.anchor = point - aim * body_h * 0.4
		spark.body_h = body_h
		spark.k = 1.1 * [0.8, 0.6, 0.6, 0.6, 1.3][clampi(tick_index, 0, 4)]
		spark.spark_col = Color("d0d8ff")
		spark.accent = Color("6a8ae8")
		spark.ring_on = final
		spark.ring_scale = 1.0
		add_child(spark)
	_sample()

func _sample() -> void :
	if mode == "contact" or (_had_target and not get_node("/root/Moves")._stream_target_live(target)):
		return
	var heading: Vector3 = get_node("/root/Moves")._stream_aim(user, aim, target)
	_height = user.look_height()
	var moves: = get_node("/root/Moves")
	_mouth = moves._breath_mouth(user, heading)
	_end = _mouth + moves._breath_axis(user, heading, target) * reach
	if user.confusion_t <= 0.0 and is_instance_valid(target) and target.alive():
		var centre: Vector3 = moves._breath_point(target, heading)
		if _mouth.distance_to(centre) <= reach:
			_end = _mouth + moves._breath_axis(user, heading, target) * _mouth.distance_to(centre)

func finish(cancelled: bool) -> void :
	if cancelled:
		queue_free()
	elif ended < 0.0:
		_sample()
		ended = age

func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.is_inside_tree() or user.is_queued_for_deletion():
		queue_free()
		return
	var battle: = get_node_or_null("/root/Battle")
	if battle == null or not battle.in_battle or battle.pause_for_evolution or not user.alive() or not user.combat.can_act(true) or user.combat.prepare_gen != _generation:
		queue_free()
		return
	if _had_target and ( not is_instance_valid(target) or target.is_queued_for_deletion()):
		queue_free()
		return
	if mode == "tell" and (user.combat.prepare_id != "dragon_breath" or user.combat.prepare_t <= 0.0):
		queue_free()
		return
	if mode == "contact":
		var cam: = get_viewport().get_camera_3d()
		visible = cam != null and not cam.is_position_behind(point - aim * body_h * 0.4)
	age += delta * (1.0 if mode == "contact" else user.combat.battle_speed())
	if mode != "contact" and ended < 0.0:
		_sample()
	if mode == "contact" and age >= 0.5 or ended >= 0.0 and age - ended >= 0.28:
		queue_free()
		return
	queue_redraw()
	if is_instance_valid(_beam):
		_beam.queue_redraw()

func _hpx(cam: Camera3D, at: Vector3, h: float) -> float:
	return absf(cam.unproject_position(at + Vector3.UP * h).y - cam.unproject_position(at).y)

func _draw() -> void :
	if not is_instance_valid(user):
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if mode == "contact":
		if cam.is_position_behind(point):
			return
		var at: = cam.unproject_position(point)
		var h: = _hpx(cam, point, body_h)
		var fade: = clampf(1.0 - age / 0.26, 0.0, 1.0)
		for k in 4:
			var q: = fposmod(age * 4.0 + k * 0.25, 1.0)
			var r: = h * (0.7 - 0.5 * q)
			var pts: = PackedVector2Array()
			for i in 33:
				var a: = age * 10.0 + k + i * 4.2 / 32.0
				pts.append(at + Vector2(cos(a) * r * 0.7, sin(a) * r) + Vector2(0, h * 0.05))
			draw_polyline(pts, Color("bfd0ff" if k % 2 else "6a82ff", fade * 0.9), maxf(2, h * 0.05), true)
		if final:
			var q: = clampf(age / 0.5, 0.0, 1.0)
			var r: = h * (0.2 + 0.9 * (1.0 - pow(1.0 - q, 3.0)))
			var pts: = PackedVector2Array()
			for i in 65:
				var a: = TAU * i / 64.0
				pts.append(at + Vector2(cos(a) * r, sin(a) * r * 0.85))
			draw_polyline(pts, Color("8fa4ff", 1.0 - q), maxf(2, h / 12.0 * (1.0 - q)), true)
		return
	if cam.is_position_behind(_mouth):
		return
	var at: = cam.unproject_position(_mouth)
	var h: = _hpx(cam, _mouth, _height)
	if mode == "tell":
		var p: = clampf(1.0 - user.combat.prepare_t / maxf(user.combat.prepare_total, 0.001), 0.0, 1.0)
		var g: = 1.0 - pow(1.0 - p, 3.0)
		draw_circle(at, h * (0.08 + 0.2 * g), Color("7a8aff", 0.7))
		draw_arc(at, h * 0.45 * (1.2 - 0.3 * g), 0, TAU, 64, Color("bfc8ff", 0.7 * g), maxf(1.5, h / 26.0), true)

func _draw_beam() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_mouth) or cam.is_position_behind(_end):
		return
	var mouth: = cam.unproject_position(_mouth)
	var end: = cam.unproject_position(_end)
	var h: = _hpx(cam, _mouth, _height)
	var delta: = end - mouth
	if h <= 0.001 or delta.length_squared() <= 0.001:
		return
	var axis: = delta.normalized()
	var normal: = Vector2( - axis.y, axis.x)
	var length: = delta.length() + h * 0.1
	var arrival: = travel * _mouth.distance_to(_end) / maxf(reach, 0.001)
	var head: = length * minf(1.0, age / maxf(arrival, 0.001))
	var tail: = 0.0 if ended < 0.0 else length * clampf((age - ended) / 0.28, 0.0, 1.0)
	if head <= tail + 2.0:
		return
	_mat.set_shader_parameter("length_h", length / h)
	_mat.set_shader_parameter("head_h", head / h)
	_mat.set_shader_parameter("tail_h", tail / h)
	_mat.set_shader_parameter("height_px", h)
	_mat.set_shader_parameter("age", age)
	_mat.set_shader_parameter("retract", ended >= 0.0)
	var pts: = PackedVector2Array()
	var uv: = PackedVector2Array()
	for side in [-1.0, 1.0]:
		for i in 33:
			var u: = lerpf(tail, head, (i if side < 0 else 32 - i) / 32.0)
			pts.append(mouth + axis * u + normal * h * 0.45 * side + Vector2(0, h * 0.12 * u / length))
			uv.append(Vector2(u / h, 0.45 * side))
	_beam.draw_polygon(pts, PackedColorArray([Color.WHITE]), uv)
