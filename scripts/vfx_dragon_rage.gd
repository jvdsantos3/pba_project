extends Control

const BALL: = preload("res://assets/vfx/pmd/dragon_pulse_ball.png")
var user: Node3D
var anchor: Node3D
var mode: = "tell"
var point: = Vector3.ZERO
var body_h: = 1.0
var age: = 0.0
var _generation: = 0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("dragon_rage_fx")
	if is_instance_valid(user):
		_generation = user.combat.prepare_gen

func finish(_pop: = false) -> void :
	queue_free()

func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.is_inside_tree():
		queue_free()
		return
	var battle: = get_node_or_null("/root/Battle")
	if battle != null and not battle.in_battle:
		queue_free()
		return
	if mode == "tell":
		if user.combat.prepare_id != "dragon_rage" or user.combat.prepare_gen != _generation or user.combat.prepare_t <= 0.0:
			queue_free()
			return
		body_h = user.look_height()
		point = user.sprite.global_position + Vector3.UP * body_h * 0.7 + user.aim_dir() * body_h * 0.55
	elif mode == "travel":
		if not is_instance_valid(anchor) or anchor.is_queued_for_deletion():
			queue_free()
			return
		point = anchor.global_position
	age += delta * (user.combat.battle_speed() if mode != "impact" else 1.0)
	if mode == "impact" and age >= 0.5:
		queue_free()
		return
	queue_redraw()

func _ball(at: Vector2, h: float, alpha: float) -> void :
	var frame: = posmod(int(age * 16.0), 4)
	draw_texture_rect_region(BALL, Rect2(at - Vector2.ONE * h * 0.5, Vector2.ONE * h), 
		Rect2(Vector2(frame * 32, 0), Vector2(32, 32)), Color(1, 1, 1, alpha))

func _draw() -> void :

	if not is_instance_valid(user):
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(point):
		return
	var at: = cam.unproject_position(point)
	var h: = absf(cam.unproject_position(point + Vector3.UP * body_h).y - at.y)
	if mode == "tell":
		var p: = clampf(1.0 - user.combat.prepare_t / maxf(user.combat.prepare_total, 0.001), 0.0, 1.0)
		var g: = 1.0 - pow(1.0 - p, 3.0)
		draw_arc(at, h * (0.5 - 0.3 * g), 0, TAU, 64, Color("a89cff", 0.7), 2.0, true)
	elif mode == "travel":
		if not is_instance_valid(anchor):
			return
		at += Vector2(0, h * 0.1)
		_ball(at, h * 1.6, 1.0)


		var path: Vector2 = cam.unproject_position(anchor._aim) - cam.unproject_position(anchor._from)
		for i in 10:
			var q: = i / 10.0
			var a: = age * 20.0 - i * 0.9
			var mote: = at - path * 0.03 * i + Vector2(cos(a), sin(a)) * h * 0.2
			draw_circle(mote, maxf(0.5, h * (0.1 - 0.07 * q)), Color("c8b8ff" if i % 2 else "7a68e8", 0.8 * (1.0 - q)))
	else:

		_ball(at, h * 2.0, 1.0 - age / 0.5)
