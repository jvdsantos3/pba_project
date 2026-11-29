extends Control














const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const RETRACT: = 0.28

var user: Node3D
var cfg: = {}
var windup: = 0.3
var target: Node3D = null
var aim: = Vector3.RIGHT
var reach: = 8.0
var travel: = 0.2


var through: = false
var dur: = 1.0
var tick: = 0.25
var _t: = 0.0
var _fl: = -1.0
var _gf_feet: = Vector3.ZERO
var _gf_set: = false
var _sheets: = {}


var clash_point: = Vector3.INF
var clash_hide: = false
var _last_end: = Vector3.ZERO
var _finished: = false
var _had_target: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_stream_art")
	if String(cfg.get("kind", "jet")) == "mega":

		var h3: = preload("res://scripts/vfx_hyper_beam.gd").new()
		h3.art = self
		get_node("/root/Vfx").root().add_child(h3)
	if String(cfg.get("kind", "jet")) == "puffs":

		var fp: = preload("res://scripts/vfx_flame_puffs.gd").new()
		fp.art = self
		get_node("/root/Vfx").root().add_child(fp)
	for id in ["water_spout_drop", "aqua_tail_splash", "bubble_pop_blue", "ice_shard_hit", "ice_shard_pieces", "bug_buzz", "music_notes", "charge_beam_hit", "gust_purple"]:
		_sheets[id] = load("res://assets/vfx/pmd/%s.png" % id)


func launch(foe: Node3D, aim_dir: Vector3, reach_m: float, travel_s: float, dur_s: float, tick_s: float) -> void :
	target = foe
	_had_target = is_instance_valid(foe)
	aim = aim_dir
	reach = reach_m
	travel = maxf(travel_s, 0.05)
	dur = dur_s
	tick = tick_s
	_fl = 0.0
	_last_end = _foe_centre()
	if String(cfg.get("kind", "jet")) == "mega" and is_instance_valid(user) and not (cfg.get("groove", {}) as Dictionary).is_empty():


		var from: = Vector3(user.global_position.x, user.ground_y(), user.global_position.z)
		var to: = from + Vector3(aim.x, 0.0, aim.z).normalized() * reach
		if is_instance_valid(foe):
			to = Vector3(foe.global_position.x, from.y, foe.global_position.z)


		var g: = get_node_or_null("/root/Game")
		if g == null or (g.surface_at(from.x, from.z) == Water.Surface.GROUND and g.surface_at(to.x, to.z) == Water.Surface.GROUND):
			get_node("/root/Vfx").style_a_groove(from, to, travel, cfg.get("groove", {}))



func finish(cancelled: bool) -> void :
	_finished = true
	if _fl >= 0.0 and cancelled and _fl < dur:
		dur = _fl




func _front_t() -> float:
	return 1.0 if clash_point.is_finite() else clampf(_fl / travel, 0.0, 1.0)


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	if _fl >= 0.0 and not _finished:
		if not user.alive() or (_had_target and ( not get_node("/root/Moves")._stream_target_live(target))):
			finish(true)
		else:
			aim = get_node("/root/Moves")._stream_aim(user, aim, target)
	var c = user.combat
	var d: float = delta * c.battle_speed()
	_t += d
	if _fl >= 0.0:
		_fl += d
		if _fl > _life():
			queue_free()
			return
	elif _t > windup + 0.6:
		queue_free()
		return
	queue_redraw()


func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()


func _hpx(cam: Camera3D, body: Node3D, damp: = false) -> float:
	var feet: Vector3 = body.sprite.global_position
	var lh: float = body.look_height()
	var px: = absf(cam.unproject_position(feet + Vector3.UP * lh).y - cam.unproject_position(feet).y)
	if damp and lh > 1.0:
		px *= pow(lh, 0.4) / lh
	return maxf(px * ART_BOOST, ART_MIN_PX)



func _sources() -> Array:
	var h: float = user.look_height()
	var base: Vector3 = user.sprite.global_position
	var fwd: Vector3 = aim if _fl >= 0.0 else user.aim_dir()
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.RIGHT
	var twin: Array = cfg.get("twin", [])
	var out: = []
	if twin.is_empty():
		out.append(base + fwd * h * 0.5 + Vector3.UP * h * 0.5)
	else:
		for q in twin:
			out.append(base + fwd * h * float(q[0]) + Vector3.UP * h * float(q[1]))
	return out


func _foe_centre() -> Vector3:
	if clash_point.is_finite():
		return clash_point
	if _finished or (_had_target and ( not get_node("/root/Moves")._stream_target_live(target))):
		return _last_end
	var distance: = reach
	var height: float = user.look_height() * 0.5
	if is_instance_valid(target) and target.alive():
		if not through:
			distance = minf(reach, Vector2(target.global_position.x - user.global_position.x, target.global_position.z - user.global_position.z).length())
		height = target.global_position.y - user.global_position.y + target.look_height() * 0.5
	var fwd: = Vector3(aim.x, 0, aim.z).normalized()
	_last_end = user.global_position + fwd * distance + Vector3.UP * height
	return _last_end


func _draw() -> void :
	var cam: = _cam()
	if cam == null or user.sprite == null:
		return
	if clash_hide:
		return
	var h: = _hpx(cam, user, true)
	var srcs: = _sources()
	if _fl < 0.0:
		_draw_tell(cam, srcs, h)
		return
	var foe_c: = _foe_centre()
	var fxc: = cam.unproject_position(foe_c)
	var kind: = String(cfg.get("kind", "jet"))
	var twin: Array = cfg.get("twin", [])
	var fh: = h
	if is_instance_valid(target):
		fh = _hpx(cam, target)
	if kind == "buzz":
		_buzz(cam, cam.unproject_position(srcs[0]), fxc, h, fh)
		return
	if kind == "tube":
		_tube(cam, cam.unproject_position(srcs[0]), fxc, h, fh)
		return
	if kind == "tornado":
		_tornado(cam, fxc, h, fh)
		return
	if kind == "cyclone":
		_cyclone(cam, srcs[0], h, fh)
		return
	if kind == "flame":
		_flame(cam, srcs[0], h, fh)
		return
	if kind == "vortex":
		_vortex(cam, srcs[0], h, fh)
		return
	if kind == "puffs":
		return
	if kind == "mega":
		_mega_user(cam, h)
	for i in srcs.size():
		var from: = cam.unproject_position(srcs[i])
		var to: = fxc
		if not twin.is_empty():
			to = fxc + Vector2(0, (1.0 if i == 0 else -1.0) * fh * 0.1)
		if kind == "mega":
			pass
		elif kind == "jet":
			_jet(from, to, h, i)
		else:
			_helix(from, to, h)
	if clash_point.is_finite():
		return
	if kind == "mega":
		pass
	elif kind == "jet":
		if String(cfg.get("style", "water")) == "water":
			_water_foe(cam, h, fxc)
		elif String(cfg.get("style", "water")) == "sun":
			_sun_foe(fxc, fh)
		else:
			_aurora_foe(fxc, h)
	else:
		_bubble_foe(fxc, h, cam.unproject_position(srcs[0]))








const CYC_RINGS: = 14
const CYC_MAX_SLOPE: = 0.4245
const CYC_SAMPLES: = 26


func _cyc_point(m: Vector3, t: Vector3, s: float, p: float, hm: float) -> Vector3:
	var wave: = sin(s * 5.2 - _fl * 10.0) * 0.025 * hm * s
	return Vector3(lerpf(m.x, t.x, s), m.y + (t.y - m.y) * pow(s, p) + wave, lerpf(m.z, t.z, s))




func _cyc_r(s: float, hm: float, mpp: float) -> float:
	return maxf(hm * (0.05 + 0.62 * s), mpp * (5.0 + 26.0 * s))



func _cyc_curve_p(mouth: Vector3, to: Vector3, hm: float) -> float:
	var dh: = mouth.y - to.y
	var flat: = Vector2(to.x - mouth.x, to.z - mouth.z).length()
	var p: = 1.0 + clampf(dh / (1.6 * hm), 0.0, 0.7)
	if dh > 0.0 and flat > 0.01 and p * dh / flat > CYC_MAX_SLOPE:
		p = maxf(1.0, CYC_MAX_SLOPE * flat / dh)
	return p


func _cyclone(cam: Camera3D, mouth: Vector3, h_px: float, foe_px: float) -> void :
	var hm: float = user.look_height()
	var feet: Vector3 = user.sprite.global_position
	var raw_px: = maxf(absf(cam.unproject_position(feet + Vector3.UP * hm).y - cam.unproject_position(feet).y), 8.0)
	var mpp: = hm / raw_px
	var to: Vector3 = _foe_centre()
	var f: = 1.0 - pow(1.0 - _front_t(), 3.0)
	var tl: = pow(clampf((_fl - dur) / 0.16, 0.0, 1.0), 2.0) if _fl > dur else 0.0
	if f <= 0.0 or f <= tl:
		return
	var p: = _cyc_curve_p(mouth, to, hm)
	var k: = maxf(h_px / 109.0, 0.55) * 1.2
	var cam_pos: = cam.global_position
	var gy: float = user.ground_y()
	_cyc_shadow(cam, mouth, to, p, hm, mpp, f, tl, gy)
	var rings: = []
	for j in CYC_RINGS:
		var s0: = fposmod(float(j) / CYC_RINGS + _fl * 1.1, 1.0)
		var s: = tl + (f - tl) * s0
		var a: = _cyc_point(mouth, to, s, p, hm)
		var u: = (_cyc_point(mouth, to, minf(s + 0.01, 1.0), p, hm) - _cyc_point(mouth, to, maxf(s - 0.01, 0.0), p, hm)).normalized()
		var n1: = u.cross(Vector3.UP)
		n1 = n1.normalized() if n1.length() > 0.001 else Vector3.RIGHT
		var n2: = u.cross(n1)
		rings.append({"s0": s0, "a": a, "n1": n1, "n2": n2, "r": _cyc_r(s, hm, mpp) * 0.95, 
			"al": sin(s0 * PI), "d": cam_pos.distance_to(a), "a0": _fl * 18.0 + j * 0.9})
	rings.sort_custom( func(x, y): return x.d > y.d)
	for rg in rings:
		var pts: Array = []
		for i in CYC_SAMPLES + 1:
			var th: float = rg.a0 + float(i) / CYC_SAMPLES * PI * 1.5
			var w: Vector3 = rg.a + rg.n1 * cos(th) * rg.r + rg.n2 * sin(th) * rg.r
			if cam.is_position_behind(w):
				pts.append(null)
				continue
			var near: = clampf(0.5 + (rg.d - cam_pos.distance_to(w)) / (2.0 * rg.r), 0.0, 1.0)
			pts.append([cam.unproject_position(w), near, rg.d / maxf(cam_pos.distance_to(w), 0.01)])
		for pass_i in 2:
			for i in range(1, pts.size()):
				if pts[i] == null or pts[i - 1] == null:
					continue
				var d: float = pts[i][1]
				var ps: float = pts[i][2]
				var col: Color
				var wd: float
				if pass_i == 0:
					col = Color(0.659, 0.871, 1.0, 0.5 * rg.al * (0.3 + 0.7 * d))
					wd = 6.5 * k * ps * (0.55 + 0.7 * d)
				else:
					col = Color(1, 1, 1, 0.95 * rg.al * (0.2 + 0.8 * d))
					wd = 2.7 * k * ps * (0.55 + 0.7 * d)
				draw_line(pts[i - 1][0], pts[i][0], col, maxf(wd, 1.0), true)

	var axis: = PackedVector2Array()
	for i in 25:
		var w2: = _cyc_point(mouth, to, tl + (f - tl) * float(i) / 24.0, p, hm)
		if not cam.is_position_behind(w2):
			axis.append(cam.unproject_position(w2))
	if axis.size() > 1:
		draw_polyline(axis, Color(1, 1, 1, 0.75 * (1.0 - tl)), maxf(2.4 * k, 1.5), true)
	for i in 22:
		var sm: = fposmod(_rnd(i) + _fl * 1.3, 1.0) * (f - tl) + tl
		var am: = _cyc_point(mouth, to, sm, p, hm)
		var um: = (_cyc_point(mouth, to, minf(sm + 0.01, 1.0), p, hm) - am).normalized()
		var m1: = um.cross(Vector3.UP)
		m1 = m1.normalized() if m1.length() > 0.001 else Vector3.RIGHT
		var rr: = _cyc_r(sm, hm, mpp) * 1.05
		var th2: = _rnd(i + 5.0) * TAU
		var wm: Vector3 = am + (m1 * cos(th2) + um.cross(m1) * sin(th2)) * rr * _rnd(i + 9.0)
		if cam.is_position_behind(wm):
			continue
		var near2: = (sin(th2) + 1.0) * 0.5
		var sq: = maxf(2.6 * k, 1.5)
		draw_rect(Rect2(cam.unproject_position(wm), Vector2(sq, sq)), Color(0.957, 0.988, 1.0, (0.5 + 0.5 * near2) * (1.0 - tl)))
	if not clash_point.is_finite():
		_cyc_foe(cam, to, foe_px, k)



func _cyc_shadow(cam: Camera3D, m: Vector3, t: Vector3, p: float, hm: float, mpp: float, f: float, tl: float, gy: float) -> void :
	var right: = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length() > 0.001 else Vector3.RIGHT
	var fwd: = Vector3( - cam.global_transform.basis.z.x, 0.0, - cam.global_transform.basis.z.z)
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	for i in 25:
		var s: = tl + (f - tl) * float(i) / 24.0
		var a: = _cyc_point(m, t, s, p, hm)
		var g: = Vector3(a.x, gy + 0.01, a.z)
		if cam.is_position_behind(g):
			continue
		var r: = _cyc_r(s, hm, mpp) * 0.9
		var c: = cam.unproject_position(g)
		var rx: = absf(cam.unproject_position(g + right * r).x - c.x) * 0.3
		var ry: = absf(cam.unproject_position(g + fwd * r).y - c.y) * 0.55
		var poly: = PackedVector2Array()
		for q in 14:
			var an: = TAU * float(q) / 14.0
			poly.append(c + Vector2(cos(an) * maxf(rx, 2.0), sin(an) * maxf(ry, 1.5)))
		draw_colored_polygon(poly, Color(0.08, 0.16, 0.08, 0.07))



func _cyc_foe(cam: Camera3D, to: Vector3, foe_px: float, k: float) -> void :
	var a: = _foe_alpha()
	if a <= 0.0 or _fl < travel:
		return
	var c: = cam.unproject_position(to)
	for i in 8:
		var ph: = fposmod(_fl * 2.1 + float(i) / 8.0, 1.0)
		var an: = _rnd(i) * TAU
		var rr: = (0.25 + 0.45 * ph) * foe_px
		var at: = c + Vector2(cos(an) * rr, sin(an) * rr * 0.8 - 0.35 * foe_px * ph * _rnd(i + 3.0))
		draw_arc(at, (5.0 + 8.0 * ph) * k, an, an + 1.9, 10, Color(0.957, 0.988, 1.0, sin(ph * PI) * 0.85 * a), maxf(2.2 * k, 1.5), true)






func _vortex(cam: Camera3D, mouth: Vector3, h_px: float, foe_px: float) -> void :
	var to: Vector3 = _foe_centre()
	var f: = 1.0 - pow(1.0 - _front_t(), 2.0)
	var tl: = clampf((_fl - dur) / 0.25, 0.0, 1.0) if _fl > dur else 0.0
	var pal: Dictionary = cfg.get("palette", {})
	var glow: = Color(String(pal.get("glow", "#9fd8ff")))
	var line: = Color(String(pal.get("line", "#e6f8ff")))
	var core: = Color(String(pal.get("core", "#ffffff")))
	var mote: = Color(String(pal.get("mote", "#f4fcff")))
	var head: = mouth.lerp(to, f)
	head.y += sin(f * PI) * 0.18 * user.look_height()
	if cam.is_position_behind(head):
		return
	var c: = cam.unproject_position(head)
	var k: = maxf(h_px / 109.0, 0.55) * 1.2
	var arrived: = clampf((_fl - travel) / 0.25, 0.0, 1.0)
	var size: = foe_px * (0.38 + 0.34 * arrived) * (1.0 - tl * 0.4)
	var a_all: = 1.0 - tl
	var spin: = _fl * 11.0

	for layer in 2:
		var r: = size * (1.0 if layer == 0 else 0.62)
		var dir: = 1.0 if layer == 0 else -1.4
		for b in 3:
			var a0: = spin * dir + float(b) * TAU / 3.0 + layer * 0.6
			_scythe(c, r, a0, 1.25, glow, line, k, a_all * (1.0 if layer == 0 else 0.85))
	draw_circle(c, size * 0.1, Color(core.r, core.g, core.b, 0.5 * a_all))
	for i in 14:
		var ph: = fposmod(_rnd(i) + _fl * 0.9, 1.0)
		var an: = _rnd(i + 4.0) * TAU + _fl * 7.0
		var rr: = size * (0.3 + 0.8 * ph)
		var at: = c + Vector2(cos(an) * rr, sin(an) * rr * 0.8)
		var sq: = maxf((2.4 + 2.0 * _rnd(i + 8.0)) * k, 1.5)
		draw_rect(Rect2(at - Vector2(sq, sq) * 0.5, Vector2(sq, sq)), Color(mote.r, mote.g, mote.b, sin(ph * PI) * a_all))



func _scythe(c: Vector2, r: float, a0: float, span: float, glow: Color, line: Color, k: float, alpha: float) -> void :
	var outer: = PackedVector2Array()
	var inner: = PackedVector2Array()
	var n: = 12
	for i in n + 1:
		var q: = float(i) / float(n)
		var th: = a0 + q * span
		var w: = sin(q * PI) * r * 0.34
		outer.append(c + Vector2(cos(th) * r, sin(th) * r * 0.8))
		inner.append(c + Vector2(cos(th) * (r - w), sin(th) * (r - w) * 0.8))
	var poly: = PackedVector2Array()
	poly.append_array(outer)
	for i in range(n, -1, -1):
		poly.append(inner[i])
	var col: = Color(glow.r, glow.g, glow.b, 0.7 * alpha)
	if Geometry2D.triangulate_polygon(poly).size() >= 3:
		draw_colored_polygon(poly, col)
	draw_polyline(outer, Color(line.r, line.g, line.b, 0.95 * alpha), maxf(2.4 * k, 1.5), true)








const FLAME_PARTS: = 260
const FLAME_DROPS: = 12
const FLAME_DROP_FALL: = 0.38
const FLAME_GROUND_LINGER: = 1.1
const FIRE_RAMP: = [Color(1.0, 1.0, 0.85), Color(1.0, 0.82, 0.25), Color(1.0, 0.47, 0.06), Color(0.95, 0.25, 0.05)]


func _fire_col(a: float, alpha: float) -> Color:
	var f: = clampf(a, 0.0, 1.0) * 3.0
	var i: = mini(2, int(f))
	var c: Color = (FIRE_RAMP[i] as Color).lerp(FIRE_RAMP[i + 1], f - float(i))
	c.a = alpha
	return c



func _flame_disc(c: Vector2, r: float, col: Color) -> void :
	draw_circle(c, r, Color(col.r, col.g, col.b, col.a * 0.35))
	draw_circle(c, r * 0.68, Color(col.r, col.g, col.b, col.a * 0.5))
	draw_circle(c, r * 0.38, Color(col.r, col.g, col.b, col.a * 0.75))


func _flame_r(s: float, hm: float, mpp: float) -> float:
	return maxf(hm * (0.048 + 0.45 * s), mpp * (4.0 + 22.0 * s))


func _flame(cam: Camera3D, mouth: Vector3, h_px: float, foe_px: float) -> void :
	var hm: float = user.look_height()
	var feet: Vector3 = user.sprite.global_position
	var raw_px: = maxf(absf(cam.unproject_position(feet + Vector3.UP * hm).y - cam.unproject_position(feet).y), 8.0)
	var mpp: = hm / raw_px
	var to: Vector3 = _foe_centre()
	var f: = 1.0 - pow(1.0 - _front_t(), 3.0)
	var fade: = 1.0 - clampf((_fl - dur) / 0.26, 0.0, 1.0) if _fl > dur else 1.0
	var k: = maxf(h_px / 109.0, 0.55) * 1.2
	if not clash_point.is_finite() and _fl >= travel:
		_flame_ground(cam, to, hm, k)
	if f <= 0.0 or fade <= 0.0:
		return
	var tl: = 0.0
	var p: = _cyc_curve_p(mouth, to, hm)
	var cam_pos: = cam.global_position
	var ref: = maxf(cam_pos.distance_to(mouth), 0.01)
	var parts: = []
	for i in FLAME_PARTS:
		var s0: = fposmod(float(i) / FLAME_PARTS + _fl * 1.7 * (0.7 + 0.6 * _rnd(i)), 1.0)
		var s: = tl + (f - tl) * s0
		var a: = _cyc_point(mouth, to, s, p, hm)
		var u: = (_cyc_point(mouth, to, minf(s + 0.01, 1.0), p, hm) - _cyc_point(mouth, to, maxf(s - 0.01, 0.0), p, hm)).normalized()
		var n1: = u.cross(Vector3.UP)
		n1 = n1.normalized() if n1.length() > 0.001 else Vector3.RIGHT
		var n2: = u.cross(n1)
		var r: = _flame_r(s, hm, mpp) * 0.9
		var th: = _rnd(i + 5.0) * TAU + _fl * 4.0 * (_rnd(i + 9.0) - 0.5) * 4.0
		var rr: = r * sqrt(_rnd(i + 11.0))
		var flick: = sin(_fl * 20.0 + i * 3.1) * 0.03 * hm
		var w: Vector3 = a + n1 * (cos(th) * rr + flick) + n2 * (sin(th) * rr)
		w.y += s0 * 0.12 * hm
		if cam.is_position_behind(w):
			continue
		var d: = cam_pos.distance_to(w)
		parts.append({"pos": cam.unproject_position(w), "s0": s0, "d": d, "size": (9.0 + 24.0 * s0 + _rnd(i + 1.0) * 9.0) * k * (ref / d), "rn": _rnd(i + 13.0), 
			"al": sin(minf(1.0, s0 * 6.0) * PI * 0.5) * (1.0 - 0.55 * pow(s0, 4.0)) * fade})
	parts.sort_custom( func(x, y): return x.d > y.d)
	for pt in parts:
		_flame_disc(pt.pos, pt.size * 1.15, _fire_col(0.2 + pt.s0 * 0.5 + 0.12 * pt.rn, 0.8 * pt.al))
	for pt in parts:
		if pt.s0 < 0.85:
			_flame_disc(pt.pos, pt.size * 0.7, _fire_col(pt.s0 * 0.5, 0.65 * pt.al))
	for pt in parts:
		if pt.s0 < 0.5:
			draw_circle(pt.pos, pt.size * 0.28, _fire_col(0.0, 0.85 * pt.al))
	if not clash_point.is_finite():
		_flame_foe(cam, to, foe_px, k, mpp, hm)



func _flame_ground(cam: Camera3D, to: Vector3, hm: float, k: float) -> void :
	if not is_instance_valid(target):
		return
	if not _gf_set:
		_gf_feet = target.global_position
		_gf_set = true
	var fwd: Vector3 = _gf_feet - user.global_position
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.RIGHT
	var side: Vector3 = fwd.cross(Vector3.UP).normalized()
	var span: = maxf(dur - travel - 0.12, 0.2)
	var die: = dur + FLAME_GROUND_LINGER
	var ref: = maxf(cam.global_position.distance_to(to), 0.01)
	for i in FLAME_DROPS:
		var ts: = travel + float(i) * span / FLAME_DROPS
		var u: = (_fl - ts) / FLAME_DROP_FALL
		if u < 0.0:
			continue
		var land: Vector3 = _gf_feet + fwd * (-0.72 + 1.2 * _rnd(i + 42.0)) * hm + side * (_rnd(i + 43.0) - 0.5) * 0.88 * hm
		if u < 1.0:
			var st: Vector3 = to - fwd * 0.3 * hm + side * (_rnd(i + 40.0) - 0.5) * 0.2 * hm + Vector3.UP * (_rnd(i + 41.0) - 0.3) * 0.3 * hm
			var pos: Vector3 = st.lerp(land, u)
			pos.y = lerpf(st.y, land.y + 0.04 * hm, u * u)
			if not cam.is_position_behind(pos):
				_flame_disc(cam.unproject_position(pos), 7.0 * k * ref / cam.global_position.distance_to(pos), _fire_col(0.25, 0.9))
			continue
		var live: = 1.0 if _fl < die - 0.4 else clampf((die - _fl) / 0.4, 0.0, 1.0)
		if live <= 0.0 or cam.is_position_behind(land):
			continue
		var age: = _fl - (ts + FLAME_DROP_FALL)
		var pop: = clampf(age / 0.12, 0.0, 1.0)
		var h: = (0.34 + 0.28 * _rnd(i + 44.0)) * live * (0.8 + 0.2 * sin(_fl * 25.0 + i * 2.3))
		var sc: = k * ref / cam.global_position.distance_to(land)
		for j in 3:
			var at: = cam.unproject_position(land + Vector3(0, 0.04 * hm + h * hm * j * 0.45 * pop, 0) + side * (_rnd(i * 3.0 + j) - 0.5) * 0.08 * hm)
			_flame_disc(at, (19.0 - 5.0 * j) * sc * live * pop, _fire_col(0.55 - 0.25 * j, 0.75))
		draw_circle(cam.unproject_position(land + Vector3(0, 0.05 * hm + h * hm * 0.6 * pop, 0)), 4.5 * sc * live * pop, _fire_col(0.0, 0.8 * live))



func _flame_foe(cam: Camera3D, to: Vector3, foe_px: float, k: float, mpp: float, hm: float) -> void :
	if not is_instance_valid(target) or _fl < travel:
		return
	var on: = clampf((_fl - travel) / 0.26, 0.0, 1.0)
	var off: = clampf(1.0 - (_fl - dur) / 0.7, 0.0, 1.0) if _fl > dur else 1.0
	var a: = on * off
	if a <= 0.0:
		return
	var feet: Vector3 = target.sprite.global_position
	var right: = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length() > 0.001 else Vector3.RIGHT
	var fwd: = Vector3( - cam.global_transform.basis.z.x, 0.0, - cam.global_transform.basis.z.z)
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	for i in 7:
		var g: = feet + right * (_rnd(i) - 0.5) * hm * 0.6 + fwd * (_rnd(i + 7.0) - 0.5) * hm * 0.45
		if cam.is_position_behind(g):
			continue
		var r: = hm * (0.17 + 0.24 * _rnd(i + 3.0))
		var c: = cam.unproject_position(g)
		var rx: = absf(cam.unproject_position(g + right * r).x - c.x)
		var ry: = absf(cam.unproject_position(g + fwd * r).y - c.y)
		var poly: = PackedVector2Array()
		for q in 14:
			var an: = TAU * float(q) / 14.0
			poly.append(c + Vector2(cos(an) * maxf(rx, 2.0), sin(an) * maxf(ry, 1.5)))
		draw_colored_polygon(poly, Color(0.1, 0.05, 0.02, 0.18 * a))
	var c0: = cam.unproject_position(to)
	for i in 14:
		var ph: = fposmod(_rnd(i) + _fl * 1.4, 1.0)
		var at: = c0 + Vector2((_rnd(i + 3.0) - 0.5) * foe_px * 0.9, foe_px * 0.25 - ph * foe_px * 0.9)
		var sq: = maxf(2.6 * k, 1.5)
		var col: = Color(1.0, 0.55, 0.24, sin(ph * PI) * 0.9 * a) if i % 2 == 0 else Color(1.0, 0.85, 0.63, sin(ph * PI) * 0.9 * a)
		draw_rect(Rect2(at, Vector2(sq, sq)), col)



func _flame_tell(cam: Camera3D, mouth: Vector3, h_px: float, g: float) -> void :
	var m: = cam.unproject_position(mouth)
	var k: = maxf(h_px / 109.0, 0.55) * 1.2
	for i in 5:
		var a0: = _t * 12.0 * (1.0 + i * 0.25) + i * 1.3
		var r: = h_px * (0.06 + 0.13 * g) * (0.6 + 0.25 * i)
		var at: = m + Vector2(cos(a0) * r * 0.5 - 4.0 * k, sin(a0) * r * 0.6 - g * 6.0 * k * float(i % 2))
		_flame_disc(at, r * (1.0 - 0.1 * i), _fire_col(0.15 + i * 0.18, 0.35 + 0.45 * g))
	_flame_disc(m + Vector2(-3.0 * k, 0), h_px * (0.08 + 0.2 * g), _fire_col(0.05, 0.5 + 0.4 * g))



func _draw_tell(cam: Camera3D, srcs: Array, h: float) -> void :
	var g: = clampf(_t / maxf(windup, 0.001), 0.0, 1.0)
	match String(cfg.get("kind", "jet")):
		"flame":
			_flame_tell(cam, srcs[0], h, g)
			return
		"puffs":
			_flame_tell(cam, srcs[0], h, g)
			return
		"mega":
			_mega_tell(cam, srcs, h, g)
			return
		"tube":
			_tube_tell(cam, srcs, h, g)
			return
		"tornado":
			_tornado_tell(cam, h, g)
			return
	if String(cfg.get("style", "water")) == "sun":
		return
	var aurora: = String(cfg.get("style", "water")) == "aurora"
	for s in srcs:
		var m: = cam.unproject_position(s)
		var n: = 14 if aurora else (8 if srcs.size() > 1 else 10)
		for i in n:
			var q: = fposmod(_t * 3.0 + float(i) / n, 1.0)
			var an: = i * (0.45 if aurora else 0.63) + (_t * 4.0 if aurora else 0.0)
			var r: = h * ((0.5 if aurora else 0.7) * (1.0 - q) + 0.08)
			var col: = Color.from_hsv(fposmod(float(i) / n + _t * 0.6, 1.0), 0.45, 1.0, 0.85 * g) if aurora else Color(0.75, 0.92, 1.0, 0.8 * g)
			draw_circle(m + Vector2(cos(an), sin(an) * 0.8) * r, maxf(1.5, h * 0.035), col)
		draw_circle(m, h * (0.05 + 0.16 * g), Color(0.7, 0.92, 1.0, 0.6))



func _alpha_at(u: float, tail: float, head: float, h: float) -> float:
	var a_t: = 0.15 + 0.85 * clampf((u - tail) / (h * 0.6), 0.0, 1.0)
	var a_h: = 1.0 - 0.75 * clampf((u - (head - h * 0.5)) / (h * 0.5), 0.0, 1.0)
	return a_t * a_h


func _jet(from: Vector2, to: Vector2, h: float, idx: int) -> void :
	var dv: = to - from
	var lax: = maxf(dv.length(), 1.0)
	var ux: = dv / lax
	var nx: = Vector2( - ux.y, ux.x)
	var ltot: = lax + h * 0.1
	var head: = ltot * clampf(_fl / travel, 0.0, 1.0)
	var tail: = ltot * clampf((_fl - dur) / RETRACT, 0.0, 1.0) if _fl > dur else 0.0
	if head <= tail + 2.0:
		return
	var hw: = h * float(cfg.get("hw", 0.3)) * (1.0 + 0.06 * sin(_fl * 60.0))
	var n: = maxi(2, int((head - tail) / 3.0))
	for layer in cfg.get("layers", []):
		var w: = float(layer[0])
		var col: = Color(String(layer[1]))
		var base_a: = float(layer[2])
		var pts: = PackedVector2Array()
		var cols: = PackedColorArray()
		for i in n + 1:
			var u: = tail + (head - tail) * i / n
			pts.append(from + ux * u - nx * hw * w)
			cols.append(Color(col, base_a * _alpha_at(u, tail, head, h)))
		for i in range(n, -1, -1):
			var u2: = tail + (head - tail) * i / n
			pts.append(from + ux * u2 + nx * hw * w)
			cols.append(Color(col, base_a * _alpha_at(u2, tail, head, h)))
		draw_polygon(pts, cols)
	var stripes: = int(cfg.get("stripes", 0))
	for i in stripes:
		var ph: = i * TAU / stripes - _fl * float(cfg.get("spin", 12.0))
		var prev: = Vector2.ZERO
		var have: = false
		var u: = tail
		while u <= head:
			var th: = u / (h * float(cfg.get("pitch", 0.5))) * TAU + ph
			var off: = hw * 0.8 * sin(th)
			var fr: = cos(th)
			var p: = from + ux * u + nx * off
			if have and fr > 0.0:
				draw_line(prev, p, Color(1, 1, 1, (0.25 + 0.6 * fr) * _alpha_at(u, tail, head, h)), maxf(1.5, h / 22.0 * (0.5 + fr)))
			prev = p
			have = true
			u += 4.0
	if bool(cfg.get("frills", false)):
		_frills(from, ux, nx, tail, head, hw, h)
	if String(cfg.get("style", "water")) == "aurora":
		_rainbow_rings(from, ux, lax, tail, head, h)
	for i in 22:
		var q: = fposmod(_fl * 2.8 + i * 0.047, 1.0)
		var uu: = tail + (head - tail) * q
		var off2: = (_rnd(i + 3.0) - 0.5) * hw * 2.6 * (1.0 + q * 0.6)
		draw_circle(from + ux * uu + nx * off2, maxf(1.0, h * (0.03 + 0.035 * _rnd(i + 1.0))), 
			Color(Color.WHITE if i % 3 != 0 else Color("bfeaff"), 0.85 * (1.0 - q * 0.5)))




func _frills(from: Vector2, ux: Vector2, nx: Vector2, tail: float, head: float, hw: float, h: float) -> void :
	var span: = maxf(head - tail, 1.0)
	for i in 18:
		var q: = fposmod(_fl * 3.4 + float(i) / 18.0, 1.0)
		var u: = tail + span * q
		var side: = 1.0 if i % 2 == 0 else -1.0
		var grow: = 0.6 + 0.8 * q
		var base: = from + ux * u + nx * side * hw * 0.85 * grow
		var tip: = base + nx * side * h * (0.07 + 0.06 * _rnd(float(i) + floorf(_fl * 18.0))) * grow - ux * h * 0.08
		var back: = base - ux * h * (0.1 + 0.05 * _rnd(float(i) + 5.0))
		var fwd: = base + ux * h * 0.04
		var a: = 0.95 * _alpha_at(u, tail, head, h)
		draw_colored_polygon(PackedVector2Array([back, tip, fwd]), Color(1, 1, 1, a))


func _rainbow_rings(from: Vector2, ux: Vector2, lax: float, tail: float, head: float, h: float) -> void :
	var n: = 9
	var span: = maxf(10.0, head - tail)
	var rot: = ux.angle()
	for i in n:
		var u: = tail + fposmod(_fl * 4.2 * h + i * lax / n, span)
		var f: = minf(1.0, (u - tail) / (h * 0.5))
		var r: = h * (0.2 + 0.05 * sin(i + _fl * 10.0))
		var c: = from + ux * u
		var pts: = PackedVector2Array()
		for k in 25:
			var an: = TAU * k / 24.0
			pts.append(c + Vector2(cos(an) * r * 0.3, sin(an) * r).rotated(rot))
		draw_polyline(pts, Color.from_hsv(fposmod(u / lax * 0.9 + _fl * 0.8, 1.0), 0.8, 1.0, f * 0.95), maxf(2.0, h * 0.06), true)
		draw_polyline(pts, Color(1, 1, 1, f * 0.55), maxf(1.0, h * 0.02), true)



func _sheet(id: String, frame: int, at: Vector2, size: float, alpha: float, rot: = 0.0) -> void :
	var e: Dictionary = PmdFx.entry(id)
	var tex: Texture2D = _sheets.get(id)
	if e.is_empty() or tex == null or frame < 0 or frame >= int(e.frames):
		return
	var fs: = Vector2(float(e.frame[0]), float(e.frame[1]))
	draw_set_transform(at, rot, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(Vector2( - size, - size) * 0.5, Vector2(size, size)), Rect2(Vector2(frame * fs.x, 0), fs), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _loop_frame(id: String, secs: float) -> int:
	var e: Dictionary = PmdFx.entry(id)
	return int(floor(secs * float(e.fps))) % int(e.frames) if not e.is_empty() else 0


func _foe_alpha() -> float:
	if _fl <= 0.0 or _fl > dur + 0.28:
		return 0.0
	return 1.0 - clampf((_fl - dur) / 0.28, 0.0, 1.0) if _fl > dur else clampf((_fl - travel + 0.04) / 0.12, 0.0, 1.0)



func _water_foe(cam: Camera3D, h: float, fxc: Vector2) -> void :
	var a: = _foe_alpha()
	if a <= 0.0:
		return
	var feet: = fxc + Vector2(0, h * 0.5)
	if is_instance_valid(target):
		feet = cam.unproject_position(target.global_position)
	var fh: = _hpx(cam, target) if is_instance_valid(target) else h
	var back: = Vector2(-1.0, 0.0)
	for i in 8:
		var ph: = fposmod(_fl * 3.5 + i * 0.125, 1.0)
		var an: = - PI * 0.5 + (_rnd(i + 5.0) - 0.5) * 2.4
		var v: = fh * (0.5 + 1.5 * ph)
		var p: = fxc + back * fh * 0.35 + Vector2(cos(an) * v * 0.6, sin(an) * v * 0.9 + fh * 1.6 * ph * ph)
		_sheet("water_spout_drop", _loop_frame("water_spout_drop", _fl + i * 0.06), p, fh * 0.28, a * (1.0 - ph))
	for k in 4:
		var p2: = fxc + back * fh * 0.25 + Vector2((k - 1.5) * fh * 0.2, fh * (0.18 - 0.014 * k))
		_sheet("aqua_tail_splash", _loop_frame("aqua_tail_splash", _fl + k * 0.11), p2, fh * (1.5 + 0.2 * (k % 2)), 0.9 * a)
	var r: = fh * (0.5 + 0.35 * sin(_fl * 10.0))
	var pts: = PackedVector2Array()
	for k in 33:
		var an2: = TAU * k / 32.0
		pts.append(feet + Vector2(0, 3) + Vector2(cos(an2) * r, sin(an2) * r * 0.32))
	draw_polyline(pts, Color(0.75, 0.92, 1.0, 0.6 * a), maxf(2.0, fh / 14.0), true)



func _sun_foe(fxc: Vector2, h: float) -> void :
	var a: = _foe_alpha()
	if a <= 0.0 or _fl < travel:
		return
	draw_circle(fxc, h * (0.6 + 0.06 * sin(_fl * 40.0)), Color(1.0, 0.85, 0.35, 0.3 * a))
	draw_circle(fxc, h * 0.38, Color(1.0, 0.96, 0.7, 0.5 * a))
	for i in 12:
		var an: = _fl * 5.0 + i * TAU / 12.0
		var r2: = h * (0.75 + 0.25 * sin(_fl * 25.0 + i * 1.7))
		draw_line(fxc + Vector2(cos(an), sin(an)) * h * 0.4, fxc + Vector2(cos(an), sin(an)) * r2, 
			Color(1.0, 0.92, 0.5, 0.85 * a), maxf(1.5, h * 0.04), true)
	var age: = _fl - travel
	for k in maxi(1, int(round(dur / tick))):
		var e: = age - tick * k
		if e < 0.0 or e > 0.4:
			continue
		var q: = e / 0.4
		var pts: = PackedVector2Array()
		for j in 33:
			var an2: = TAU * j / 32.0
			pts.append(fxc + Vector2(cos(an2), sin(an2) * 1.05) * h * (0.2 + 0.8 * _e(q)))
		draw_polyline(pts, Color(1.0, 0.9, 0.45, (1.0 - q) * 0.8), maxf(2.0, h * 0.06 * (1.0 - q)), true)



func _aurora_foe(fxc: Vector2, h: float) -> void :
	var a: = _foe_alpha()
	if a > 0.0 and _fl >= travel:
		draw_circle(fxc, h * (0.55 + 0.06 * sin(_fl * 50.0)), Color(0.82, 0.96, 1.0, 0.5 * a))
		for i in 10:
			var an: = _fl * 12.0 + i * 0.628
			var r1: = h * 0.45
			var r2: = h * (0.8 + 0.2 * sin(_fl * 30.0 + i))
			draw_line(fxc + Vector2(cos(an), sin(an)) * r1, fxc + Vector2(cos(an), sin(an)) * r2, 
				Color.from_hsv(fposmod(float(i) / 10.0 + _fl, 1.0), 0.7, 1.0, a), maxf(1.5, h * 0.04))
	var age: = _fl - travel
	if age < 0.0:
		return
	var nt: = maxi(1, int(round(dur / tick)))
	for k in nt:
		var e: = age - tick * k
		if e < 0.0 or e > 0.42:
			continue
		var q: = e / 0.42
		var rr: = h * (0.15 + 0.8 * (1.0 - pow(1.0 - q, 3.0)))
		var pts: = PackedVector2Array()
		for j in 33:
			var an2: = TAU * j / 32.0
			pts.append(fxc + Vector2(cos(an2), sin(an2) * 1.05) * rr)
		draw_polyline(pts, Color.from_hsv(fposmod(k * 0.19 + 0.05, 1.0), 0.75, 1.0, (1.0 - q) * (1.0 if k == nt - 1 else 0.6)), 
			maxf(2.0, h * 0.06 * (1.0 - q)), true)
	var e2: = age - tick * (nt - 1)
	if e2 >= 0.0 and e2 < 0.8:
		_sheet("ice_shard_hit", int(e2 * 34.0), fxc, h * 1.0, 0.85)
		var t2: = e2
		for i in 8:
			var an3: = - PI * 0.5 + (_rnd(i + 1.0) - 0.5) * 3.0
			var v: = (1.2 + _rnd(i + 6.0) * 1.6) * h
			_sheet("ice_shard_pieces", (i * 2) % 15, fxc + Vector2(cos(an3) * v * t2, sin(an3) * v * t2 + 3.0 * h * t2 * t2), 
				h * 0.22, 1.0 - e2 / 0.8, t2 * 8.0)
		for i in 6:
			_star(fxc + Vector2((_rnd(i) - 0.5) * h * 1.1, (_rnd(i + 9.0) - 0.5) * h * 1.1), h * 0.1, 1.0 - e2 / 0.8)


func _life() -> float:
	var life: = dur + RETRACT + 0.45
	match String(cfg.get("kind", "jet")):
		"mega":
			life = dur + (2.4 if bool(cfg.get("recharge", true)) else RETRACT + 0.9)
		"tornado":
			life = maxf(life, travel + 1.9)
		"flame":
			life = dur + FLAME_GROUND_LINGER + 0.1
		"puffs":
			life = dur + travel + 0.5
	return life


static func _e(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)



func _gring(c: Vector2, r: float, col: Color, w: float) -> void :
	var pts: = PackedVector2Array()
	for k in 33:
		var an: = TAU * k / 32.0
		pts.append(c + Vector2(cos(an) * r, sin(an) * r * 0.38))
	draw_polyline(pts, col, maxf(1.0, w), true)



func _ring_tube(c: Vector2, rx: float, ry: float, ang: float, col: Color, w: float) -> void :
	var pts: = PackedVector2Array()
	for k in 25:
		var an: = TAU * k / 24.0
		pts.append(c + Vector2(cos(an) * rx, sin(an) * ry).rotated(ang))
	draw_polyline(pts, col, maxf(1.0, w), true)


func _puff(p: Vector2, r: float, rgb: Color, a: float) -> void :
	if a <= 0.01 or r < 1.0:
		return
	for k in 5:
		draw_circle(p, r * (1.0 - k * 0.17), Color(rgb, a * 0.2))
	draw_circle(p + Vector2( - r * 0.25, - r * 0.3), r * 0.4, Color(1, 1, 1, a * 0.3))


func _feet(cam: Camera3D, body: Node3D) -> Vector2:
	return cam.unproject_position(body.sprite.global_position)




func _mega_tell(_cam: Camera3D, _srcs: Array, _h: float, g: float) -> void :
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.2 * _e(g)))



func _mega_user(cam: Camera3D, h: float) -> void :
	if _fl < 0.15:
		draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.2 * (1.0 - _fl / 0.15)))
	if _fl < 0.14:
		draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(1.0, 0.98, 0.92, 0.55 * (1.0 - _fl / 0.14)))
	var e: = _fl - (dur + 0.2)
	if e <= 0.0 or not bool(cfg.get("recharge", true)):
		return
	var g: = _e(e / 0.26) * (1.0 - clampf((e - 1.5) / 0.5, 0.0, 1.0))
	user.fx_deform = Vector2(1.0 + 0.04 * g, 1.0 - 0.1 * g)
	var head: = cam.unproject_position(user.sprite.global_position + Vector3.UP * user.look_height() * 0.9)
	for i in 5:
		var q: = fposmod(e * 1.2 + float(i) / 5.0, 1.0)
		_puff(head + Vector2((i - 2) * h * 0.12, - q * h * 0.5), h * (0.1 + 0.08 * q), Color(0.82, 0.82, 0.86), 0.5 * g * (1.0 - q))
	var font: = ThemeDB.fallback_font
	draw_string(font, head + Vector2( - h * 0.8, - h * 0.75), "RECHARGING", HORIZONTAL_ALIGNMENT_CENTER, h * 1.6, maxi(10, int(h * 0.2)), Color(1.0, 0.914, 0.659, g))



func _tube_tell(cam: Camera3D, srcs: Array, h: float, g: float) -> void :
	for s in srcs:
		var m: = cam.unproject_position(s)
		for i in 12:
			var q: = fposmod(_t * 3.0 + float(i) / 12.0, 1.0)
			var an: = i * 0.52 + _t * 5.0
			var rr: = h * (0.5 * (1.0 - q) + 0.05)
			draw_circle(m + Vector2(cos(an) * rr, sin(an) * rr * 0.8), maxf(1.5, h * 0.03), 
				Color(Color("ff9ae8") if i % 2 == 1 else Color("9ae8ff"), 0.85 * g))
		draw_circle(m, h * (0.04 + 0.12 * g), Color(1.0, 0.784, 0.941, 0.8))


func _hsvq(h: float) -> Color:
	var r: = 150.0 + 100.0 * sin(h * TAU)
	var g: = 150.0 + 100.0 * sin(h * TAU + 2.1)
	var b: = 200.0 + 55.0 * sin(h * TAU + 4.2)
	return Color(clampf(r, 0.0, 255.0) / 255.0, clampf(g, 0.0, 255.0) / 255.0, clampf(b, 0.0, 255.0) / 255.0)


func _tube(cam: Camera3D, from: Vector2, fxc: Vector2, h: float, fh: float) -> void :
	var dv: = fxc - from
	var lax: = maxf(dv.length(), 1.0)
	var ux: = dv / lax
	var ang: = ux.angle()
	var hd: = _e(_fl / travel)
	var tail: = clampf((_fl - dur) / 0.28, 0.0, 1.0) if _fl > dur else 0.0
	for i in 16:
		var q: = fposmod(_fl * 1.6 + float(i) / 16.0, 1.0)
		var u: = lax * (tail + (hd - tail) * q)
		if u > lax * hd or u < lax * tail:
			continue
		var al: = minf(1.0, q * 5.0) * (1.0 - tail)
		var rr: = h * (0.14 + 0.1 * sin(i + _fl * 10.0))
		var ring_col: = _hsvq(fposmod(float(i) / 16.0 + _fl * 0.9, 1.0))
		var sig: Array = cfg.get("colors", [])
		if not sig.is_empty():
			ring_col = Color(String(sig[(i + int(_fl * 9.0)) % sig.size()]))
		_ring_tube(from + ux * u, rr * 0.35, rr * 1.4, ang, Color(ring_col, 0.85 * al), maxf(2.0, h * 0.06))
	if _fl >= travel - 0.02 and _fl < dur + 0.32:
		var a2: = 1.0 - clampf((_fl - dur) / 0.32, 0.0, 1.0) if _fl > dur else clampf((_fl - travel) / 0.12, 0.0, 1.0)
		if (cfg.get("colors", []) as Array).is_empty():
			_sheet("gust_purple", int(_fl * 34.0) % 52, fxc, fh * 1.5, 0.8 * a2)
	var age: = _fl - travel
	if age >= 0.0 and age < dur + 0.4:
		for k in 3:
			var q2: = fposmod(age * 2.0 + float(k) / 3.0, 1.0)
			var pts: = PackedVector2Array()
			for j in 33:
				var an: = TAU * j / 32.0
				pts.append(fxc + Vector2(cos(an) * fh * (0.3 + 0.5 * q2), sin(an) * fh * (0.35 + 0.5 * q2)))
			var fcol: = Color(1.0, 0.604, 0.91)
			var sigc: Array = cfg.get("colors", [])
			if not sigc.is_empty():
				fcol = Color(String(sigc[k % sigc.size()]))
			draw_polyline(pts, Color(fcol, (1.0 - q2) * 0.6), maxf(1.5, fh / 30.0), true)
	if is_instance_valid(target):
		target.jitter_x = sin(age * 50.0) * 0.042 if (age >= 0.0 and age < dur + 0.2) else 0.0



func _tornado_tell(cam: Camera3D, h: float, g: float) -> void :
	var m: = cam.unproject_position(user.sprite.global_position + user.aim_dir() * user.look_height() * 0.2 + Vector3.UP * user.look_height() * 0.7)
	for i in 8:
		var q: = fposmod(_t * 4.0 + float(i) / 8.0, 1.0)
		draw_arc(m, h * (0.3 + 0.6 * q), -0.9, 0.9, 14, Color(0.9, 0.965, 1.0, 0.7 * g * (1.0 - q)), maxf(1.5, h / 28.0), true)


func _tornado(cam: Camera3D, fxc: Vector2, h: float, fh: float) -> void :
	var fade: = 1.0 - clampf((_fl - travel - dur) / 0.3, 0.0, 1.0) if _fl > travel + dur else 1.0
	var gr: = _e((_fl - travel * 0.4) / 0.3) * fade
	var gy: = (_feet(cam, target).y if is_instance_valid(target) else fxc.y + fh * 0.5) + 4.0
	if _fl >= travel * 0.4 and _fl < travel + dur + 0.3:
		for i in 110:
			var sp: = 0.5 + 0.9 * _rnd(i + 4.0)
			var ph: = fposmod(_fl * 0.7 * sp + _rnd(float(i)), 1.0)
			var th: = ph * 10.0 + _fl * 8.0 * (0.8 + 0.4 * _rnd(i + 8.0)) + i
			var rr: = fh * (0.15 + 0.55 * ph) * gr
			var p: = Vector2(fxc.x + cos(th) * rr, gy - ph * fh * 2.3 * gr + sin(th) * rr * 0.32)
			var al: = gr * minf(1.0, ph * 6.0) * (1.0 - clampf((ph - 0.85) / 0.15, 0.0, 1.0))
			var sz: = maxf(2.0, fh * (0.05 + 0.05 * _rnd(float(i))))
			draw_rect(Rect2(p.round(), Vector2(sz, sz)), Color(Color("e6f6ff") if i % 4 != 0 else Color("9ad0f0"), al * 0.9))
		for k in 6:
			var q: = fposmod(_fl * 1.6 + float(k) / 6.0, 1.0)
			var rx: = fh * (0.2 + 0.55 * q) * gr
			var pts: = PackedVector2Array()
			for j in 33:
				var an: = TAU * j / 32.0
				pts.append(Vector2(fxc.x + cos(an) * rx, gy - q * fh * 2.0 * gr + sin(an) * rx * 0.38))
			draw_polyline(pts, Color(1, 1, 1, 0.65 * gr * (1.0 - q * 0.4)), maxf(2.0, fh / 22.0), true)
	if is_instance_valid(target):
		var age: = _fl - travel
		if age >= 0.0 and age < 1.7:
			var q2: = clampf(age / 1.5, 0.0, 1.0)
			target.fx_lift = 1.25 * pow(sin(PI * q2), 0.7)
			target.fx_roll = q2 * PI * 6.0 * (1.0 - q2 * 0.3)
		else:
			target.fx_lift = 0.0
			target.fx_roll = 0.0





func _buzz(cam: Camera3D, from: Vector2, fxc: Vector2, h: float, fh: float) -> void :
	var fade: = 1.0 - clampf((_fl - dur) / 0.15, 0.0, 1.0) if _fl > dur else 1.0
	var dv: = fxc - from
	var lax: = maxf(dv.length(), 1.0)
	var ux: = dv / lax
	var nx: = Vector2( - ux.y, ux.x)
	for i in 9:
		var e: = _fl - i * 0.11
		if e < 0.0 or e > 0.3 or i * 0.11 > dur:
			continue
		var p: = e / 0.3
		_sheet("bug_buzz", mini(15, int(p * 15.0)), from.lerp(fxc, p), h * (0.35 + p), 1.0 - p * 0.4)
	for i in 7:
		var q: = fposmod(_fl * 2.2 + float(i) / 7.0, 1.0)
		var u: = q * lax
		var off: = (_rnd(i + 3.0) - 0.5) * u * 0.5 - h * 0.2 * sin(q * TAU)
		_sheet("music_notes", int(_rnd(i + 9.0) * 44.0), from + ux * u + nx * off + Vector2(0, - q * h * 0.2), h * 0.28 * 1.6, (1.0 - q) * fade)
	for k in 8:
		var e: = _fl - travel - k * dur / 8.0
		if e < 0.0 or e > 0.26:
			continue
		var q: = e / 0.26
		var ell: = PackedVector2Array()
		for j in 33:
			var an: = TAU * j / 32.0
			ell.append(fxc + Vector2(cos(an) * fh * (0.25 + 0.5 * q), sin(an) * fh * (0.3 + 0.55 * q)))
		draw_polyline(ell, Color(0.847, 0.941, 0.439, (1.0 - q) * 0.7), maxf(1.5, fh / 26.0), true)

	var live: = _fl < dur
	user.jitter_x = sin(_fl * 55.0) * 0.015 if live else 0.0
	if is_instance_valid(target):
		target.jitter_x = sin((_fl - travel) * 66.0) * 0.035 * 0.5 if (_fl > travel and live) else 0.0


func _exit_tree() -> void :
	if is_instance_valid(user):
		user.jitter_x = 0.0
		user.fx_deform = Vector2.ONE
	if is_instance_valid(target):
		target.jitter_x = 0.0
		target.fx_lift = 0.0
		target.fx_roll = 0.0


func _star(c: Vector2, r: float, a: float) -> void :
	var pts: = PackedVector2Array()
	for i in 8:
		var an: = i * PI / 4.0
		var rr: = r * 0.28 if i % 2 == 1 else r
		pts.append(c + Vector2(cos(an), sin(an)) * rr)
	draw_colored_polygon(pts, Color(1, 1, 1, a))



func _bubble(p: Vector2, r: float, a: float) -> void :
	if a <= 0.01 or r < 0.5:
		return
	draw_circle(p, r, Color(0.157, 0.588, 0.9, 0.45 * a))
	draw_circle(p + Vector2( - r * 0.05, - r * 0.05), r * 0.82, Color(0.47, 0.82, 1.0, 0.3 * a))
	draw_arc(p, r, 0.0, TAU, 18, Color("e8fbff", a), maxf(1.0, r * 0.16), true)
	draw_circle(p + Vector2( - r * 0.36, - r * 0.4), maxf(0.8, r * 0.2), Color(1, 1, 1, a))


func _helix(from: Vector2, to: Vector2, h: float) -> void :
	var dv: = to - from
	var lax: = maxf(dv.length(), 1.0)
	var ux: = dv / lax
	var nx: = Vector2( - ux.y, ux.x)
	var flight: = travel
	for st in 2:
		for i in 30:
			var age2: = _fl - i * 0.028 + (0.014 if st == 1 else 0.0)
			if age2 < 0.0 or age2 > flight:
				continue
			if i * 0.028 > dur:
				continue
			var q: = age2 / flight
			var u: = lax * q
			var th: = q * 9.0 + st * PI + i * 0.2
			var rad: = h * (0.02 + 0.3 * q)
			var p: = from + ux * u + nx * sin(th) * rad + Vector2(0, cos(th) * rad * 0.5)
			var z: = (cos(th) + 1.0) * 0.5
			_bubble(p, h * (0.07 + 0.1 * q + 0.03 * z), minf(1.0, q * 4.0) * (1.0 - clampf((q - 0.9) / 0.1, 0.0, 1.0)))


func _bubble_foe(fxc: Vector2, h: float, _from: Vector2) -> void :
	if _fl < travel or _fl > dur + 0.26 + travel:
		return
	var rel: = _fl > dur + travel
	var a: = 1.0 - clampf((_fl - dur - travel) / 0.26, 0.0, 1.0) if rel else 1.0
	var n: = 5
	for i in n:
		var ph: = fposmod(_fl * 2.0 + float(i) / n, 1.0)
		var th: = i * 2.4 + _fl * 2.0
		var rr: = h * (0.25 + 0.2 * _rnd(i))
		var p: = fxc + Vector2(cos(th) * rr, sin(th) * rr * 0.8 - ph * h * 0.3)
		_bubble(p, h * (0.07 + 0.05 * _rnd(i + 1.0)) * (1.0 - ph * 0.3), a * (1.0 - ph))
	var nt: = maxi(1, int(round(dur / tick)))
	for k in nt:
		var e: = (_fl - travel) - tick * k
		if e < 0.0 or e >= 0.42:
			continue
		for i in 2:
			var p2: = fxc + Vector2((_rnd(k * 5.0 + i) - 0.5) * h * 0.8, (_rnd(k * 7.0 + i + 3.0) - 0.5) * h * 0.8)
			_sheet("bubble_pop_blue", int(e * 26.0), p2, h * 0.8, 1.0)
