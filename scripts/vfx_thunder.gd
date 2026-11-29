extends Control








const YEL: = Color("ffe94a")
const GLOW: = Color(1.0, 0.63, 0.08, 0.35)
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const BOLT_LIFE: = 0.42
const ARC_LIFE: = 1.1

var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.5
var caster: Node3D = null

const CALL: = 0.22
var _age: = 0.0
var _hit_t: = -1.0
var _foes: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_thunder")
	material = get_node("/root/Vfx").silhouette_canvas_material()



func strike(foes: Array) -> void :
	if _hit_t >= 0.0:
		return
	_hit_t = 0.0
	_foes = foes
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx != null:
		vfx.style_a_seismic_ground(anchor, body_h, true)
		vfx.style_a_contact_sheet(anchor + Vector3.UP * body_h * 0.4, body_h, Vector3.RIGHT, {"sheet": "discharge_hit", "size": 3.4})


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit_t >= 0.0:
		_hit_t += d
		if _hit_t > ARC_LIFE + 0.1:
			queue_free()
			return
	elif _age > windup + 1.5:
		queue_free()
		return
	queue_redraw()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()


func _jag(a: Vector2, b: Vector2, seed: float, amp: float, n: int) -> PackedVector2Array:
	var dv: = b - a
	var l: = maxf(dv.length(), 0.001)
	var nv: = Vector2( - dv.y, dv.x) / l
	var pts: = PackedVector2Array([a])
	for i in range(1, n):
		var q: = float(i) / n
		pts.append(a + dv * q + nv * ((_rnd(seed + i * 7.3) - 0.5) * 2.0 * amp * pow(sin(PI * q), 0.6)))
	pts.append(b)
	return pts


func _stroke(pts: PackedVector2Array, w: float, a: float) -> void :
	if a <= 0.01 or pts.size() < 2:
		return
	draw_polyline(pts, Color(GLOW, GLOW.a * a), w * 1.9, true)
	draw_polyline(pts, Color(YEL, a), w, true)
	draw_polyline(pts, Color(1, 1, 1, a), w * 0.45, true)


func _draw() -> void :
	var cam: = _cam()
	if cam == null or cam.is_position_behind(anchor):
		return
	var feet: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - feet.y) * ART_BOOST, ART_MIN_PX)
	var top: = cam.unproject_position(anchor + Vector3.UP * body_h * 2.6)
	top.y = minf(top.y, feet.y - hpx * 2.4)
	var fxc: = feet + Vector2(0, - hpx * 0.5)
	var struck: = _hit_t >= 0.0
	var sky_top: = Vector2(top.x, - hpx * 0.4)
	_charge(hpx)

	var glow: = 0.0
	if not struck and _age >= windup:
		glow = clampf((_age - windup) / CALL, 0.0, 1.0)
	elif struck:
		glow = 1.0 - clampf(_hit_t / 0.3, 0.0, 1.0)
	if glow > 0.0:
		for i in 6:
			var r: = hpx * (0.6 + i * 0.45)
			draw_circle(Vector2(top.x, maxf(top.y - hpx * 0.8, 0.0)), r, Color(1.0, 0.98, 0.78, 0.09 * glow))
	if not struck:
		return
	if _hit_t < BOLT_LIFE:
		var a: = 1.0 - clampf((_hit_t - 0.16) / 0.26, 0.0, 1.0)
		var seed: = floorf(_hit_t / 0.045) * 13.0
		var start: = sky_top
		var end: = feet + Vector2((_rnd(seed) - 0.5) * hpx * 0.1, 0)
		var n: = maxi(6, roundi(start.distance_to(end) / (hpx * 0.22)))
		var pts: = _jag(start, end, seed, hpx * 0.18, n)
		var w: = maxf(5.0, hpx * 0.34)
		_stroke(pts, w, a)
		for k in 5:
			var i: = 1 + int(_rnd(seed + k * 3.0) * (pts.size() - 2))
			var an: = PI * 0.5 + (_rnd(seed + k) - 0.5) * 2.4
			var tip: Vector2 = pts[i] + Vector2(cos(an), sin(an)) * hpx * (0.5 + _rnd(seed + k * 5.0) * 0.6)
			_stroke(_jag(pts[i], tip, seed + k, hpx * 0.1, 4), w * 0.35, a * 0.85)
		draw_rect(Rect2(fxc.x - hpx * 0.18, sky_top.y, hpx * 0.36, feet.y - sky_top.y), Color(1.0, 0.965, 0.75, a * 0.5))
	_ground_arcs(feet, hpx)
	_bone_flash()




func _charge(hpx_foe: float) -> void :
	if not is_instance_valid(caster) or caster.sprite == null:
		return
	var cam: = _cam()
	var feet: = cam.unproject_position(caster.sprite.global_position)
	var head: = cam.unproject_position(caster.sprite.global_position + Vector3.UP * caster.look_height())
	var h: = maxf(absf(feet.y - head.y) * ART_BOOST, ART_MIN_PX * 0.6)
	var mid: = feet.lerp(head, 0.5)
	if _age < windup and _hit_t < 0.0:
		var k: = _age / maxf(windup, 0.001)
		var ph: = floorf(_age / 0.04)
		for i in 5:
			if _rnd(ph * 3.0 + i) > 0.35 + 0.5 * k:
				continue
			var an: = _rnd(ph + i * 7.0) * TAU
			var r0: = h * 0.25
			var r1: = h * (0.45 + 0.25 * k)
			_stroke(_jag(mid + Vector2(cos(an), sin(an)) * r0, mid + Vector2(cos(an), sin(an)) * r1, ph + i, h * 0.06, 4), 
				maxf(1.5, h * 0.035 * (1.0 + k)), 0.9)
	var up: = _age - windup
	if up >= 0.0 and up < CALL:
		var a: = 1.0 if up < CALL * 0.7 else 1.0 - (up - CALL * 0.7) / (CALL * 0.3)
		var seed: = floorf(up / 0.04) * 11.0
		var from: = head + Vector2(0, h * 0.1)
		var to: = Vector2(from.x + h * 0.4, - h * 0.5)
		_stroke(_jag(from, to, seed, h * 0.15, maxi(6, roundi(from.distance_to(to) / (h * 0.3)))), maxf(3.0, hpx_foe * 0.16), a)



func _ground_arcs(feet: Vector2, hpx: float) -> void :
	if _hit_t > ARC_LIFE:
		return
	var a: = 1.0 - clampf((_hit_t - 0.9) / 0.9, 0.0, 1.0)
	var ph: = floorf(_hit_t / 0.05)
	for i in 11:
		var an: = float(i) / 11.0 * TAU + 0.3
		var l: = hpx * (1.0 + 0.9 * _rnd(i + 3.0)) * _ease(_hit_t / 0.22)
		var tip: = feet + Vector2(cos(an), sin(an) * 0.38) * l
		_stroke(_jag(feet + Vector2(0, 2), tip, i * 5.0 + ph, hpx * 0.05, 6), maxf(2.0, hpx * 0.05), 
			a * (1.0 if _rnd(ph + i) > 0.35 else 0.25))



func _bone_flash() -> void :
	if _hit_t > 0.5:
		return
	var on: = int(_hit_t / 0.055) % 2 == 0
	var col: = Color(1, 1, 1, 0.85) if on else Color(0, 0, 0, 0.8)
	col.a *= 1.0 - clampf((_hit_t - 0.35) / 0.15, 0.0, 1.0)
	for foe in _foes:
		if is_instance_valid(foe) and foe.sprite != null and foe.sprite.texture != null:
			_silhouette(foe, col)


func _silhouette(foe: Node3D, col: Color) -> void :
	var spr: Sprite3D = foe.sprite
	var cam: = _cam()
	var fs: = Vector2(spr.texture.get_width() / spr.hframes, spr.texture.get_height() / spr.vframes)
	var feet: Vector3 = spr.global_position
	var head: Vector3 = feet + Vector3.UP * foe.look_height() * spr.scale.y
	var k: = absf(cam.unproject_position(head).y - cam.unproject_position(feet).y) * spr.pixel_size / maxf(foe.look_height(), 0.001)
	var o: = cam.unproject_position(feet)
	var fl: = -1.0 if spr.flip_h else 1.0
	draw_set_transform(o, 0.0, Vector2(fl, 1.0))
	draw_texture_rect_region(spr.texture, Rect2(Vector2(( - fs.x * 0.5 + spr.offset.x) * k, - (fs.y * 0.5 + spr.offset.y) * k), fs * k), 
		Rect2(Vector2(spr.frame_coords.x * fs.x, spr.frame_coords.y * fs.y), fs), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
