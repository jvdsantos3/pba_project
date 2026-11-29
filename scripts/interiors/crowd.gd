extends Node3D





const SHEET_DIR: = "res://assets/sprites/hd2d/"
const FRAMES_H: = 3
const FRAMES_V: = 4
const PIXEL_SIZE: = 0.05

@export var animate: = true
@export var seed: = 20240607



@export var seats: = PackedVector3Array()
@export var seat_rows: = PackedInt32Array()


@export_range(0.0, 1.0) var fill: = 1.0

var _order: = PackedInt32Array()

var _sprites: Array[Sprite3D] = []
var _base_y: = PackedFloat32Array()
var _tex_cache: = {}
var _t: = 0.0


func _ready() -> void :
	_build()



func set_fill(f: float) -> void :
	fill = clampf(f, 0.0, 1.0)
	var shown: = int(round(fill * _order.size()))
	for k in _order.size():
		if _order[k] < _sprites.size():
			_sprites[_order[k]].visible = k < shown


func _process(delta: float) -> void :
	if not animate or _sprites.is_empty():
		return
	_t += delta
	for i in _sprites.size():
		_sprites[i].position.y = _base_y[i] + sin(_t * 2.0 + float(i) * 0.7) * 0.03


func _build() -> void :
	var sheets: = _sheets()
	if sheets.is_empty():
		return
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	var i: = 0
	for p in seats:
		_spawn(_tex(sheets[rng.randi() % sheets.size()]), p, seat_rows[i] if i < seat_rows.size() else 0, rng, i)
		i += 1
	if not seats.is_empty():
		var idx: = range(seats.size())
		for k in range(idx.size() - 1, 0, -1):
			var j: = rng.randi_range(0, k)
			var tmp: int = idx[k]
			idx[k] = idx[j]
			idx[j] = tmp
		_order = PackedInt32Array(idx)
		set_fill(fill)
	for band in ([] if not seats.is_empty() else _bands()):
		for n in band["count"]:
			var pos: Vector3 = band["start"] + band["step"] * float(n)
			_spawn(_tex(sheets[rng.randi() % sheets.size()]), pos, band["row"], rng, i)
			i += 1






func _bands() -> Array:
	var out: = []

	for s in [[-7.0, 0.35, -6.07], [-7.0, 0.7, -6.4], [-7.0, 1.05, -6.73]]:
		out.append({"count": 8, "start": Vector3(s[0], s[1], s[2]), 
			"step": Vector3(2.0, 0, 0), "row": 0})

	for s in [[-8.07, 0.35], [-8.4, 0.7], [-8.73, 1.05]]:
		out.append({"count": 6, "start": Vector3(s[0], s[1], -4.0), 
			"step": Vector3(0, 0, 1.6), "row": 2})
	for s in [[8.07, 0.35], [8.4, 0.7], [8.73, 1.05]]:
		out.append({"count": 6, "start": Vector3(s[0], s[1], -4.0), 
			"step": Vector3(0, 0, 1.6), "row": 1})

	out.append({"count": 6, "start": Vector3(-8.2, 0.0, 6.05), 
		"step": Vector3(0.55, 0, 0.12), "row": 3})
	out.append({"count": 6, "start": Vector3(8.2, 0.0, 6.05), 
		"step": Vector3(-0.55, 0, 0.12), "row": 3})
	return out


func _spawn(tex: Texture2D, pos: Vector3, row: int, rng: RandomNumberGenerator, i: int) -> void :
	var s: = Sprite3D.new()
	s.name = "Standee%03d" % i
	s.texture = tex
	s.hframes = FRAMES_H
	s.vframes = FRAMES_V
	s.frame = row * FRAMES_H
	s.pixel_size = PIXEL_SIZE
	s.offset = Vector2(0, 16)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.position = pos
	s.scale = Vector3.ONE * rng.randf_range(0.92, 1.08)
	add_child(s)
	_sprites.append(s)
	_base_y.append(pos.y)


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]


const EXCLUDE: = ["fishing", "bike", "biker", "cyclist", "rocket", "galactic", "grunt", "executive", "boss", "_hop", "_stop", "_run", "_heal", "_save"]


static func _excluded(f: String) -> bool:
	var l: = f.to_lower()
	for w in EXCLUDE:
		if l.contains(w):
			return true
	return false




static func _tall(path: String) -> bool:
	var tex: = load(path) as Texture2D
	if tex == null:
		return true
	var img: = tex.get_image()
	if img == null:
		return false
	if img.is_compressed():
		img.decompress()
	var r: = img.get_region(Rect2i(0, 0, 32, 32)).get_used_rect()
	return r.size.y > 25


func _sheets() -> PackedStringArray:
	var out: = PackedStringArray()
	var dir: = DirAccess.open(SHEET_DIR)
	if dir == null:
		push_warning("Crowd: cannot open %s" % SHEET_DIR)
		return out
	for f in dir.get_files():

		if f.begins_with("NPC_") and f.ends_with(".png") and not _excluded(f) and not _tall(SHEET_DIR + f):
			out.append(SHEET_DIR + f)
	out.sort()
	return out
