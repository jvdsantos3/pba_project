extends Control







var body: Node3D = null
var gp: Dictionary = {}
var _t: = 0.0
var _r: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_head_glint")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	if not is_instance_valid(body) or body.get("combat") == null:
		queue_free()
		return
	var c = body.combat
	if c.prepare_t <= 0.0 or c.prepare_total <= 0.0:
		queue_free()
		return
	_r = clampf(1.0 - c.prepare_t / c.prepare_total, 0.0, 1.0)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body == null:
		return
	var spr: Sprite3D = body.get("sprite")
	var feet: Vector3 = spr.global_position if is_instance_valid(spr) else body.global_position
	var h: float = float(body.look_height())
	if is_instance_valid(spr):
		h *= absf(spr.scale.y)
	var hpx: = absf(cam.unproject_position(feet - Vector3.UP * h * 0.5).y\
	- cam.unproject_position(feet + Vector3.UP * h * 0.5).y)
	if hpx <= 0.0:
		return

	var d: Vector3 = body.aim_dir() if body.has_method("aim_dir") else body.facing
	var side: = 1.0 if d.dot(cam.global_transform.basis.x) >= 0.0 else -1.0
	var head: = cam.unproject_position(feet + Vector3.UP * (h * float(gp.get("up", 0.78))))
	var p: = head + Vector2(side * float(gp.get("fwd", 0.32)) * hpx, 0.0)
	var s0: = float(gp.get("size0", 0.05))
	var rad: = hpx * (s0 + float(gp.get("size1", 0.2)) * _r * _r)
	var a0: = float(gp.get("alpha0", 0.4))
	var alpha: = a0 + (1.0 - a0) * _r
	_star(p, rad, Color(1.0, 1.0, 1.0, alpha), _t * 1000.0 * float(gp.get("spin", 0.004)))




func _star(c: Vector2, rad: float, col: Color, rot: float) -> void :
	if rad < 0.5 or col.a <= 0.0:
		return
	for i in 8:
		var a0: = rot + float(i) * PI / 4.0
		var a1: = rot + float(i + 1) * PI / 4.0
		var r0: = rad * (0.35 if i % 2 == 1 else 1.0)
		var r1: = rad * (0.35 if (i + 1) % 2 == 1 else 1.0)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r0, c + Vector2(cos(a1), sin(a1)) * r1]), col)
