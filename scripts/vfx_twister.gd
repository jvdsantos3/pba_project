extends Control


const SPARK: = preload("res://scripts/vfx_style_a.gd")
const LEAVES: = preload("res://assets/vfx/pmd/twister_leaves.png")
var user: Node3D
var target: Node3D
var aim: = Vector3.FORWARD
var point: = Vector3.ZERO
var body_h: = 1.0
var final: = false
var tick_index: = 0
var contact: = false
var reach: = 10.4
var travel: = 0.5
var duration: = 1.0
var age: = 0.0
var ended: = -1.0
var _generation: = 0
var _had_target: = false
var _from: = Vector3.ZERO
var _to: = Vector3.ZERO
var _arrival: = 0.5

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("twister_fx")
	_generation = user.combat.prepare_gen
	_had_target = is_instance_valid(target)
	if contact:
		var spark: = SPARK.new()
		spark.anchor = point - Vector3(aim.x, 0, aim.z).normalized() * body_h * 0.5 + Vector3.UP * body_h * 0.5
		spark.body_h = body_h
		spark.k = 0.6 * [0.6, 0.5, 0.5, 0.7][clampi(tick_index, 0, 3)]
		spark.spark_col = Color("d8e8ff")
		spark.accent = Color("8fb4e8")
		spark.ring_on = final
		spark.ring_scale = 1.0
		add_child(spark)

func latch() -> void :
	body_h = user.look_height()
	_from = user.global_position + aim * body_h * 0.1
	_from.y = user.ground_y()
	_to = user.global_position + aim * reach
	_to.y = _from.y
	if is_instance_valid(target):
		_to = target.global_position
		_to.y = target.ground_y()
	_arrival = maxf(0.001, travel * _from.distance_to(_to) / maxf(reach, 0.001))

func front(clock: float) -> Vector3:
	return _from.lerp(_to, clampf(clock / _arrival, 0.0, 1.0))

func finish(cancelled: bool) -> void :
	if cancelled:
		queue_free()
	elif ended < 0.0:
		ended = age

func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.is_inside_tree() or user.is_queued_for_deletion():
		queue_free()
		return
	var battle: = get_node_or_null("/root/Battle")
	if battle == null or not battle.in_battle or battle.pause_for_evolution or not user.alive() or not user.combat.can_act(true) or user.combat.prepare_gen != _generation:
		queue_free()
		return
	if _had_target and ( not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion()):
		queue_free()
		return
	age += delta * (1.0 if contact else user.combat.battle_speed())
	if contact and age >= 0.46:
		queue_free()
		return
	if not contact:
		if ended < 0.0 and age >= duration:
			ended = duration
		if ended >= 0.0 and age - ended >= 0.2:
			queue_free()
			return

	var cam: = get_viewport().get_camera_3d()
	visible = cam != null and not cam.is_position_behind(point if contact else front(age))
	queue_redraw()

func _draw() -> void :
	if contact:
		return
	var cam: = get_viewport().get_camera_3d()
	var world: = front(minf(age, duration))
	if cam == null or cam.is_position_behind(world):
		return
	var base: = cam.unproject_position(world)
	var h: = absf(cam.unproject_position(world + Vector3.UP * body_h).y - base.y)
	if h <= 0.001:
		return
	base.y -= 4.0
	var fade: = 1.0 if ended < 0.0 else 1.0 - clampf((age - ended) / 0.2, 0.0, 1.0)
	for i in 9:
		var q: = i / 8.0
		var y: = base.y - h * 1.15 * q
		var width: = h * 0.55 * (0.25 + 0.75 * q)
		var phase: = age * 12.0 + i * 0.9
		var centre: = Vector2(base.x + sin(phase) * width * 0.12, y)
		var pts: = PackedVector2Array()
		for j in 65:
			var angle: = TAU * j / 64.0
			pts.append(centre + Vector2(cos(angle) * width, sin(angle) * width * 0.28))
		draw_polyline(pts, Color(Color("e8f0ff" if i % 2 else "8fb4e8"), fade), maxf(2.0, h / 16.0), true)
		var leaf: = Vector2(base.x + cos(phase * 1.3) * width * 0.9, y + sin(phase * 1.3) * width * 0.25)
		var frame: = int(floor((age + i * 0.05) * 18.0)) % 8
		var size: = h * 0.3
		draw_set_transform(leaf, phase)
		draw_texture_rect_region(LEAVES, Rect2( - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(frame * 32, 0, 32, 32), Color(1, 1, 1, 0.9 * fade))
		draw_set_transform(Vector2.ZERO)
