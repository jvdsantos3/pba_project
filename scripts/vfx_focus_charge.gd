extends Control





var body: Node3D
var generation: = 0
var _banged: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_focus_charge")


func _f() -> float:
	var c = body.combat
	return clampf(1.0 - c.prepare_t / maxf(c.prepare_total, 0.001), 0.0, 1.0)


func _alive() -> bool:
	if not is_instance_valid(body) or not body.alive():
		return false
	var c = body.combat
	return c.prepare_gen == generation and c.prepare_id == "focus_punch" and c.prepare_t > 0.0


func _process(_delta: float) -> void :
	if not _alive():
		queue_free()
		return
	if not _banged and _f() > 0.85:
		_banged = true
		var vfx: = get_node_or_null("/root/Vfx")
		var bang = vfx.emote("bang", body.head_pos(0.05), 1.0, 0.5) if vfx != null else null
		if bang != null:
			var h: float = body.look_height()
			bang.get_parent().remove_child(bang)
			body.add_child(bang)
			bang.position = Vector3(0.0, h + 0.1, 0.0)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not _alive():
		return
	var h: float = body.look_height()
	var fwd: Vector3 = body.aim_dir()
	var fist: = body.global_position + fwd * (0.18 * h) + Vector3(0, 0.42 * h, 0)
	var p: = cam.unproject_position(fist)
	var hpx: = absf(cam.unproject_position(body.global_position).y - cam.unproject_position(body.global_position + Vector3(0, h, 0)).y)
	if hpx <= 0.0:
		return
	var f: = _f()
	var t: = Time.get_ticks_msec() / 1000.0
	var r: = (0.07 + 0.36 * f) * hpx * (1.0 + 0.08 * sin(t * 40.0))
	for i in 6:
		var k: = float(6 - i) / 6.0
		draw_circle(p, r * (0.6 + 1.5 * k), Color(1.0, 0.89, 0.55, 0.09 * f * (1.0 - k * 0.4)))
	draw_circle(p, r * 0.55, Color(1.0, 0.94, 0.62, 0.9 * f))
	draw_circle(p, r * 0.32, Color(1.0, 0.99, 0.9, 0.95 * f))
	for i in 14:
		var q: = fposmod(t * 1.6 + _h(i, 1.0), 1.0)
		var ang: = _h(i, 2.0) * TAU
		var d: = (1.0 - q) * (0.7 + 0.7 * _h(i, 3.0)) * hpx
		draw_circle(p + Vector2(cos(ang) * d, sin(ang) * d * 0.6), maxf(1.5, hpx * 0.03), Color(1.0, 0.91, 0.6, 0.9 * q * f))


static func _h(i: int, salt: float) -> float:
	return fposmod(sin(float(i) * 127.1 + salt * 311.7) * 43758.5453, 1.0)
