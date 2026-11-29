extends Control
















const REF_H: = 96.0
const EVENT_MS: = 760.0
const PULSE_MS: = 450.0
const CURE_RESULT_MS: = 520.0
const SPARKLE_END_MS: = 850.0
const SELF_IMPACT_MS: = 270.0




const PERSISTENT: = ["infatuation", "poison", "burn", "freeze", "sleep", "paralysis"]
const TICK: = ["poison", "burn"]

const CURE: = ["sleep", "confusion", "freeze"]

const PET_HEARTS: = preload("res://assets/vfx/pet/hearts_sheet.png")
const OUTLINE_SHADER: = preload("res://shaders/status_outline.gdshader")
const COL_LOVE: = Color("ff80ba")

const COL_POISON: = Color("5a266e")
const COL_POISON_MID: = Color("d27cec")
const COL_POISON_HI: = Color("f6ccff")
const COL_POISON_BURST: = Color("e7abff")
const COL_BURN: = Color("ff6259")
const COL_BURN_BURST: = Color("ff7969")
const COL_ICE: = Color("a9e7ff")
const COL_ICE_BACK: = Color("75c4e9")
const COL_ICE_LINE: = Color("c0f5ff")
const COL_Z: = Color("eddd9b")
const COL_STAR: = Color("ffe18b")
const COL_PARA: = Color("ffdf63")
const COL_PARA_BURST: = Color("fff5b1")
const COL_SPARKLE: = Color("d5f4bf")
const COL_HIT: = Color("fff0bd")
const COL_HIT_HI: = Color("ffffff")
const COL_DEBRIS: = Color("ffe3aa")


static func has_layer(s: String) -> bool:
	return s in PERSISTENT or s == "confusion"


static func has_tick(s: String) -> bool:
	return s in TICK


static func has_cure(s: String) -> bool:
	return s in CURE


var body: Node3D = null


var _t: = 0.0
var _tick_at: = -1000.0
var _tick_kind: = ""
var _cure_at: = -1000.0
var _cure_ok: = false
var _cure_which: = ""
var _self_at: = -1000.0
var _block_at: = -1000.0
var _glow: MeshInstance3D = null
var _love_outline: Control
var _love_material: ShaderMaterial


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void :
	if is_instance_valid(_glow):
		_glow.queue_free()






func fire_tick(kind: String) -> void :
	if not has_tick(kind) or _live() != kind:
		return
	_tick_at = _t
	_tick_kind = kind




func fire_cure(which: String, ok: bool) -> void :
	if not has_cure(which):
		return
	_cure_at = _t
	_cure_ok = ok
	_cure_which = which



func fire_self_hit() -> void :
	if not _confused():
		return
	_self_at = _t




func fire_action_blocked() -> void :
	if _live() != "paralysis":
		return
	_block_at = _t




func _live() -> String:
	if body == null or not is_instance_valid(body) or body.combat == null:
		return ""
	return String(body.combat.status)


func _infatuated() -> bool:
	return is_instance_valid(body) and body.combat != null and body.combat.is_infatuated()


func _confused() -> bool:
	return body != null and is_instance_valid(body) and body.combat != null\
	and float(body.combat.confusion_t) > 0.0


func _age_ms(at: float) -> float:
	return (_t - at) * 1000.0


func _active(at: float) -> bool:
	var age: = _age_ms(at)
	return age >= 0.0 and age < EVENT_MS



func _pulse(at: float) -> float:
	var age: = _age_ms(at)
	if age < 0.0 or age >= EVENT_MS:
		return 0.0
	return sin(minf(1.0, age / PULSE_MS) * PI)



func _resolved(which: String) -> bool:
	return _cure_ok and _cure_which == which and _age_ms(_cure_at) >= CURE_RESULT_MS




func _curing(which: String) -> bool:
	var age: = _age_ms(_cure_at)
	return _cure_which == which and age >= 0.0 and age < SPARKLE_END_MS







func pose() -> Dictionary:
	if body == null or not is_instance_valid(body) or body.combat == null or body.sprite == null:
		return {}
	if not body.alive():
		return {}
	var live: = _live()
	var sleeping: = live == "sleep"

	if sleeping and _resolved("sleep"):
		sleeping = false
	var breathing: = 1.0 + sin(_t * 3.0) * 0.025 if sleeping else 1.0
	var squash: = 0.0
	if _active(_tick_at) and has_tick(_tick_kind):
		squash = _pulse(_tick_at) * 0.07
	var sx: = (1.0 + squash) * (1.12 if sleeping else 1.0)
	var sy: = (breathing - squash) * (0.8 if sleeping else 1.0)
	var lift: = 0.052 if sleeping else 0.0
	var lean: = 0.0

	if _confused() and (_active(_cure_at) or _active(_self_at)):
		var at: = _self_at if _active(_self_at) else _cure_at
		lean += sin(_age_ms(at) * 0.045) * _pulse(at) * 0.07
	var self_age: = _age_ms(_self_at)
	if self_age >= 0.0 and self_age < EVENT_MS:

		var l: = self_age / 200.0 if self_age < 200.0 else maxf(0.0, 1.0 - (self_age - SELF_IMPACT_MS) / 350.0)
		lean += l * 0.16
		if self_age >= SELF_IMPACT_MS and self_age < 340.0:
			sx = 0.82
			sy = 1.1
	if is_equal_approx(sx, 1.0) and is_equal_approx(sy, 1.0) and is_zero_approx(lean) and is_zero_approx(lift):
		return {}
	return {"sx": sx, "sy": sy, "lift": lift, "lean": lean}




func _process(delta: float) -> void :
	if body == null or not is_instance_valid(body) or body.sprite == null:
		queue_free()
		return
	_t += delta
	var show: = has_layer(_live()) or _infatuated() or _confused() or _curing("sleep") or _curing("confusion")\
	or _curing("freeze")
	visible = show
	if show:
		queue_redraw()
	_sync_glow()
	_sync_love_outline()






func _sync_glow() -> void :
	var burning: bool = _live() == "burn" and body.alive()
	if not burning:
		if is_instance_valid(_glow):
			_glow.visible = false
		return
	if not is_instance_valid(_glow):
		_glow = body._vfx().glow_disc(Color("ff302e"))
		_glow.name = "StatusGlow"
		body.add_child(_glow)
	_glow.visible = true
	var pulse: = _pulse(_tick_at)
	var h: float = body.look_height()
	var grow: = 1.1 + pulse * 0.25
	_glow.scale = Vector3(h * grow, h * grow, 1.0)
	_glow.global_position = body.global_position + Vector3.UP * h * 0.45
	var m: StandardMaterial3D = _glow.material_override
	m.albedo_color.a = 0.5 + pulse * 0.45




func _sync_love_outline() -> void :
	var show: bool = _infatuated() and body.alive()
	if not show:
		if is_instance_valid(_love_outline):
			_love_outline.visible = false
		return
	if not is_instance_valid(_love_outline):
		_love_outline = Control.new()
		_love_outline.name = "InfatuationOutline"
		_love_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_love_material = ShaderMaterial.new()
		_love_material.shader = OUTLINE_SHADER
		_love_outline.material = _love_material
		_love_outline.draw.connect(_draw_love_outline)
		add_child(_love_outline)
	_love_outline.visible = true
	_love_material.set_shader_parameter("outline_color", Color(COL_LOVE, 0.85 + sin(_t * 3.0) * 0.1))
	_love_outline.queue_redraw()


func _draw_love_outline() -> void :
	var spr: Sprite3D = body.sprite
	var cam: = get_viewport().get_camera_3d()
	if cam == null or spr.texture == null or cam.is_position_behind(spr.global_position):
		return
	var fs: = Vector2(float(spr.texture.get_width()) / spr.hframes, float(spr.texture.get_height()) / spr.vframes)
	var tex_size: = Vector2(spr.texture.get_width(), spr.texture.get_height())
	var region: = Rect2(Vector2(spr.frame_coords) * fs, fs)
	_love_material.set_shader_parameter("frame_uv", Vector4(region.position.x / tex_size.x, region.position.y / tex_size.y, region.end.x / tex_size.x, region.end.y / tex_size.y))
	var origin: = cam.unproject_position(spr.global_position)
	var h: float = body.look_height()
	var k: = origin.distance_to(cam.unproject_position(spr.global_position + Vector3.UP * h * spr.scale.y)) * spr.pixel_size / maxf(h, 0.001)
	_love_outline.draw_set_transform(origin, 0.0, Vector2(-1.0 if spr.flip_h else 1.0, 1.0))
	_love_outline.draw_texture_rect_region(spr.texture, Rect2(Vector2(( - fs.x * 0.5 + spr.offset.x) * k, - (fs.y * 0.5 + spr.offset.y) * k), fs * k), region)
	_love_outline.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void :
	if body == null or not is_instance_valid(body) or body.sprite == null or not body.alive():
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(body.sprite.global_position):
		return
	var feet: = cam.unproject_position(body.sprite.global_position)
	var hpx: = absf(cam.unproject_position(body.sprite.global_position
		+ Vector3.UP * body.look_height() * body.sprite.scale.y).y - feet.y)
	if hpx <= 1.0:
		return
	var k: = hpx / REF_H
	var t: = _t
	var live: = _live()
	var pulse: = _pulse(_tick_at)

	if live == "freeze":
		_ice(feet, k, t, false)
	if _confused() or _curing("confusion"):
		_confusion(feet, k, t, false)

	match live:
		"poison":
			_poison(feet, k, t, pulse)
		"burn":
			_burn(feet, k, t, pulse)
		"freeze":
			_ice(feet, k, t, true)
		"sleep":
			_sleep(feet, k, t, pulse)
		"paralysis":
			_paralysis(feet, k, t)
	if _confused() or _curing("confusion"):
		_confusion(feet, k, t, true)
	if _infatuated():
		_love_hearts(feet, k, t)
	_sparkles(feet, k)
	_self_hit_spark(feet, k)







func _love_hearts(feet: Vector2, k: float, t: float) -> void :
	var frame_size: = Vector2(float(PET_HEARTS.get_width()) / 4.0, float(PET_HEARTS.get_height()) / 2.0)
	for i in range(3):
		var p: = fposmod(t * 0.5 + float(i) / 3.0, 1.0)
		var at: = _pt(feet, k, sin(float(i) * 5.0 + t * 0.5) * 33.0, -12.0 - p * 70.0)
		var frame: = clampi(int(p * 8.0), 0, 7)
		var size: = Vector2.ONE * maxf(8.0, 14.0 * k)
		var alpha: = minf(1.0, minf(p / 0.12, (1.0 - p) / 0.18))
		draw_texture_rect_region(PET_HEARTS, Rect2(at - size * 0.5, size), Rect2(Vector2(frame % 4, frame / 4) * frame_size, frame_size), Color(1, 1, 1, alpha))


func _poison(feet: Vector2, k: float, t: float, pulse: float) -> void :

	var tox: bool = body != null and is_instance_valid(body) and body.combat != null and bool(body.combat.toxic)
	var heat: = float(body.combat.toxic_n) / float(body.combat.TOXIC_CAP) if tox else 0.0
	var count: = 4 + (3 + int(heat * 3.0) if tox else 0)
	var base: = COL_POISON.darkened(0.35) if tox else COL_POISON
	for i in count:
		var p: = fposmod(t * (0.62 + heat * 0.25) + float(i) * (1.0 / float(count)), 1.0)
		var at: = _pt(feet, k, sin(float(i) * 5.0) * 33.0, -12.0 - p * 61.0)
		var r: = maxf(2.0, (4.0 + sin(p * PI) * 3.0 + pulse * 4.0 + heat * 2.5) * k)
		draw_circle(at, r, base)
		draw_circle(at - Vector2(1.0, 2.0) * k, maxf(1.4, r * 0.65), COL_POISON_MID.darkened(0.25) if tox else COL_POISON_MID)
		draw_circle(at - Vector2(2.0, 3.0) * k, maxf(1.0, 1.5 * k), COL_POISON_HI)
	if not _active(_tick_at) or _tick_kind != "poison":
		return
	var age: = _age_ms(_tick_at)
	for i in 8:
		var at: = _pt(feet, k, cos(float(i)) * age * 0.07, -40.0 + sin(float(i)) * age * 0.06)
		draw_circle(at, maxf(2.0, 3.0 * k), Color(COL_POISON_BURST, pulse * 0.7))




func _burn(feet: Vector2, k: float, t: float, pulse: float) -> void :
	for i in 3:
		var p: = fposmod(t * 0.65 + float(i) / 3.0, 1.0)
		var at: = _pt(feet, k, sin(float(i) * 7.0) * 18.0, -25.0 - p * 43.0)
		draw_rect(Rect2(at, Vector2(maxf(2.0, 2.0 * k), maxf(3.0, 3.0 * k))), COL_BURN)
	if not _active(_tick_at) or _tick_kind != "burn":
		return
	var age: = _age_ms(_tick_at)
	for i in 7:
		var at: = _pt(feet, k, cos(float(i)) * age * 0.08, -40.0 + sin(float(i)) * age * 0.06)
		_star(at, maxf(2.5, 3.0 * k), Color(COL_BURN_BURST, pulse))





func _ice(feet: Vector2, k: float, t: float, front: bool) -> void :
	if not front:
		return
	var pts: = PackedVector2Array([
		_pt(feet, k, -39.0, -10.0), _pt(feet, k, -43.0, -68.0), _pt(feet, k, -22.0, -103.0), 
		_pt(feet, k, 17.0, -107.0), _pt(feet, k, 43.0, -79.0), _pt(feet, k, 39.0, -9.0), 
		_pt(feet, k, 0.0, 1.0), _pt(feet, k, -39.0, -10.0)])
	var fill: = COL_ICE.lerp(COL_ICE_BACK, 0.4)
	draw_colored_polygon(pts, Color(fill, 0.26))
	var w: = maxf(2.0, 2.0 * k)
	draw_polyline(pts, COL_ICE_LINE, w)
	draw_polyline(PackedVector2Array([
		_pt(feet, k, -22.0, -103.0), _pt(feet, k, -11.0, -61.0), _pt(feet, k, -39.0, -10.0)]), 
		Color("a8e5ff"), w * 0.75)
	draw_polyline(PackedVector2Array([
		_pt(feet, k, -11.0, -61.0), _pt(feet, k, 43.0, -79.0)]), Color("d5f8ff"), w * 0.6)
	draw_polyline(PackedVector2Array([
		_pt(feet, k, -11.0, -61.0), _pt(feet, k, 17.0, -107.0)]), Color("d5f8ff66"), w * 0.6)
	var p: = fposmod(t * 0.4, 1.0)
	_star(_pt(feet, k, -36.0 + p * 69.0, -95.0 + p * 70.0), 3.0 * k, Color("efffff"))




func _sleep(feet: Vector2, k: float, t: float, pulse: float) -> void :
	if _resolved("sleep"):
		return
	var bounce: = pulse * 5.0 if _active(_cure_at) and _cure_which == "sleep" else 0.0
	for i in 3:
		var p: = fposmod(t * 0.43 + float(i) / 3.0, 1.0)
		var a: = sin(p * PI)
		var size: = 16.0 + p * 9.0
		_letter_z(_pt(feet, k, 26.0 + p * 34.0, -64.0 - p * 56.0 + bounce), maxf(9.0, size * k), Color(COL_Z, maxf(0.55, a)))




func _confusion(feet: Vector2, k: float, t: float, front: bool) -> void :
	var curing: = _cure_which == "confusion" and _active(_cure_at)
	if _resolved("confusion"):
		return
	var age: = _age_ms(_cure_at)
	var pulse: = _pulse(_cure_at)
	for i in 3:
		var a: = t * 2.0 + float(i) * TAU / 3.0
		if (sin(a) >= 0.0) != front:
			continue
		var x: = cos(a) * 27.0
		var y: = -86.0 + sin(a) * 7.0
		var alpha: = 1.0
		if curing and _cure_ok and age > 330.0:
			x += cos(a) * (age - 330.0) * 0.16
			y -= (age - 330.0) * 0.08
			alpha = maxf(0.0, 1.0 - (age - 330.0) / 190.0)
		elif curing:
			x *= 1.0 - pulse * 0.55
		_star(_pt(feet, k, x, y), maxf(4.0, 10.0 * k), Color(COL_STAR, alpha))




func _paralysis(feet: Vector2, k: float, t: float) -> void :
	var w: = maxf(3.5, 4.5 * k)
	var places: = [Vector2(-34.0, -43.0), Vector2(28.0, -43.0), Vector2(0.0, -81.0)]
	for i in 3:
		var base: Vector2 = places[i]
		var a: = 0.5 + 0.5 * sin(t * 12.0 + float(i) * 3.0)
		var col: = Color(COL_PARA, maxf(0.6, a))
		draw_polyline(PackedVector2Array([
			_pt(feet, k, base.x - 6.0, base.y - 15.0), _pt(feet, k, base.x + 7.0, base.y - 4.0), 
			_pt(feet, k, base.x - 3.0, base.y + 3.0), _pt(feet, k, base.x + 9.0, base.y + 16.0)]), 
			col, w)
	if not _active(_block_at):
		return
	var pulse: = _pulse(_block_at)
	draw_polyline(PackedVector2Array([
		_pt(feet, k, -34.0, -55.0), _pt(feet, k, -16.0, -73.0), _pt(feet, k, 2.0, -54.0), 
		_pt(feet, k, 21.0, -76.0), _pt(feet, k, 34.0, -40.0), _pt(feet, k, 10.0, -23.0), 
		_pt(feet, k, -9.0, -36.0), _pt(feet, k, -34.0, -55.0)]), 
		Color(COL_PARA_BURST, 0.45 + pulse * 0.55), w)





func _sparkles(feet: Vector2, k: float) -> void :
	if not _cure_ok or not has_cure(_cure_which):
		return
	var age: = _age_ms(_cure_at)
	if age < CURE_RESULT_MS or age >= SPARKLE_END_MS:
		return
	var r: = 4.0 * (1.0 - (age - CURE_RESULT_MS) / 330.0) * k
	for i in 5:
		_star(_pt(feet, k, cos(float(i) * 1.3) * 35.0, -70.0 + sin(float(i) * 1.3) * 25.0), r, COL_SPARKLE)




func _self_hit_spark(feet: Vector2, k: float) -> void :
	var age: = _age_ms(_self_at)
	if age < SELF_IMPACT_MS or age >= EVENT_MS:
		return
	var p: = (age - SELF_IMPACT_MS) / 170.0
	if p < 1.0:
		_star(_pt(feet, k, 7.0, -39.0), maxf(4.0, 24.0 * (1.0 - p) * k), COL_HIT)
		_star(_pt(feet, k, 7.0, -39.0), maxf(2.0, 12.0 * (1.0 - p) * k), COL_HIT_HI)
	var d: = (age - SELF_IMPACT_MS) * 0.1
	var a: = maxf(0.0, 1.0 - (age - SELF_IMPACT_MS) / 400.0)
	for i in 5:
		var dir: = Vector2(cos(float(i) * 2.1), sin(float(i) * 2.1)) * d
		draw_rect(Rect2(_pt(feet, k, 7.0 + dir.x, -39.0 + dir.y), 
			Vector2(maxf(2.0, 3.0 * k), maxf(2.0, 3.0 * k))), Color(COL_DEBRIS, a))





func _pt(feet: Vector2, k: float, x: float, y: float) -> Vector2:
	return feet + Vector2(x * k, y * k)



func _star(c: Vector2, rad: float, col: Color) -> void :
	if rad < 0.5 or col.a <= 0.0:
		return
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = float(i) * PI / 5.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (rad * (0.42 if i % 2 == 1 else 1.0)))
	for i in 10:
		draw_colored_polygon(PackedVector2Array([c, pts[i], pts[(i + 1) % 10]]), col)



func _letter_z(c: Vector2, size: float, col: Color) -> void :
	if col.a <= 0.0 or size < 1.0:
		return
	var w: = size * 0.9
	var h: = size * 0.62
	draw_polyline(PackedVector2Array([
		c + Vector2( - w * 0.5, - h * 0.5), c + Vector2(w * 0.5, - h * 0.5), 
		c + Vector2( - w * 0.5, h * 0.5), c + Vector2(w * 0.5, h * 0.5)]), 
		col, maxf(3.0, size * 0.28))
