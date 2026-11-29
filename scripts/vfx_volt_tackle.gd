extends Control













var combat: RefCounted = null
var body: Node3D = null
var body_h: = 1.0
var dir: = Vector3.ZERO
var vp: Dictionary = {}
var _wall: = 0.0
var _born: = 0
var _bolts: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_volt_tackle")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	_wall += delta
	var n: = maxi(int(vp.get("n", 8)), 1)
	var life: = maxf(float(vp.get("life_ms", 260.0)) / 1000.0, 0.01)
	var total: = maxf(float(combat.dash_total), 0.001)


	var elapsed: = clampf(total - float(combat.dash_t), 0.0, total)
	while _born < n and elapsed >= total * float(_born) / float(n):
		_bolts.append(_strike(float(_born) / float(n)))
		_born += 1
	var last: Dictionary = _bolts.back()
	if _born >= n and _wall > float(last.get("t", 0.0)) + life:
		queue_free()
		return
	if _wall > 3.0:
		queue_free()
		return
	queue_redraw()




func _strike(p: float) -> Dictionary:
	var flat: = Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	var at: Vector3 = combat._dash_from\
	+ flat * (float(combat.dash_plan) * pow(p, 2.2) + float(vp.get("fwd", 0.25)) * body_h)
	at.y = combat._dash_from.y
	var segs: = maxi(int(vp.get("segs", 5)), 2)
	var jag: = PackedFloat32Array()
	for i in segs + 1:

		var k: = sin(float(_born * 131 + i * 37) * 12.9898) * 43758.5453
		jag.append((k - floor(k) - 0.5) * float(vp.get("jag", 0.35)))
	var tilt: = float(vp.get("tilt", 0.12)) * (1.0 if _born % 2 == 0 else -1.0)
	return {"t": _wall, "at": at, "jag": jag, "tilt": tilt}


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or vp.is_empty():
		return
	var life: = maxf(float(vp.get("life_ms", 260.0)) / 1000.0, 0.01)
	var len_h: = float(vp.get("len", 1.0)) * body_h
	var outer: = Color(String(vp.get("outer", "#fff6a0")))
	var inner: = Color(String(vp.get("inner", "#ffd83a")))
	for b: Dictionary in _bolts:
		var q: = (_wall - float(b.get("t", 0.0))) / life
		if q <= 0.0 or q >= 1.0:
			continue
		var a: = 1.0 - q
		var at: Vector3 = b.get("at", Vector3.ZERO)
		var top: = cam.unproject_position(at + Vector3(0, len_h, 0))
		var foot: = cam.unproject_position(at)
		var down: = (foot - top).rotated(float(b.get("tilt", 0.0)))
		var hpx: = down.length()
		if hpx <= 1.0:
			continue
		var perp: = down.orthogonal() / hpx
		var pts: = PackedVector2Array()
		var jag: PackedFloat32Array = b.get("jag", PackedFloat32Array())
		for i in jag.size():
			pts.append(top + down * (float(i) / float(jag.size() - 1)) + perp * (jag[i] * hpx))
		var co: = Color(outer.r, outer.g, outer.b, a)
		var ci: = Color(inner.r, inner.g, inner.b, a)
		draw_polyline(pts, co, maxf(float(vp.get("w_min", 2.0)), hpx / float(vp.get("w_div", 22.0))), true)
		draw_polyline(pts, ci, maxf(1.0, hpx / float(vp.get("w_div_in", 40.0))), true)
