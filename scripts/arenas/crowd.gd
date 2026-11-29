extends Node3D










const DIR: = "res://assets/sprites/hd2d/"
const PIXEL_SIZE: = 0.05
const BASE_SCALE: = 1.15
const BOB_AMPLITUDE: = 0.035
const BOB_SPEED: = 1.9

static var _sheets: PackedStringArray = []

var _members: Array = []
var _t: = 0.0



static func sheets() -> PackedStringArray:
	if not _sheets.is_empty():
		return _sheets
	var out: = PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".png") or f.contains("Running"):
			continue
		out.append(DIR + f)
	out.sort()
	_sheets = out
	return _sheets




static func build(parent: Node3D, rect: Rect2, rows: int, per_row: int, rng_seed: = 7) -> Node3D:
	var node: = Node3D.new()
	node.name = "Crowd"
	node.set_script(load("res://scripts/arenas/crowd.gd"))
	node.set("_rows", rows)
	node.set("_per_row", per_row)
	node.set("_rect", rect)
	node.set("_seed", rng_seed)
	parent.add_child(node)
	node.build_now()
	return node


var _rows: = 3
var _per_row: = 40
var _rect: = Rect2(-8.4, -6.4, 16.8, 12.8)
var _seed: = 7


var _skip_south: = true


func build_now() -> void :
	var pool: = sheets()
	if pool.is_empty():
		push_warning("[crowd] no hd2d sheets found in %s" % DIR)
		return
	var rng: = RandomNumberGenerator.new()
	rng.seed = _seed
	var c: = _rect.get_center()
	for row in _rows:
		var inset: = float(row) * 0.85
		var hw: = maxf(_rect.size.x * 0.5 - inset, 1.0)
		var hh: = maxf(_rect.size.y * 0.5 - inset, 1.0)
		var y: = 0.55 + float(row) * 0.55
		for i in _per_row:
			var t: = (float(i) + rng.randf_range(-0.3, 0.3)) / float(_per_row)
			var p: = _perimeter(Vector2(c.x, c.y), hw, hh, t)
			if _skip_south and p.y > c.y + hh * 0.45 and absf(p.x - c.x) < hw * 0.78:
				continue
			_add_standee(pool[rng.randi() % pool.size()], Vector3(p.x, y, p.y), 
				1.0 + rng.randf_range(-0.08, 0.08))



static func _perimeter(center: Vector2, hw: float, hh: float, t: float) -> Vector2:
	var per: = 4.0 * (hw + hh)
	var d: = fposmod(t, 1.0) * per
	if d < hw * 2.0:
		return center + Vector2( - hw + d, - hh)
	d -= hw * 2.0
	if d < hh * 2.0:
		return center + Vector2(hw, - hh + d)
	d -= hh * 2.0
	if d < hw * 2.0:
		return center + Vector2(hw - d, hh)
	d -= hw * 2.0
	return center + Vector2( - hw, hh - minf(d, hh * 2.0))


func _add_standee(sheet: String, pos: Vector3, scale: float) -> void :
	var s: = Sprite3D.new()
	s.texture = load(sheet)
	s.hframes = 3
	s.vframes = 4
	s.frame = 0
	s.pixel_size = PIXEL_SIZE
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.no_depth_test = false
	s.scale = Vector3.ONE * (BASE_SCALE * scale)
	s.position = pos
	add_child(s)
	s.set_meta("bob_phase", pos.x * 0.7 + pos.z * 1.3)
	_members.append(s)


func _process(delta: float) -> void :
	_t += delta * BOB_SPEED
	for s in _members:
		if is_instance_valid(s):
			s.position.y = _base_y(s) + sin(_t + float(s.get_meta("bob_phase", 0.0))) * BOB_AMPLITUDE


func _base_y(s: Sprite3D) -> float:
	if not s.has_meta("base_y"):
		s.set_meta("base_y", s.position.y)
	return float(s.get_meta("base_y"))
