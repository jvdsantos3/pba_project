extends Control















const LIFE: = 30.0
const FADE: = 1.0
const TRAIL_STEP: = 0.2
const MARK_GROUP: = "style_a_dig"
const CRACK_LIFE: = 10.0
const CRACK_FADE: = 2.0
const DIG_TEX: = preload("res://assets/vfx/pmd/dig.png")
const ROCK_TEX: = preload("res://assets/vfx/pmd/rock_pieces.png")
const WILD_TEX: = preload("res://assets/vfx/pmd/wilddig.png")

var combat: RefCounted = null
var body: Node3D = null
var foe: Node3D = null
var h: = 1.0

var _marks: Array = []
var _start: Dictionary = {}
var _sample_prev: = Vector3.ZERO
var _trail_since: = 0.0
var _sink_total: = 1.0
var _seen_under: = false
var _surfaced: = false
var _wall: = 0.0
var _jit_foe: Node3D = null
var _erupt_t: = -1.0
var _erupt_at: = Vector3.ZERO
var _erupt_dir: = Vector3.ZERO
var _entry_t: = 0.0
var _ridge: Array = []
var _star_at: = Vector3.INF
var _star_born: = 0.0
var _g: Node3D = null
var _star_node: Node3D = null
var _crack_mat: StandardMaterial3D = null


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(MARK_GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(body):
		_add_mark(body.global_position, 0.38, 0.26, 1, 0.0, "crater")
		_start = _marks.back()
		_sample_prev = body.global_position
		_sink_total = maxf(float(combat._dig_sink), 0.001) if is_instance_valid(combat) else 1.0


func _exit_tree() -> void :
	_set_jitter(0.0)
	if is_instance_valid(_g):
		_g.queue_free()






static func trail_step(prev: Vector3, to: Vector3, since: float, step: float, out: Array) -> Array:
	var d: = prev.distance_to(to)
	if step <= 0.0 or d <= 1e-06:
		return [to, since]
	var dir: = (to - prev) / d
	var walked: = 0.0
	while since + (d - walked) >= step:
		walked += step - since
		out.append(prev + dir * walked)
		since = 0.0
	since += d - walked
	return [to, since]



static func expired(wall: float) -> bool:
	return wall >= LIFE


func _process(delta: float) -> void :
	_wall += delta
	_entry_t += delta
	if _erupt_t >= 0.0:
		_erupt_t += delta
	if expired(_wall):
		queue_free()
		return
	if not _surfaced and is_instance_valid(combat):
		if combat.underground and is_instance_valid(body):
			if not _seen_under:
				_seen_under = true
				_sink_total = maxf(float(combat._dig_sink), 0.001)
			_seen_under = true
			_lay_trail(body.global_position)
			_ridge_step(body.global_position)
			_tremor()
		elif _seen_under and is_instance_valid(body):

			_add_mark(body.global_position, 0.42, 0.3, 77, 1.0, "crater")
			_star_at = body.global_position
			_star_born = _wall
			_make_star(_star_at)
			_erupt_at = body.global_position
			_erupt_dir = Vector3(combat.dash_dir.x, 0.0, combat.dash_dir.z).normalized()
			_erupt_t = 0.0
			_finish()
		elif is_instance_valid(combat) and not _start.is_empty():

			var sink: = float(combat._dig_sink)
			_start.grow = clampf(1.0 - sink / _sink_total, 0.0, 1.0)
			if sink <= 0.0 and not combat.underground:


				_finish()
	elif not is_instance_valid(combat) and not _surfaced and not _marks.is_empty():

		_surfaced = true
		_set_jitter(0.0)
	_sync_ground()
	queue_redraw()


func _lay_trail(at: Vector3) -> void :
	var out: Array = []
	var res: = trail_step(_sample_prev, at, _trail_since, TRAIL_STEP * h, out)
	_sample_prev = res[0]
	_trail_since = float(res[1])
	for p in out:
		_add_mark(p, 0.14, 0.08 + 0.03 * _rnd(int(_marks.size()), 4), _marks.size() * 3 + 1, 1.0, "crack")



func _finish() -> void :
	_surfaced = true
	_set_jitter(0.0)
	combat = null
	body = null
	foe = null


func _add_mark(pos: Vector3, rx: float, ry: float, seed: int, grow: float, kind: = "crater") -> void :
	var m: = {"pos": pos, "h": h, "rx": rx, "ry": ry, "seed": seed, "grow": grow, "kind": kind, "born": _wall, "n": null}
	m["n"] = _make_crater(pos, rx, seed) if kind == "crater" else _make_crack(pos, seed)
	_marks.append(m)



func _ridge_step(at: Vector3) -> void :
	if _ridge.is_empty() or Vector3(at.x, 0.0, at.z).distance_to(Vector3(_ridge.back().pos.x, 0.0, _ridge.back().pos.z)) > 0.06 * h:
		_ridge.append({"pos": at, "born": _wall})
	while not _ridge.is_empty() and _wall - float(_ridge[0].born) > 0.5:
		_ridge.pop_front()




func _tremor() -> void :
	if not is_instance_valid(foe) or foe.sprite == null:
		return
	var p: = clampf(float(combat.dash_progress()), 0.0, 1.0)
	_set_jitter(sin(_wall * 70.0) * 0.03 * clampf(p * 2.0, 0.0, 1.0), foe)




func _set_jitter(h_frac: float, who: Node3D = null) -> void :
	if who != null:
		_jit_foe = who
	if is_instance_valid(_jit_foe) and _jit_foe.has_method("set_dig_jitter"):
		_jit_foe.set_dig_jitter(h_frac)
	if h_frac == 0.0:
		_jit_foe = null


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or h <= 0.0:
		return
	var alpha: = 1.0 if _wall < LIFE - FADE else clampf((LIFE - _wall) / FADE, 0.0, 1.0)

	for r in _ridge:
		var age: = (_wall - float(r.born)) / 0.45
		if age < 1.0:
			_mound(cam, r.pos, h, 0.3 * (1.0 - 0.5 * age), 0.16 * (1.0 - 0.6 * age), 9, alpha * (1.0 - age) * 0.8)
	if _entry_t < 0.9 and not _start.is_empty():
		_entry_fx(cam, _start.pos, alpha)
	if _erupt_t >= 0.0 and _erupt_t <= 1.2:
		_erupt_fx(cam, alpha)
	if not _surfaced and is_instance_valid(combat):
		if _seen_under and is_instance_valid(body):

			_mound(cam, body.global_position, h, 0.42, 0.24, 5, alpha)
			_ridge_puffs(cam, body.global_position, alpha)
			_tremor_draw(cam, alpha)



func _hpx(cam: Camera3D, pos: Vector3) -> float:
	return absf(cam.unproject_position(pos).y - cam.unproject_position(pos + Vector3(0, h, 0)).y)


func _sheet(tex: Texture2D, frame_px: float, frame: int, centre: Vector2, size: float, col: = Color.WHITE) -> void :
	draw_texture_rect_region(tex, Rect2(centre - Vector2(size * 0.5, size * 0.85), Vector2.ONE * size), 
		Rect2(float(frame) * frame_px, 0.0, frame_px, frame_px), col)





func _ensure_ground() -> void :
	if is_instance_valid(_g):
		return
	_g = Node3D.new()
	var vfx: = get_node_or_null("/root/Vfx")
	var r: Node = vfx.root() if vfx != null else null
	(r if r != null else get_tree().current_scene).add_child(_g)
	_crack_mat = StandardMaterial3D.new()
	_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_crack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crack_mat.albedo_color = Color(0.125, 0.094, 0.07, 0.85)


func _ground_sprite(tex: Texture2D, hframes: int, frame: int, size_m: float, parent: Node3D, at: Vector3) -> Sprite3D:
	var sp: = Sprite3D.new()
	sp.texture = tex
	sp.hframes = hframes
	sp.frame = frame
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.transparent = true
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.pixel_size = size_m / float(tex.get_width() / hframes)
	parent.add_child(sp)
	sp.position = at + Vector3(0, size_m * 0.4, 0)
	return sp


func _make_crater(pos: Vector3, rx: float, seed: int) -> Dictionary:
	_ensure_ground()
	var R: = rx * 1.7 * h
	var root: = Node3D.new()
	_g.add_child(root)
	root.global_position = Vector3(pos.x, pos.y + 0.02, pos.z)
	var vfx: = get_node("/root/Vfx")


	var outer: MeshInstance3D = vfx.disc(R * 1.25, Color(0.24, 0.17, 0.1, 0.7))
	var inner: MeshInstance3D = vfx.disc(R * 0.9, Color(0.36, 0.27, 0.16, 0.65))
	root.add_child(outer)
	root.add_child(inner)
	inner.position.y = 0.012
	var sprites: Array = []
	for i in 11:
		var ang: = (float(i) + _rnd(seed, i)) * TAU / 11.0
		var rr: = R * (0.15 + 1.0 * _rnd(seed, i + 60))
		sprites.append(_ground_sprite(WILD_TEX, 4, (seed + i) % 4, (0.26 + 0.12 * _rnd(seed, i + 80)) * h, root, Vector3(cos(ang), 0.0, sin(ang)) * rr))
	for i in 5:
		var ang2: = (float(i) + 0.4 + _rnd(seed, i + 20)) * TAU / 5.0
		sprites.append(_ground_sprite(ROCK_TEX, 15, (seed * 3 + i * 5) % 15, 0.18 * h, 
			root, Vector3(cos(ang2), 0.0, sin(ang2)) * R * (0.7 + 0.5 * _rnd(seed, i + 40))))
	return {"root": root, "mats": [(outer.mesh as CylinderMesh).material, (inner.mesh as CylinderMesh).material], 
		"base": [0.7, 0.7], "sprites": sprites}



func _ribbon(origin: Vector3, ang: float, len: float, seed: int, width: float) -> MeshInstance3D:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in 8:
		var d: = len * float(i) / 7.0
		var j: = (_rnd(seed, i) - 0.5) * 0.22 * h
		pts.append(origin + Vector3(cos(ang) * d - sin(ang) * j, 0.03, sin(ang) * d + cos(ang) * j))
	for i in 7:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dir: = (b - a)
		dir.y = 0.0
		if dir.length() < 0.0001:
			continue
		var side: = Vector3( - dir.z, 0.0, dir.x).normalized() * width * 0.5
		st.add_vertex(a - side)
		st.add_vertex(a + side)
		st.add_vertex(b + side)
		st.add_vertex(a - side)
		st.add_vertex(b + side)
		st.add_vertex(b - side)
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _crack_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_crack(pos: Vector3, seed: int) -> Dictionary:
	_ensure_ground()
	var side: = 1.0 if _rnd(seed, 1) > 0.5 else -1.0
	var ang: = PI * 0.5 * side + (_rnd(seed, 5) - 0.5) * 0.9
	var mi: = _ribbon(Vector3(pos.x, pos.y, pos.z), ang, (0.25 + 0.25 * _rnd(seed, 9)) * h, seed, 0.05 * h)
	_g.add_child(mi)
	return {"root": mi}


func _make_star(at: Vector3) -> void :
	_ensure_ground()
	_star_node = Node3D.new()
	_g.add_child(_star_node)
	_star_node.global_position = at
	for i in 9:
		var ang: = float(i) / 9.0 * TAU + _rnd(i, 1)
		_star_node.add_child(_ribbon(Vector3.ZERO, ang, (0.55 + 0.55 * (0.6 + 0.4 * _rnd(i, 4))) * h, i + 11, 0.055 * h))




func _sync_ground() -> void :
	if not is_instance_valid(_g):
		return
	var alpha: = 1.0 if _wall < LIFE - FADE else clampf((LIFE - _wall) / FADE, 0.0, 1.0)
	var calpha: = alpha * (1.0 - smoothstep(CRACK_LIFE, CRACK_LIFE + CRACK_FADE, _wall))
	if _crack_mat != null:
		_crack_mat.albedo_color.a = 0.85 * calpha
	for m in _marks:
		var n = m.get("n")
		if not (n is Dictionary) or String(m.kind) == "crack":
			continue
		var g: = maxf(float(m.grow), 0.001)
		(n.root as Node3D).scale = Vector3(g, 1.0, g)
		for i in (n.mats as Array).size():
			var mat: StandardMaterial3D = n.mats[i]
			mat.albedo_color.a = float(n.base[i]) * alpha
		for sp in n.sprites:
			(sp as Sprite3D).modulate.a = alpha * g
	if is_instance_valid(_star_node):
		var e: = clampf((_wall - _star_born) / 0.25, 0.0, 1.0)
		e = 1.0 - pow(1.0 - e, 3.0)
		_star_node.scale = Vector3(maxf(e, 0.01), 1.0, maxf(e, 0.01))



func _entry_fx(cam: Camera3D, pos: Vector3, a: float) -> void :
	var p: = cam.unproject_position(pos)
	var hpx: = _hpx(cam, pos)
	if hpx <= 0.0:
		return
	var q: = _entry_t
	if q < 0.5:
		_sheet(DIG_TEX, 56.0, mini(8, int(q * 20.0)), p + Vector2(0, 6), hpx * 1.1, Color(1, 1, 1, 0.9 * a))
	_rocks(cam, p, hpx, q, 8, 1.0, 0.55, a, 3)
	for i in 7:
		var ang: = _hash(i + 7) * TAU
		var e: = q / 0.9
		var c: = p + Vector2(cos(ang) * hpx * 0.5 * clampf(e / 0.55, 0.0, 1.0), sin(ang) * hpx * 0.2 * clampf(e / 0.55, 0.0, 1.0) - hpx * 0.12)
		draw_circle(c, hpx * (0.08 + 0.2 * e), Color(0.63, 0.53, 0.4, 0.5 * (1.0 - e) * a))



func _erupt_fx(cam: Camera3D, a: float) -> void :
	var at: = _erupt_at + _erupt_dir * (0.3 * h)
	var p: = cam.unproject_position(at)
	var hpx: = _hpx(cam, at)
	if hpx <= 0.0:
		return
	var q: = _erupt_t
	_sheet(DIG_TEX, 56.0, mini(8, int(q * 18.0)), p + Vector2(0, 8), hpx * 1.5, Color(1, 1, 1, 0.85 * a))
	_rocks(cam, p, hpx, q, 12, 2.5, 0.75, a, 9)
	for i in 10:
		var ang: = _hash(i + 70) * TAU
		var rr: = (0.35 + 0.9 * _hash(i + 20)) * clampf(q / 0.6, 0.0, 1.0)
		var c: = p + Vector2(cos(ang) * rr * hpx * 1.2, sin(ang) * rr * hpx * 0.45 - hpx * 0.1 - q * hpx * 0.25)
		draw_circle(c, hpx * (0.1 + 0.2 * q), Color(0.65, 0.55, 0.42, 0.55 * clampf(1.0 - q / 1.1, 0.0, 1.0) * a))
	if q < 0.4:
		var e: = 1.0 - pow(1.0 - q / 0.4, 3.0)
		var ring: = _ellipse(p, hpx * (0.25 + 1.5 * e), hpx * (0.25 + 1.5 * e) * 0.46)
		ring.append(ring[0])
		draw_polyline(ring, Color(0.93, 0.86, 0.73, 0.8 * (1.0 - q / 0.4) * a), maxf(2.0, hpx / 26.0), true)



func _rocks(cam: Camera3D, p: Vector2, hpx: float, t: float, n: int, up: float, life: float, a: float, salt: int) -> void :
	if t >= life:
		return
	for i in n:
		var ang: = _hash(i * 3 + salt) * TAU
		var sp: = 0.7 + _hash(i * 3 + salt + 1) * 0.9
		var v: = up * (0.6 + 0.4 * _hash(i * 3 + salt + 2))
		var hy: = maxf(0.0, v * t - 4.9 * t * t) * 1.3
		var c: = p + Vector2(cos(ang) * sp * t * 1.1 * hpx, sin(ang) * sp * t * 0.35 * hpx - hy * hpx)
		_sheet(ROCK_TEX, 16.0, (int(t * 20.0) + i * 7) % 15, c, hpx * 0.3, Color(1, 1, 1, 1.0 - t / life) * Color(1, 1, 1, a))



func _ridge_puffs(cam: Camera3D, pos: Vector3, a: float) -> void :
	var p: = cam.unproject_position(pos)
	var hpx: = _hpx(cam, pos)
	if hpx <= 0.0:
		return
	for i in 8:
		var b: = fposmod(_wall * 5.0 + float(i) / 8.0, 1.0)
		var side: = 1.0 if i % 2 == 0 else -1.0
		var c: = p + Vector2(hpx * (0.15 + 0.5 * b), side * hpx * 0.05 * b - sin(b * PI) * hpx * 0.5)
		draw_circle(c, hpx * 0.05, Color(0.5, 0.4, 0.28, (1.0 - b) * 0.9 * a))



func _mound(cam: Camera3D, pos: Vector3, hh: float, rx: float, ry: float, seed: int, a: float) -> void :
	if a <= 0.0:
		return
	var p: = cam.unproject_position(pos)
	var up: = cam.unproject_position(pos + Vector3(0, hh, 0))
	var hpx: = absf(p.y - up.y)
	if hpx <= 0.0:
		return
	var right: = Vector3(cam.global_transform.basis.x.x, 0.0, cam.global_transform.basis.x.z)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	var rpx: = p.distance_to(cam.unproject_position(pos + right.normalized() * (rx * hh)))
	var rypx: = ry * hpx
	if rpx < 0.5 or rypx < 0.5:
		return
	draw_colored_polygon(_ellipse(p + Vector2(0, 1), rpx * 1.05, rypx * 0.3), Color(0.16, 0.12, 0.06, 0.62 * a))
	draw_colored_polygon(_dome(p, rpx, rypx), Color(0.541, 0.416, 0.227, a))
	draw_colored_polygon(_dome(p + Vector2( - rpx * 0.18, 0), rpx * 0.62, rypx * 0.68), Color(0.659, 0.518, 0.29, a))
	var s: = maxf(rpx / 9.0, 1.0)
	for i in 4:
		var cx: = p.x - rpx * 0.5 + _rnd(seed, i) * rpx
		var cy: = p.y - rypx * (0.2 + 0.6 * _rnd(seed, i + 9))
		draw_circle(Vector2(cx, cy), s * 0.8, Color(0.788, 0.647, 0.4, a))



func _tremor_draw(cam: Camera3D, a: float) -> void :
	if not is_instance_valid(foe):
		return
	var p: = cam.unproject_position(foe.global_position)
	var hpx: = absf(p.y - cam.unproject_position(foe.global_position + Vector3(0, foe.look_height(), 0)).y)
	if hpx <= 0.0:
		return
	var q: = clampf(float(combat.dash_progress()), 0.0, 1.0)
	var e: = 1.0 - pow(1.0 - q, 3.0)
	var col: = Color(0.878, 0.812, 0.627, a)
	var w: = maxf(hpx / 24.0, 2.0)
	for i in 7:
		var ang: = i * TAU / 7.0 + 0.3
		var ln: = hpx * (0.2 + 0.6 * e) * (0.6 + 0.4 * _rnd(i, 3))
		draw_line(p + Vector2(0, 2), p + Vector2(cos(ang) * ln, 2 + sin(ang) * ln * 0.28), col, w, true)


	var ring: = _ellipse(p + Vector2(sin(_wall * 60.0) * 2.0, 2), 
		hpx * 0.25 + hpx * 0.5 * e, hpx * 0.08 + hpx * 0.12 * e)
	ring.append(ring[0])
	draw_polyline(ring, Color(0.847, 0.8, 0.671, 0.55 * a), w, true)



static func _hash(i: int) -> float:
	var k: = sin(float(i) * 127.1 + 311.7) * 43758.5453
	return k - floor(k)


func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for i in 24:
		var ang: = TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts


func _dome(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	for i in 17:
		var ang: = PI * float(i) / 16.0
		pts.append(c + Vector2(cos(ang) * rx, - sin(ang) * ry))
	return pts


static func _rnd(seed: int, i: int) -> float:
	return absf(fmod(sin(float(seed) * 12.9898 + float(i) * 78.233) * 43758.5453, 1.0))
