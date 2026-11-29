extends Control







const TRAIL_STEP: = 0.028
const TRAIL_LIFE: = 0.2
const CUE_LIFE: = 0.2



const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const BUBBLE_K: = 3.6


const AIR_CUTTER: = preload("res://assets/vfx/status/air_cutter.svg")
const SEED_TEX: = preload("res://assets/vfx/pmd/seed_rse.png")
const TRI_TEX: = preload("res://assets/vfx/pmd/tri_attack.png")
const CHEVRON_TEX: = preload("res://assets/vfx/pmd/sonic_boom_chevron.png")
const TRI_COLS: = [Color("ff5a30"), Color("ffe04a"), Color("5ac8ff")]
const MUD_TEX: = preload("res://assets/vfx/pmd/mud_shot_ball.png")
const ACID_TEX: = preload("res://assets/vfx/pmd/acid_purple.png")
const GLOB_TEX: = preload("res://assets/vfx/pmd/poison_ball_ranger.png")
const GUST_TEX: = preload("res://assets/vfx/pmd/gust_wind.png")
const SILVER: = [Color("ffffff"), Color("dfe6f4"), Color("b9c2dc"), Color("e8d8ff")]
const FIRE: = Color8(255, 138, 42)
const FIRE_LIGHT: = Color8(255, 217, 168)
const WATER: = Color8(74, 168, 255)
const WATER_LIGHT: = Color8(200, 232, 255)
const GRASS: = Color8(91, 209, 106)
const GRASS_LIGHT: = Color8(200, 245, 201)
const POISON: = Color8(176, 92, 214)
const POISON_LIGHT: = Color8(230, 194, 245)

var anchor: Node3D
var cue: = ""
var cue_pos: = Vector3.ZERO
var art: = ""
var body_h: = 1.0
var caster_h: = 1.0
var dir: = Vector3.LEFT
var leaf_i: = 0
var head_scale: = 1.0
var k: = 1.0
var start_world: = Vector3.ZERO
var shot_range: = 1.0
var ground_y: = 0.0
var target: Node3D = null
var ground_hit: = false

var _t: = 0.0
var _live: = true
var _end_t: = 0.0
var _pop: = false
var _world: = Vector3.ZERO
var _have_world: = false
var _screen: = Vector2.ZERO
var _angle: = 0.0
var _last_sample: = -1.0
var _samples: Array = []
var _hpx: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if art != "":
		add_to_group("style_a_projectile_art")



func finish(pop: = false) -> void :
	_live = false
	_pop = pop
	_end_t = _t
	if anchor != null and is_instance_valid(anchor):
		_world = anchor.global_position
		_have_world = true


func _process(delta: float) -> void :
	_t += delta
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		queue_free()
		return
	if cue != "":
		_world = cue_pos
		_have_world = true
	elif _live and is_instance_valid(anchor):
		_world = anchor.global_position
		_have_world = true
	if _have_world:
		_screen = cam.unproject_position(_world)
		var ahead: = cam.unproject_position(_world - dir * 0.5)
		if ahead.distance_to(_screen) > 0.5:
			_angle = (ahead - _screen).angle()
		var unlaunched: bool = art in ["swift", "magical_leaf"] and is_instance_valid(anchor) and not bool(anchor.get("launched"))
		if cue == "" and _live and not unlaunched and (_last_sample < 0.0 or _t - _last_sample >= TRAIL_STEP):
			_last_sample = _t
			_samples.append({"pos": _world, "t": _t, "p": _p_at(_world), "i": _samples.size()})
	if art == "water_gun" or art == "ember":
		modulate.a = 1.0 if _live else clampf(1.0 - (_t - _end_t) / 0.16, 0.0, 1.0)
	if art in ["rock_lift", "electro_lift", "tri_attack_lift", "air_slash_lift"] and _live and _t >= shot_range:
		finish()
	queue_redraw()
	if not _live:
		var hold: float = 0.27 if _pop else TRAIL_LIFE
		if art == "rock_throw" and (target != null or ground_hit):
			hold = ROCK_HOLD + ROCK_FALL
		if _t - _end_t > hold:
			queue_free()



func _p_at(world: Vector3) -> float:
	return clampf(start_world.distance_to(world) / maxf(shot_range, 0.01), 0.0, 1.0)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not _have_world:
		return
	var a_lo: = cam.unproject_position(_world - Vector3(0, body_h * 0.5, 0))
	var a_hi: = cam.unproject_position(_world + Vector3(0, body_h * 0.5, 0))
	var hpx: = maxf(absf(a_lo.y - a_hi.y) * ART_BOOST, ART_MIN_PX)
	if art == "air_cutter":
		hpx = maxf(absf(a_lo.y - a_hi.y), 24.0)
	_hpx = hpx
	if hpx <= 0.0:
		return
	if cue != "":
		_draw_cue(hpx)
		return

	if art == "water_gun":
		_hose_art(hpx)
	elif art == "ember":
		_scatter_art(hpx)

	for s in _samples:
		var age: float = _t - float(s.t)
		if art == "water_gun" or art == "ember":
			continue
		var life: = 0.12 if art in ["swift", "magical_leaf"] else TRAIL_LIFE
		if age > life:
			continue
		var a: = 0.9 * (1.0 - age / life)
		if a <= 0.02:
			continue
		var p: Vector2 = cam.unproject_position(s.pos)
		_draw_trail(p, hpx, a, float(s.p), age / life)
	var banded: = art == "water_gun" or art == "ember"
	if _live and not banded and not (art in ["swift", "magical_leaf"] and is_instance_valid(anchor) and not bool(anchor.get("launched"))):
		_draw_head(_screen, hpx, 1.0)
	elif art == "rock_throw" and (target != null or ground_hit):
		_rock_contact(hpx, _t - _end_t)
	if _pop:
		_draw_pop(_screen, hpx, _t - _end_t)



func _draw_head(p: Vector2, hpx: float, a: float) -> void :
	match art:
		"air_cutter":
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var size: = Vector2(64, 96) * hpx / 73.0
			draw_set_transform(p, _travel_angle(), Vector2.ONE)
			draw_texture_rect(AIR_CUTTER, Rect2( - size * 0.5, size), false, Color(1, 1, 1, a))
			draw_set_transform(Vector2.ZERO)
		"bubble":
			var w: = sin(_t * 20.0)
			var bk: = BUBBLE_K * hpx
			_bubble(p + Vector2(-0.02, -0.083) * bk, 0.052 * bk, a * 0.9, w)
			_bubble(p + Vector2(0.094, 0.052) * bk, 0.06 * bk, a, - w)
			_bubble(p + Vector2(-0.083, 0.094) * bk, 0.044 * bk, a, w)
		"razor_leaf":
			_glow(p, 0.15 * hpx, GRASS, a * 0.7)
			_leaf(p, 0.15 * hpx, _t * 20.0 + leaf_i * 2.1, a)
		"poison_sting":
			_glow(p, 0.125 * hpx, POISON, a * 0.7)
			_needle(p, 0.125 * hpx, _angle, a)
		"silk_thread":
			_silk_thread(p, hpx)
		"water_pulse":
			_water_pulse(p, hpx)
		"swift":
			_swift_star(p, hpx, 0.4, a, _t * 6.0)
		"magical_leaf":
			_magic_leaf(p, 0.085 * hpx, _t * 9.0 + leaf_i * 1.7, a, leaf_i)
		"rock_throw":
			_rock_flight(p, hpx)
		"rock_lift":
			_rock_lift(p, hpx)
		"seed_bomb":
			_seed_bomb(p, hpx * 0.7, _p_at(_world) * 6.0, 1.0)
		"silver_wind":
			_silver_wind(p, hpx)
		"gust":
			_gust_swirl(p, hpx)
		"sand_attack":
			_sand_cloud(p, hpx)
		"pay_day":
			_coin_px(p, hpx, _t * 14.0, 1.0)
		"egg_bomb":
			_egg_bomb_px(p, hpx, _t, 1.0)
		"acid":
			var af: = int(_t * 10.0) % 4
			var asz: = hpx * 0.7
			draw_texture_rect_region(ACID_TEX, Rect2(p - Vector2(asz, asz) * 0.5, Vector2(asz, asz)), Rect2(Vector2(af * 24, 0), Vector2(24, 24)), Color.WHITE)
		"sludge":
			var wob: = 1.0 + 0.12 * sin(_t * 30.0)
			var gsz: = hpx * 0.85 * head_scale
			draw_set_transform(p, 0.0, Vector2(wob, 1.0 / wob))
			draw_texture_rect_region(GLOB_TEX, Rect2(Vector2( - gsz, - gsz) * 0.5, Vector2(gsz, gsz)), Rect2(Vector2((int(_t * 10.0) % 8) * 32, 0), Vector2(32, 32)), Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mud_shot":
			_mud_ball(p, hpx * 0.9, 0.0)
		"mud_slap":
			_mud_ball(p, hpx * (0.55 + 0.05 * sin(_t * 50.0)), _t * 12.0)
		"electro_ball":
			_electro_orb(p, hpx, 1.0)
		"tri_attack":
			_tri_head(p, hpx * 0.65, a)
		"air_slash":
			var asg: = 1.0 if leaf_i == 0 else -1.0
			var ap: = _p_at(_world)
			_crescent(p + _lane(asg, hpx, ap), hpx * 0.5, _travel_angle() + asg * (0.5 - 0.5 * ap) * 0.6, a)
		"sonic_boom":
			_chevron(p, hpx * 0.9, _travel_angle(), a)
		"tri_attack_lift":
			var tg: = clampf(_t / maxf(shot_range, 0.001), 0.0, 1.0)
			var tm: = _lift_mouth()
			for i in 3:
				var an: = i * 2.094 + _t * 8.0 * (1.0 + tg * 2.0)
				var rr: = hpx * (0.25 + 0.2 * tg)
				draw_circle(tm + Vector2(cos(an) * rr, sin(an) * rr * 0.8), maxf(1.5, hpx * (0.04 + 0.06 * tg)), Color(TRI_COLS[i], 0.95))
		"air_slash_lift":
			var sg: = clampf(_t / maxf(shot_range, 0.001), 0.0, 1.0)
			var sm: = _lift_mouth()
			var sa: = _lift_angle()
			for i in 6:
				var sq: = fposmod(_t * 4.0 + float(i) / 6.0, 1.0)
				draw_arc(sm, hpx * (0.1 + 0.4 * sq), sa - 1.0, sa + 1.0, 14, Color(0.91, 0.984, 1.0, 0.7 * sg * (1.0 - sq)), maxf(1.5, hpx / 30.0), true)
		"electro_lift":
			var q: = clampf(_t / maxf(shot_range, 0.001), 0.0, 1.0)
			var mouth: = get_viewport().get_camera_3d().unproject_position(_world + dir * caster_h * 0.5 + Vector3.UP * caster_h * 0.5)
			_electro_orb(mouth, hpx, 1.0 - pow(1.0 - q, 3.0), true)



func _travel_angle() -> float:
	return _angle + PI



func _lane(sign_: float, hpx: float, p: float) -> Vector2:
	var a: = _travel_angle()
	return Vector2( - sin(a), cos(a)) * sign_ * hpx * 0.45 * (1.0 - p)



func _lift_mouth() -> Vector2:
	var cam: = get_viewport().get_camera_3d()
	return cam.unproject_position(_world + dir * caster_h * 0.5 + Vector3.UP * caster_h * 0.5)


func _lift_angle() -> float:
	var cam: = get_viewport().get_camera_3d()
	return (cam.unproject_position(_world + dir) - cam.unproject_position(_world)).angle()



func _tri_head(p: Vector2, sz: float, a: float) -> void :
	draw_set_transform(p, _t * 10.0, Vector2.ONE)
	draw_texture_rect_region(TRI_TEX, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), Rect2(Vector2((int(_t * 12.0) % 4) * 24, 0), Vector2(24, 24)), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _chevron(p: Vector2, sz: float, ang: float, a: float) -> void :
	draw_set_transform(p, ang, Vector2.ONE)
	draw_texture_rect_region(CHEVRON_TEX, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), Rect2(Vector2(0, 6 * 24), Vector2(24, 24)), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ring_tube(c: Vector2, rx: float, ry: float, ang: float, col: Color, w: float) -> void :
	var pts: = PackedVector2Array()
	for k in 25:
		var an: = TAU * k / 24.0
		pts.append(c + Vector2(cos(an) * rx, sin(an) * ry).rotated(ang))
	draw_polyline(pts, col, w, true)



func _crescent(c: Vector2, r: float, ang: float, a: float) -> void :
	if a <= 0.01 or r < 1.0:
		return
	var th: = 0.45
	draw_set_transform(c, ang, Vector2.ONE)
	for layer in 2:
		var rr: = r * (1.06 if layer == 0 else 1.0)
		var a1: = 1.15 if layer == 0 else 1.05
		var cx: = r * th * (0.9 if layer == 0 else 1.0)
		var r2: = r * (1.0 - th * (0.28 if layer == 0 else 0.3))
		var a2: = 1.1 if layer == 0 else 1.0
		var pts: = PackedVector2Array()
		for k in 13:
			var an: = - a1 + 2.0 * a1 * k / 12.0
			pts.append(Vector2(cos(an), sin(an)) * rr)
		for k in 13:
			var an2: = a2 - 2.0 * a2 * k / 12.0
			pts.append(Vector2(cx, 0) + Vector2(cos(an2), sin(an2)) * r2)
		draw_colored_polygon(pts, Color(Color("5ac8ff") if layer == 0 else Color("e8fbff"), a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)





func _electro_orb(p: Vector2, hpx: float, g: float, tell: = false) -> void :
	var rb: = hpx * 0.3 * (0.75 + 0.4 * k) * g
	if rb < 1.0:
		return
	var t: = _t
	if tell:
		draw_circle(p, rb * 0.9, Color(1.0, 0.9, 0.35, 0.45))
		draw_circle(p, rb * 0.55, Color("fff6a0"))
		draw_circle(p, rb * 0.25, Color.WHITE)
	else:
		draw_circle(p, rb * 1.4, Color(1.0, 0.78, 0.16, 0.28))
		draw_circle(p, rb, Color(1.0, 0.94, 0.43, 0.8))
		draw_circle(p, rb * 0.6, Color("fff6a0"))
		draw_circle(p, rb * 0.3, Color.WHITE)
	var spin: = t * (12.0 if tell else 15.0)
	var ph: = floorf(t / (0.05 if tell else 0.045))
	for i in 3:
		var pts: = PackedVector2Array()
		for a2 in 15:
			var an: = float(a2) / 14.0 * TAU
			var j: = 1.0 + (_rnd(a2 + int(ph) + i * 17) - 0.5) * 0.35
			pts.append(p + Vector2(cos(an + spin * (i + 1) * 0.08) * rb * 1.15 * j, 
				sin(an + spin * (i + 1) * 0.08) * rb * (0.7 + 0.1 * i + 0.05) * j))
		draw_polyline(pts, Color("ffe94a"), maxf(1.5, hpx * 0.04), true)
	if tell:
		return
	var ph2: = int(t / 0.06)
	for i in 5:
		var an: = _rnd(ph2 + i) * TAU
		var a0: = p
		var a1: = p + Vector2(cos(an), sin(an)) * rb * 2.0
		var mid: = (a0 + a1) * 0.5 + Vector2(_rnd(ph2 * 9 + i) - 0.5, _rnd(ph2 * 5 + i + 3) - 0.5) * hpx * 0.12
		draw_polyline(PackedVector2Array([a0, mid, a1]), Color("fff6a0", 0.9), maxf(1.5, hpx * 0.045), true)




func _seed_bomb(p: Vector2, sz: float, rot: float, a: float) -> void :
	draw_set_transform(p, rot, Vector2.ONE)
	draw_texture_rect(SEED_TEX, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)




func _mud_ball(p: Vector2, sz: float, rot: float) -> void :
	var f: = int(_t * 12.0) % 5
	draw_set_transform(p, rot, Vector2.ONE)
	draw_texture_rect_region(MUD_TEX, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), Rect2(Vector2(f * 32, 0), Vector2(32, 32)), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _glow(p: Vector2, r: float, col: Color, a: float) -> void :
	for i in 3:
		draw_circle(p, r * (1.9 + 0.4 * i), Color(col.r, col.g, col.b, 0.07 * a))




func _draw_trail(p: Vector2, hpx: float, a: float, pf: float, af: = 0.0) -> void :
	match art:
		"bubble":
			_bubble(p, 0.042 * BUBBLE_K * hpx, a * 0.5, 0.0)
			_bubble(p + Vector2(5, 4) * (BUBBLE_K * hpx / 96.0), 0.028 * BUBBLE_K * hpx, a * 0.45, 0.0)
		"razor_leaf":
			_leaf(p, 0.065 * hpx, pf * 22.0 + leaf_i * 2.1, a * 0.85)
		"swift":
			_swift_star(p, hpx, 0.34, a * 0.65, pf * 18.0)
		"magical_leaf":
			_magic_leaf(p, 0.06 * hpx, pf * 18.0 + leaf_i * 1.7, a * 0.6, leaf_i)
		"seed_bomb":
			_seed_bomb(p, hpx * 0.45 * (1.0 - af * 0.7), pf * 6.0, a * 0.5)
		"acid":
			draw_circle(p + Vector2(0, af * hpx * 0.08), maxf(1.5, hpx * 0.06 * (1.0 - af * 0.5)), 
				Color("b060e0") if int(pf * 20.0) % 2 == 1 else Color("7a2ab8"))
		"sludge":
			draw_circle(p, maxf(1.5, hpx * 0.12 * head_scale * (1.0 - af * 0.7)), Color(Color("7a2ab8"), a * 0.45))
		"silver_wind":
			_scale_px(p + Vector2(sin(pf * 37.0), cos(pf * 23.0)) * hpx * 0.18, hpx, int(pf * 40.0), a)
		"pay_day":
			_coin_px(p, hpx * 0.7, pf * 40.0, a * 0.35)
		"egg_bomb":
			preload("res://scripts/vfx_egg_shot.gd").draw_egg(self, p, maxf(2.0, roundf(hpx * 0.4 / 32.0)), pf * 40.0, a * 0.3)
		"mud_shot", "mud_slap":
			draw_circle(p + Vector2(0, af * hpx * 0.08), maxf(1.5, hpx * (0.11 if art == "mud_shot" else 0.1) * (1.0 - af * 0.6)), 
				Color("7a5a36", a * 0.6))
		"tri_attack":
			draw_circle(p + Vector2(sin(pf * 40.0), cos(pf * 80.0)) * hpx * 0.04, maxf(1.5, hpx * 0.05 * (1.0 - af * 0.6)), Color(TRI_COLS[int(pf * 30.0) % 3], 0.7 * (1.0 - af)))
		"air_slash":
			var asg2: = 1.0 if leaf_i == 0 else -1.0
			_crescent(p + _lane(asg2, hpx, pf), hpx * 0.5 * (1.0 - af * 0.5), _travel_angle() + asg2 * (0.5 - 0.5 * pf) * 0.6, a * 0.3)
		"sonic_boom":
			_ring_tube(p, hpx * (0.04 + 0.2 * af), hpx * (0.1 + 0.25 * af), _travel_angle(), Color(0.784, 0.878, 1.0, 0.45 * (1.0 - af)), maxf(1.5, hpx * 0.03))
		"poison_sting":
			var s2: = hpx / 96.0
			var back: = Vector2(cos(_angle), sin(_angle)) * 7.0 * s2
			draw_line(p - back, p + back * 1.3, Color(POISON, a), maxf(2.0 * s2, 1.0), true)
			draw_rect(Rect2(p - Vector2(1, 1) * s2, Vector2(2, 2) * s2), Color(POISON_LIGHT, a * 0.7))





const THREAD_LIFE: = 0.09
const THREAD_COL: = Color("fff4d8")
func _silk_thread(head: Vector2, hpx: float) -> void :
	var cam: = get_viewport().get_camera_3d()
	var tail: = head
	for s in _samples:
		if _t - float(s.t) <= THREAD_LIFE:
			tail = cam.unproject_position(s.pos)
			break
	var d: = head - tail
	var len: = d.length()
	if len < 1.0:
		return
	var n: = d / len
	var nrm: = Vector2( - n.y, n.x)
	var pts: = PackedVector2Array()
	for i in 25:
		var q: = float(i) / 24.0
		var wave: = sin(q * 18.0 - _t * 1000.0 * 0.025) * hpx * 0.04 * sin(PI * q)
		pts.append(tail + d * q + nrm * wave)
	draw_polyline(pts, THREAD_COL, maxf(hpx * 0.025, 1.5), true)



func _draw_pop(p: Vector2, hpx: float, t: float) -> void :
	if t < 0.0 or t > 0.26:
		return
	var q: = t / 0.26
	var e: = 1.0 - pow(1.0 - q, 3.0)
	for i in 3:
		var rr: = (6.0 + 18.0 * e) * (0.7 + i * 0.25) * (BUBBLE_K * hpx / 96.0)
		draw_arc(p + Vector2(i - 1, i - 1) * Vector2(8, 5) * (BUBBLE_K * hpx / 96.0), rr, 0.0, TAU, 24, 
			Color(0.59, 0.84, 1.0, 0.9 * (1.0 - q)), maxf(2.0 * hpx / 96.0, 1.0), true)



func _place(pts: PackedVector2Array, ang: float, off: Vector2) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for q in pts:
		out.append(off + q.rotated(ang))
	return out


func _quad(a: Vector2, c: Vector2, b: Vector2, n: = 6) -> Array:
	var out: = []
	for i in range(1, n + 1):
		var t: = float(i) / float(n)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out




func _rnd(n: int) -> float:
	var x: = sin(float(n) * 12.9898) * 43758.5453
	return x - floor(x)






const MOCK_H: = 96.0
const EMBER_R: = 0.075



func _band_pts() -> PackedVector2Array:
	var cam: = get_viewport().get_camera_3d()
	var pts: = PackedVector2Array()
	if cam == null:
		return pts
	for s in _samples:
		pts.append(cam.unproject_position(s.pos))
	if _have_world:
		pts.append(_screen)
	return _resample(pts, 24)




func _resample(pts: PackedVector2Array, n: int) -> PackedVector2Array:
	if pts.size() < 2:
		return pts
	var out: = PackedVector2Array()
	var total: = 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	if total < 0.5:
		return pts
	out.append(pts[0])
	var want: = total / float(n - 1)
	var acc: = 0.0
	var cur: = 1
	var prev: = pts[0]
	while cur < pts.size() and out.size() < n - 1:
		var seg: = prev.distance_to(pts[cur])
		if acc + seg >= want * out.size():
			var f: = (want * out.size() - acc) / maxf(seg, 0.001)
			out.append(prev.lerp(pts[cur], f))
		else:
			acc += seg
			prev = pts[cur]
			cur += 1
	out.append(pts[pts.size() - 1])
	return out




func _band(pts: PackedVector2Array, w0: float, w1: float, hpx: float, col: Color, flick: = 0.0, pw: = 0.75) -> void :
	var n: = pts.size()
	for i in n - 1:
		var f: = float(i) / float(maxi(n - 1, 1))
		var w: = lerpf(w0, w1, pow(f, pw)) / MOCK_H * hpx
		if flick > 0.0:
			w *= 1.0 + flick * sin(f * 13.0 + _t * 20.0)
		draw_line(pts[i], pts[i + 1], col, maxf(w, 1.0), true)
		draw_circle(pts[i + 1], maxf(w, 1.0) * 0.5, col)


static var _soft_tex: GradientTexture2D


func _soft(p: Vector2, r: float, col: Color, a: float) -> void :
	if _soft_tex == null:
		var g: = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 128
		_soft_tex.height = 128
	draw_texture_rect(_soft_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r, col.g, col.b, a))



func _hose_art(hpx: float) -> void :
	var u: = hpx / MOCK_H
	var pts: = _band_pts()
	if pts.size() >= 2:
		_band(pts, 4.5, 26.0, hpx, Color(28 / 255.0, 110 / 255.0, 200 / 255.0, 0.42))
		_band(pts, 3.0, 15.0, hpx, Color(70 / 255.0, 160 / 255.0, 235 / 255.0, 0.72))
		_band(pts, 1.5, 5.5, hpx, Color(1, 1, 1, 0.9))

		for k in 9:
			var phase: = fmod(float(k) * 0.13 + _t * 2.2, 1.0)
			var idx: = clampi(int(phase * float(pts.size() - 1)), 0, pts.size() - 1)
			var rr: = lerpf(4.0, 23.0, phase) * (1.0 - 0.35 * phase) * u
			draw_set_transform(pts[idx], 0.3, Vector2(1.0, 0.5))
			draw_arc(Vector2.ZERO, rr, 0.0, TAU, 18, Color(1, 1, 1, 0.55 * (1.0 - phase) + 0.1), maxf(3.0 * u, 1.0), true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		for k in 10:
			var f: = 1.0 - _rnd(k * 7 + 1) * 0.55
			var q: = pts[clampi(int(f * float(pts.size() - 1)), 0, pts.size() - 1)]
			var side: = 1.0 if _rnd(k * 3 + 1) > 0.5 else -1.0
			var d: = (12.0 + _rnd(k * 5 + 2) * 22.0) * f * u
			var dr: = (1.6 + _rnd(k * 2 + 4) * 3.2) * u
			draw_circle(q + Vector2((_rnd(k) * 8.0 - 4.0) * u, side * d), dr, Color(170 / 255.0, 225 / 255.0, 1.0, 0.8 * f))

	_soft(_screen, 36.0 * u, Color(150 / 255.0, 215 / 255.0, 1.0), 0.5)
	draw_circle(_screen, 13.0 * u, Color(170 / 255.0, 225 / 255.0, 1.0, 0.92))
	draw_circle(_screen, 7.5 * u, Color(1, 1, 1, 0.96))
	draw_circle(_screen + Vector2(8.0, -7.0) * u, 3.4 * u, Color(1, 1, 1, 0.85))



func _scatter_art(hpx: float) -> void :
	var u: = hpx / MOCK_H
	var pts: = _band_pts()
	if pts.size() >= 2:
		_band(pts, 3.0, 13.0, hpx, Color(226 / 255.0, 74 / 255.0, 10 / 255.0, 0.38), 0.22, 0.7)
		_band(pts, 2.0, 8.0, hpx, Color(1, 140 / 255.0, 30 / 255.0, 0.68), 0.22, 0.7)
		_band(pts, 1.0, 3.4, hpx, Color(1, 238 / 255.0, 196 / 255.0, 0.85), 0.22, 0.7)

		for k in 9:
			var f: = 1.0 - _rnd(k * 7 + 1) * 0.6
			var q: = pts[clampi(int(f * float(pts.size() - 1)), 0, pts.size() - 1)]
			var sz: = 3.0 * u
			draw_rect(Rect2(q + Vector2((_rnd(k * 3 + 1) - 0.5) * 16.0 * u, - (8.0 + _rnd(k * 5 + 2) * 18.0) * f * u), 
				Vector2(sz, sz)), Color(1, 190 / 255.0, 90 / 255.0, 0.85 * (1.0 - f)))

	var r: = EMBER_R * hpx
	for i in 4:
		var ph: = _t * 6.0 + float(i) * 2.4
		var orb: = r * (1.45 + 0.75 * _rnd(i * 6 + 1))
		var c: = _screen + Vector2(cos(ph) * orb, sin(ph * 1.3 + float(i)) * orb * 0.8)
		var sc: = 1.5 if i == 0 else 0.95 + _rnd(i * 3 + 2) * 0.4
		_ember(c, r * 1.45 * sc, 1.0 + 0.12 * sin(_t * 30.0 + float(i)), i)



func _ember(c: Vector2, r: float, wob: float, seed_i: int) -> void :
	_soft(c, r * 2.4, Color(1.0, 0.59, 0.18), 0.3)
	var st: = 0.0
	var pts: = PackedVector2Array()
	for i in 22:
		var a: = TAU * float(i) / 22.0
		var rr: = r * (1.0 + 0.22 * sin(a * 3.0 + _t * 20.0)
			+ 0.12 * sin(a * 7.0 - _t * 14.0 + float(seed_i))) * wob
		pts.append(c + Vector2(cos(a) * rr * (1.0 + st), sin(a) * rr * 0.92 * (1.0 - st * 0.7)).rotated(_angle))
	pts = _closed(pts)
	draw_colored_polygon(pts, Color(1.0, 0.6, 0.17, 0.9))
	var rim: = pts.duplicate()
	rim.append(pts[0])
	draw_polyline(rim, Color(0.84, 0.33, 0.07, 0.85), maxf(r * 0.14, 1.0), true)
	var inner: = _shrink(pts, c, 0.62)
	draw_colored_polygon(inner, Color(1.0, 0.78, 0.42, 0.95))
	draw_colored_polygon(_shrink(inner, c, 0.55), Color(1.0, 0.97, 0.88, 0.98))


func _bubble(p: Vector2, r: float, a: float, wob: float) -> void :
	draw_circle(p + Vector2(0, wob * r * 0.08), r, Color(0.16, 0.5, 0.95, 0.7 * a))
	draw_circle(p + Vector2(-0.22, -0.24) * r, r * 0.62, Color(0.55, 0.83, 1.0, 0.4 * a))
	draw_arc(p, r * 0.93, 0.0, TAU, 20, Color(0.85, 0.96, 1, 0.9 * a), maxf(r * 0.11, 1.0), true)
	draw_circle(p + Vector2(-0.38, -0.4) * r, maxf(r * 0.15, 1.0), Color(1, 1, 1, 0.9 * a))


func _needle(p: Vector2, r: float, ang: float, a: float) -> void :
	var local: = [Vector2(-1.35 * r, 0.0), Vector2(0.55 * r, -0.34 * r), Vector2(0.55 * r, 0.34 * r)]
	var pts: = _place(PackedVector2Array(local), ang, p)
	draw_polygon(pts, PackedColorArray([
		Color(0.94, 0.85, 1.0, a), Color(POISON.r * 0.6, POISON.g * 0.6, POISON.b * 0.6, a), 
		Color(POISON.r * 0.6, POISON.g * 0.6, POISON.b * 0.6, a)]))
	draw_circle(p - Vector2(cos(ang), sin(ang)) * 1.15 * r, maxf(r * 0.16, 1.0), Color(1, 1, 1, 0.95 * a))



func _magic_leaf(p: Vector2, r: float, ang: float, a: float, i: int) -> void :
	var hue: = fposmod(float(i) * 0.19 + _t * 0.6, 1.0)
	var edge: = Color.from_hsv(hue, 0.75, 0.75, a)
	var mid: = Color.from_hsv(hue, 0.35, 1.0, a)
	var local: = [Vector2( - r, 0.0)]
	local += _quad(Vector2( - r, 0.0), Vector2(0.0, -0.85 * r), Vector2(r, 0.0))
	local += _quad(Vector2(r, 0.0), Vector2(0.0, 0.85 * r), Vector2( - r, 0.0))
	var outline: = _closed(_place(PackedVector2Array(local), ang, p))
	draw_colored_polygon(outline, edge)
	_fan(_shrink(outline, p, 0.86), p, Color(1, 1, 1, a), mid)
	draw_line(p + Vector2(-0.75 * r, 0.0).rotated(ang), p + Vector2(0.75 * r, 0.0).rotated(ang), Color(1, 1, 1, a * 0.8), maxf(r * 0.1, 1.0), true)
	draw_rect(Rect2(p + Vector2(r * 0.9, - r * 0.9).rotated(ang) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 1, 1, a))


func _leaf(p: Vector2, r: float, ang: float, a: float) -> void :
	var local: = [Vector2( - r, 0.0)]
	local += _quad(Vector2( - r, 0.0), Vector2(0.0, -0.85 * r), Vector2(r, 0.0))
	local += _quad(Vector2(r, 0.0), Vector2(0.0, 0.85 * r), Vector2( - r, 0.0))
	var outline: = _closed(_place(PackedVector2Array(local), ang, p))
	draw_colored_polygon(outline, Color(0.16, 0.53, 0.22, a))
	_fan(_shrink(outline, p, 0.88), p, Color(0.73, 0.97, 0.69, a), Color(0.34, 0.8, 0.4, a))
	draw_line(p + Vector2(-0.75 * r, 0.0).rotated(ang), p + Vector2(0.75 * r, 0.0).rotated(ang), 
		Color(0.11, 0.35, 0.13, a * 0.85), maxf(r * 0.1, 1.0), true)




func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for q in pts:
		if out.is_empty() or out[out.size() - 1].distance_to(q) > 0.01:
			out.append(q)
	if out.size() > 1 and out[out.size() - 1].distance_to(out[0]) < 0.01:
		out.remove_at(out.size() - 1)
	return out




func _fan(outline: PackedVector2Array, c: Vector2, c_center: Color, c_edge: Color) -> void :
	var n: = outline.size()
	for i in n:
		var p0: = outline[i]
		var p1: = outline[(i + 1) % n]
		if absf((p0 - c).cross(p1 - c)) < 2.0:
			continue
		draw_polygon(PackedVector2Array([c, p0, p1]), PackedColorArray([c_center, c_edge, c_edge]))



func _shrink(pts: PackedVector2Array, c: Vector2, s: float) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for q in pts:
		out.append(c + (q - c) * s)
	return out



func _draw_cue(hpx: float) -> void :
	var q: = clampf(_t / CUE_LIFE, 0.0, 1.0)
	var a: = sin(PI * q)
	var s: = hpx / 96.0
	match cue:
		"fire", "water":


			var fwd: = - Vector2.from_angle(_angle)
			var col: = Color(1.0, 0.7, 0.24) if cue == "fire" else Color(0.67, 0.88, 1.0)
			_soft(_screen, (14.0 + 22.0 * q) * s, col, 0.85 * (1.0 - q))
			for i in 7:
				var ang: = (-0.5 + _rnd(i * 3 + 1)) * 0.9
				var sp: = (14.0 + _rnd(i * 5 + 2) * 22.0) * (0.4 + q) * 3.0 * q * 2.4 * s * 0.4
				var at: = _screen + fwd.rotated(ang) * sp
				if cue == "water":
					draw_circle(at, (1.4 + _rnd(i * 7 + 3) * 2.2) * s, Color(0.78, 0.93, 1.0, 0.9 * (1.0 - q)))
				else:
					draw_rect(Rect2(at - Vector2(1.5, 1.5) * s, Vector2(3, 3) * s), Color(1.0, 0.77, 0.35, 0.9 * (1.0 - q)))
		"grass":
			_leaf(_screen, (11.0 + 3.0 * sin(_t * 20.0)) * s, -0.9 + 0.5 * sin(_t * 15.0), a)
			draw_arc(_screen, 12.0 * s, 0.0, TAU, 20, Color(0.92, 1.0, 0.86, a * 0.9), 
				maxf(1.5 * s, 1.0), true)
		"poison":
			var ss: = (9.0 + 5.0 * absf(sin(_t * 40.0))) * s
			draw_line(_screen - Vector2(ss, 0), _screen + Vector2(ss, 0), Color(1, 1, 1, a), 
				maxf(2.0 * s, 1.0), true)
			draw_line(_screen - Vector2(0, ss), _screen + Vector2(0, ss), Color(1, 1, 1, a), 
				maxf(2.0 * s, 1.0), true)
			draw_circle(_screen, 2.4 * s, Color(POISON_LIGHT, a * 0.9))





const ROCK_TEX: = "res://assets/vfx/pmd/brown_boulder.png"
const ROCK_HOLD: = 0.11
const ROCK_FALL: = 0.6
const ROCK_SHADE: = Color("10231c")
var _rock_tex: Texture2D


func _rock(c: Vector2, size: float, frame: int, rot: float, a: = 1.0, tint: = Color.WHITE) -> void :
	if _rock_tex == null:
		_rock_tex = load(ROCK_TEX)
	draw_set_transform(c, rot, Vector2.ONE)
	draw_texture_rect_region(_rock_tex, Rect2(Vector2( - size, - size) * 0.5, Vector2(size, size)), 
		Rect2(Vector2(frame * 32.0, 0.0), Vector2(32, 32)), Color(tint, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _cluster(at: Vector2, h: float, ang: float, facing: = 1.0) -> void :
	var parts: = [[Vector2(-0.2, 0.08), 0.94, 1, 0.2], [Vector2(0.22, 0.05), 0.86, 0, -0.4], 
		[Vector2(0.0, -0.04), 1.35, 0, 0.0]]
	for p in parts:
		var off: Vector2 = (p[0] as Vector2) * h
		off.x *= facing
		_rock(at + off.rotated(ang * facing), h * float(p[1]), int(p[2]), (ang + float(p[3])) * facing)


func _rock_flight(p: Vector2, h: float) -> void :
	var q: float = anchor.art_progress() if is_instance_valid(anchor) and anchor.has_method("art_progress") else 0.0
	_rock_shadow(_world)
	_cluster(p, h, -0.28 + q * 0.85, _facing())



func _rock_shadow(world: Vector3) -> void :
	var cam: = get_viewport().get_camera_3d()
	var ground: = Vector3(world.x, ground_y + 0.02, world.z)
	var pts: = PackedVector2Array()
	for i in 24:
		var an: = TAU * i / 24.0
		var offset: = Vector3(cos(an), 0, sin(an)) * StyleA.ROCK_THROW_H * 0.65
		pts.append(cam.unproject_position(ground + offset))
	draw_colored_polygon(pts, Color(ROCK_SHADE, 0.55))


func _facing() -> float:
	var cam: = get_viewport().get_camera_3d()
	var ahead: = cam.unproject_position(_world + dir) - cam.unproject_position(_world)
	return 1.0 if ahead.x >= 0.0 else -1.0



func _rock_lift(_p: Vector2, h: float) -> void :
	var q: = clampf(_t / maxf(shot_range, 0.001), 0.0, 1.0)
	var e: = 1.0 - pow(1.0 - q, 3.0)
	var f: = _facing()

	var lifted: = _world + dir * caster_h * (0.65 - 0.08 * e)
	_rock_shadow(lifted)
	lifted.y += caster_h * (0.12 + 0.55 * e)
	_cluster(get_viewport().get_camera_3d().unproject_position(lifted), h, -0.28 * e, f)




func _rock_contact(h: float, age: float) -> void :
	var cam: = get_viewport().get_camera_3d()
	var f: = _facing()
	var contact: Vector2
	var feet: Vector2
	if is_instance_valid(target):

		var foe_pt: = cam.unproject_position(target.global_position + Vector3(0, target.look_height() * 0.4, 0))
		contact = cam.unproject_position(_world).lerp(foe_pt, clampf(age / 0.04, 0.0, 1.0))
		feet = cam.unproject_position(target.global_position)
	elif ground_hit:
		contact = cam.unproject_position(_world)
		feet = cam.unproject_position(Vector3(_world.x, ground_y, _world.z))
	else:
		return
	if age < ROCK_HOLD:
		_cluster(contact + Vector2( - f * h * 0.1, 0), h, 0.57, f)
		return
	var q: = age - ROCK_HOLD
	for j in 6:
		var vx: = (_mrnd(j + 30) - 0.25) * h * 2.2 * f
		var vy: = - (0.5 + _mrnd(j + 43)) * h
		var pos: = contact + Vector2(vx * q, vy * q + h * 5.0 * q * q)
		if pos.y <= feet.y + h * 0.05:
			_rock(pos, h * (0.3 + _mrnd(j + 55) * 0.35), j % 2, j * 0.8 + q * 2.0, 
				1.0 - clampf((q - 0.4) / 0.2, 0.0, 1.0), Color(0.88 + (j % 4) * 0.04, 0.86 + (j % 3) * 0.045, 0.82 + (j % 3) * 0.06))
	for i in 9:
		var a: = q + ROCK_HOLD - i * 0.026
		if a < 0.0:
			continue
		var pq: = clampf(a / 0.65, 0.0, 1.0)
		var col: = Color("b9ac8e") if i % 2 == 1 else Color("d8c9a4")
		draw_circle(feet + Vector2((_mrnd(i + 7) - 0.5) * h * (0.45 + pq), - h * (pq * 0.9 + 0.05)), 
			h * (0.08 + 0.22 * pq), Color(col, (1.0 - pq) * 0.48))




static func _mrnd(n: int) -> float:
	var v: = sin(float(n) * 127.1 + 311.7) * 43758.5453
	return v - floor(v)



const SWIFT_TEX: = "res://assets/vfx/pmd/swift_star.png"
var _swift_tex: Texture2D


func _swift_star(at: Vector2, h: float, size: float, a: float, ang: float) -> void :
	if _swift_tex == null:
		_swift_tex = load(SWIFT_TEX)
	var s: = h * size
	draw_set_transform(at, ang, Vector2.ONE)
	draw_texture_rect_region(_swift_tex, Rect2(Vector2( - s, - s) * 0.5, Vector2(s, s)), 
		Rect2(Vector2(float(int(_t * 12.0) % 2) * 16.0, 0.0), Vector2(16, 16)), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)





const PULSE_TEX: = "res://assets/vfx/pmd/weather_ball_water.png"
var _pulse_tex: Texture2D


func _water_pulse(at: Vector2, h: float) -> void :
	if _pulse_tex == null:
		_pulse_tex = load(PULSE_TEX)
	var pulse: = 1.0 + 0.14 * sin(_t * 35.0)
	var s: = h * 1.25 * pulse
	draw_texture_rect_region(_pulse_tex, Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), 
		Rect2(Vector2.ZERO, Vector2(48, 48)))
	for i in 3:
		var dx: = (i - 1) * h * 0.15
		var ry: = h * (0.47 if i == 1 else 0.4) * pulse
		var rx: = h * 0.115 * pulse
		var pts: = PackedVector2Array()
		for k in 33:
			var an: = TAU * k / 32.0
			pts.append(at + Vector2(dx + cos(an) * rx, sin(an) * ry))
		draw_polyline(pts, Color("e4fbff") if i == 1 else Color("73d0ed"), maxf(1.0, h * 0.025), true)




func _silver_wind(p: Vector2, hpx: float) -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var f: = int(_t * 24.0) % 12
	var sz: = hpx * 1.15
	draw_texture_rect_region(GUST_TEX, Rect2((p - Vector2(sz, sz) * 0.5).round(), Vector2(sz, sz)), 
		Rect2(f * 48, 0, 48, 48), Color(0.88, 0.91, 1.0, 0.95))
	for i in 14:
		var ang: = float(i) * 2.399 + _t * (3.0 + float(i % 3))
		var r: = hpx * (0.18 + 0.32 * fposmod(float(i) * 0.37, 1.0))
		var tw: = 0.6 + 0.4 * sin(_t * 30.0 + float(i))
		_scale_px(p + Vector2(cos(ang) * r, sin(ang) * r * 0.7), hpx, i, tw)




func _sand_cloud(p: Vector2, hpx: float) -> void :
	var cols: = [Color("e8d49a"), Color("d2b878"), Color("f4e7be"), Color("b89a5c")]
	var u: = maxf(2.0, roundf(hpx / 28.0))
	for i in 16:
		var an: = float(i) * 2.399 + _t * (5.0 + float(i % 3))
		var r: = hpx * (0.1 + 0.34 * fposmod(float(i) * 0.37 + _t * 0.8, 1.0))
		var q: = p + Vector2(cos(an), sin(an) * 0.8) * r
		draw_rect(Rect2(q.round(), Vector2(u, u) * (1.0 + float(i % 2))), cols[i % 4])


func _gust_swirl(p: Vector2, hpx: float) -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var f: = int(_t * 24.0) % 12
	var sz: = hpx * 1.25 * head_scale
	draw_texture_rect_region(GUST_TEX, Rect2((p - Vector2(sz, sz) * 0.5).round(), Vector2(sz, sz)), 
		Rect2(f * 48, 0, 48, 48), Color(0.8, 0.97, 0.88, 0.95))



func _scale_px(p: Vector2, hpx: float, i: int, a: float) -> void :
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var w: = u * (2.0 if i % 3 == 0 else 1.0)
	var col: Color = SILVER[i % 4]
	col.a = clampf(a, 0.0, 1.0)
	var q: = p.round()
	draw_rect(Rect2(q, Vector2(w, u)), col)
	if i % 5 == 0:
		draw_rect(Rect2(q + Vector2(w * 0.5 - u * 0.5, - u), Vector2(u, u * 3.0)), col)





func _egg_bomb_px(p: Vector2, hpx: float, t: float, a: float) -> void :
	var u: = maxf(2.0, roundf(hpx * 0.5 / 32.0))
	var rot: = t * 9.0
	preload("res://scripts/vfx_egg_shot.gd").draw_egg(self, p, u, rot, a)
	var top: = p + Vector2(0, - u * 5.0).rotated(rot)
	var hot: = int(t * 20.0) % 2 == 0
	draw_rect(Rect2((top - Vector2(u, u)).round(), Vector2(u * 2.0, u * 2.0)), Color("ffd84a" if hot else "ff7a3a", a))
	draw_rect(Rect2((top - Vector2(u * 0.5, u * 0.5)).round(), Vector2(u, u)), Color(1, 1, 1, a))


func _coin_px(p: Vector2, hpx: float, phase: float, a: float) -> void :
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var hh: = roundf(0.28 * hpx / u) * u
	var w: = maxf(u * 2.0, roundf(absf(cos(phase)) * hh / u) * u)
	var q: = (p - Vector2(w, hh) * 0.5).round()
	draw_rect(Rect2(q - Vector2(u, u), Vector2(w + u * 2.0, hh + u * 2.0)), Color(Color("8a5a10"), a))
	draw_rect(Rect2(q, Vector2(w, hh)), Color(Color("ffd23a"), a))
	draw_rect(Rect2(q, Vector2(maxf(u, w * 0.4), hh)), Color(Color("fff3a0"), a))
