extends Control








var combat: RefCounted = null
var target: Node3D = null
var dir: = Vector3.ZERO
var fp: Dictionary = {}
var anchor: = Vector3.ZERO
var body_h: = 1.0
var _contact: = false
var _age: = 0.0
var _pre: = 0.0


func _ready() -> void :


	if is_instance_valid(target):
		body_h = target.look_height() if target.has_method("look_height") else 1.0
		var back: = Vector3(dir.x, 0.0, dir.z).normalized() * (0.5 * body_h)\
		if Vector2(dir.x, dir.z).length_squared() > 0.0001 else Vector3.ZERO
		anchor = target.global_position - back + Vector3(0, body_h * 0.5, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_mega_fist")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat):
		queue_free()
		return
	if not _contact:

		if float(combat.dash_t) <= 0.0:
			_contact = true
		else:
			_pre += delta * 1000.0
			if _pre > 2000.0:
				queue_free()
				return
			queue_redraw()
			return
	_age += delta * 1000.0
	queue_redraw()
	if _age > float(fp.get("fade_from_ms", 240.0)) + float(fp.get("fade_ms", 180.0)):
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or fp.is_empty():
		return
	var h: = body_h
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, h * 0.5, 0)).y)
	if hpx <= 0.0:
		return


	var lead: = maxf(float(fp.get("lead_ms", 60.0)), 1.0)
	var sc: = 1.0
	if not _contact:
		sc = clampf(1.0 - float(combat.dash_t) * 1000.0 / lead, 0.1, 1.0)
	else:
		var pm: = maxf(float(fp.get("pulse_ms", 200.0)), 1.0)
		sc = 1.0 + float(fp.get("pulse", 0.25)) * sin(clampf(_age / pm, 0.0, 1.0) * PI)
	var a: = 1.0 if not _contact\
	else 1.0 - clampf((_age - float(fp.get("fade_from_ms", 240.0))) / maxf(float(fp.get("fade_ms", 180.0)), 1.0), 0.0, 1.0)
	if a <= 0.001:
		return

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var c: = Vector2(p.x - side * float(fp.get("back", 0.05)) * hpx, 
		p.y - float(fp.get("lift", 0.05)) * hpx)
	var s: float = float(fp.get("size", 0.95)) * hpx * maxf(sc, 0.1)
	var fill: = Color(String(fp.get("col", "#fff2bd")))
	fill.a = a
	var edge: = Color(String(fp.get("edge", "#6b5530")))
	edge.a = a
	_fist(c, s, fill, edge)




func _fist(c: Vector2, s: float, fill: Color, edge: Color) -> void :
	var u: = s / 10.0
	_rect(c + Vector2(-4.5, -3.5) * u, Vector2(9, 7) * u, edge)
	_rect(c + Vector2(-3.0, 3.5) * u, Vector2(6, 2) * u, edge)
	_rect(c + Vector2(-4.0, -3.0) * u, Vector2(8, 6) * u, fill)
	_rect(c + Vector2(-2.5, 3.0) * u, Vector2(5, 2) * u, fill)
	for i in range(1, 4):
		_rect(c + Vector2(-4.0 + i * 2.0 - 0.3, -3.0) * u, Vector2(0.6, 2.4) * u, edge)


func _rect(at: Vector2, size: Vector2, col: Color) -> void :
	draw_rect(Rect2(at, size.max(Vector2(1, 1))), col)
