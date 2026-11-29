extends Control




var body: Node3D
var windup: = 0.8
var _age: = 0.0
var _started: = false
var _hit_t: = -1.0
var _hit_at: = Vector3.ZERO
var _hit_h: = 1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("horn_drill_fx")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit_t >= 0.0:
		_hit_t += d
		if _hit_t > 0.5:
			queue_free()
			return
	elif not is_instance_valid(body) or not body.alive():
		queue_free()
		return
	else:
		var c = body.combat
		if c.dash_t > 0.0:
			_started = true
		if _started and c.dash_over():
			if c._dash_hit and is_instance_valid(body.opponent):
				_hit_at = body.opponent.global_position + Vector3.UP * body.opponent.look_height() * 0.5
				_hit_h = body.opponent.look_height()
				_hit_t = 0.0
			else:
				queue_free()
				return
		elif _age > windup + 1.5:
			queue_free()
			return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if _hit_t >= 0.0:
		_burst(cam)
		return
	var h: float = body.look_height()
	var aim: Vector3 = body.combat.dash_dir if _started and body.combat.dash_dir.length() > 0.1 else body.aim_dir()
	aim.y = 0.0
	aim = aim.normalized() if aim.length() > 0.01 else Vector3.RIGHT
	var grow: = clampf(_age / maxf(windup, 0.01), 0.0, 1.0)
	var length: = h * (0.35 + 0.75 * grow)
	var base_w: Vector3 = body.sprite.global_position + Vector3.UP * h * 0.45 + aim * h * 0.4
	var tip_w: Vector3 = base_w + aim * length
	if cam.is_position_behind(base_w) or cam.is_position_behind(tip_w):
		return
	var base: = cam.unproject_position(base_w)
	var tip: = cam.unproject_position(tip_w)
	var hpx: = absf(cam.unproject_position(body.sprite.global_position + Vector3.UP * h).y - cam.unproject_position(body.sprite.global_position).y)
	var axis: = tip - base
	if axis.length() < 2.0:
		axis = Vector2(hpx * 0.3, 0)
		tip = base + axis
	var n: = Vector2( - axis.y, axis.x).normalized()
	var half: = maxf(hpx * 0.28 * (0.5 + 0.5 * grow), 3.0)
	var a: = 0.9
	draw_polygon(PackedVector2Array([base + n * half, tip, base - n * half]), 
		PackedColorArray([Color(0.9, 0.94, 1.0, a), Color(1, 1, 1, 0.25 * a), Color(0.9, 0.94, 1.0, a)]))

	var rate: = 6.0 * (1.0 + grow)
	for i in 5:
		var s: = fposmod(_age * rate * 0.25 + float(i) / 5.0, 1.0)
		var s2: = minf(s + 0.12, 1.0)
		var p1: = base.lerp(tip, s) + n * half * (1.0 - s)
		var p2: = base.lerp(tip, s2) - n * half * (1.0 - s2)
		draw_line(p1, p2, Color(0.56, 0.69, 0.85, a), maxf(2.0, hpx * 0.035), true)
	draw_polyline(PackedVector2Array([base + n * half, tip, base - n * half]), Color(1, 1, 1, 0.8 * a), maxf(1.5, hpx * 0.02), true)



func _burst(cam: Camera3D) -> void :
	if cam.is_position_behind(_hit_at):
		return
	var c: = cam.unproject_position(_hit_at)
	var hpx: = absf(cam.unproject_position(_hit_at + Vector3.UP * _hit_h).y - c.y)
	var k: = _hit_t / 0.5
	var a: = 1.0 - k
	for i in 16:
		var an: = float(i) / 16.0 * TAU + _hit_t * 12.0
		var r: = hpx * (0.15 + k * 1.6)
		var col: = Color(1, 1, 1, a) if i % 2 == 0 else Color(0.81, 0.88, 1.0, a)
		var sz: = maxf(2.0, hpx * 0.06)
		draw_rect(Rect2(c + Vector2(cos(an) * r, sin(an) * r * 0.5) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col, true)
	var rs: = hpx * 0.6 * (1.0 - k) + 3.0
	var pts: = PackedVector2Array()
	for j in 10:
		var an2: = float(j) * PI / 5.0
		pts.append(c + Vector2(cos(an2), sin(an2)) * (rs if j % 2 == 0 else rs * 0.35))
	draw_colored_polygon(pts, Color(1.0, 0.96, 0.82, a))
