extends Control
# Animated sunset background of the title screen: a sky, three parallax cloud layers and flying
# Pokemon that drift across behind them. Art: res://assets/title/ (made by art/title_bg.py);
# the flyers use the game's own PMD sprite sheets.

const DIR := "res://assets/title/"
const PMD := "res://assets/pokemon/%s/pmd/"
const VIEW := Vector2(1280, 720)
const MAX_FLYERS := 8

# cloud layers from far to near: name, scroll speed in px/s
const CLOUDS := [["clouds_far", 5.0], ["clouds_mid", 12.0], ["clouds_near", 24.0]]

# species, animation, row. PMD row 2 faces right and row 6 faces left, so each flyer simply moves the way it faces.
const FLYERS := [
	["moltres", "Hover", 2], ["moltres", "Hover", 6], ["articuno", "Charge", 2], ["articuno", "Charge", 6],
	["zapdos", "Charge", 2], ["zapdos", "Charge", 6], ["dragonite", "Special0", 2], ["dragonite", "Special0", 6],
	["charizard", "Charge", 2], ["charizard", "Charge", 6], ["pidgeot", "Charge", 2], ["pidgeot", "Charge", 6],
	["aerodactyl", "Hover", 2], ["aerodactyl", "Hover", 6], ["fearow", "Hover", 2], ["fearow", "Hover", 6],
	["dragonair", "Charge", 2], ["dragonair", "Charge", 6], ["pidgeotto", "Fly", 2], ["pidgeotto", "Fly", 6],
	["golbat", "Hover", 2], ["golbat", "Hover", 6], ["spearow", "Hover", 2], ["spearow", "Hover", 6],
]

# depth tiers: pixel scale, speed range (px/s), colour fade towards the haze, height band (min y, max y)
const TIERS := [
	{"scale": 2, "speed": Vector2(22, 36), "haze": 0.55, "band": Vector2(40, 330)},
	{"scale": 3, "speed": Vector2(40, 62), "haze": 0.3, "band": Vector2(60, 420)},
	{"scale": 4, "speed": Vector2(66, 92), "haze": 0.0, "band": Vector2(50, 400)},
]
const HAZE := Color(0.93, 0.59, 0.59)

var _flyer_layers: Array[Control] = []
var _cloud_strips: Array = []          # [[TextureRect, TextureRect, speed], ...]
var _flyers: Array = []                # active Flyer dictionaries
var _next_spawn := 1.0
var _meta_cache := {}
var _tex_cache := {}
var _rng := RandomNumberGenerator.new()
var _last := ""


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_add_texture(DIR + "sky.png", 0.0)
	for i in CLOUDS.size():
		var layer := Control.new()                 # flyers of this depth sit behind this cloud layer
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
		_flyer_layers.append(layer)
		_add_texture(DIR + String(CLOUDS[i][0]) + ".png", float(CLOUDS[i][1]))
	_populate()


func _add_texture(path: String, speed: float) -> void:
	var tex := load(path) as Texture2D
	var a := _strip(tex)
	if speed <= 0.0:
		return
	var b := _strip(tex)
	b.position.x = VIEW.x
	_cloud_strips.append([a, b, speed])


func _strip(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = VIEW
	add_child(r)
	return r


func _process(delta: float) -> void:
	for s in _cloud_strips:
		var a: TextureRect = s[0]
		var b: TextureRect = s[1]
		var dx := float(s[2]) * delta
		a.position.x -= dx
		b.position.x -= dx
		if a.position.x <= -VIEW.x:
			a.position.x += VIEW.x * 2.0
		if b.position.x <= -VIEW.x:
			b.position.x += VIEW.x * 2.0
	_next_spawn -= delta
	if _next_spawn <= 0.0 and _flyers.size() < MAX_FLYERS:
		_spawn(false)
		_next_spawn = _rng.randf_range(2.2, 5.0)
	for i in range(_flyers.size() - 1, -1, -1):
		var f: Dictionary = _flyers[i]
		_step(f, delta)
		var node: TextureRect = f.node
		if (f.dir > 0 and node.position.x > VIEW.x + 40.0) or (f.dir < 0 and node.position.x < -node.size.x - 40.0):
			node.queue_free()
			_flyers.remove_at(i)


func _populate() -> void:
	# a few flyers already in the air, spread across the width so they do not start in a clump
	var n := 5
	for i in n:
		_spawn(true, (i + _rng.randf_range(0.2, 0.8)) * VIEW.x / n)


func _clear_of_others(x: float, y: float) -> bool:
	for f in _flyers:
		var node: TextureRect = f.node
		if absf(float(f.base_y) - y) < 80.0 and absf(node.position.x - x) < 320.0:
			return false
	return true


func _spawn(anywhere: bool, at_x: float = -1.0) -> void:
	var pick: Array = FLYERS[_rng.randi() % FLYERS.size()]
	while String(pick[0]) == _last:
		pick = FLYERS[_rng.randi() % FLYERS.size()]
	_last = String(pick[0])
	var tier_i: int = [0, 0, 1, 1, 1, 2][_rng.randi() % 6]
	var tier: Dictionary = TIERS[tier_i]
	var meta := _meta(String(pick[0]), String(pick[1]))
	if meta.is_empty():
		return
	var sc: int = tier.scale
	var node := TextureRect.new()
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = Vector2(meta.w, meta.h) * sc
	var atlas := AtlasTexture.new()
	atlas.atlas = meta.tex
	atlas.region = Rect2(0, int(pick[2]) * meta.h, meta.w, meta.h)
	node.texture = atlas
	if float(tier.haze) > 0.0:
		node.self_modulate = Color(1, 1, 1).lerp(HAZE, float(tier.haze))
	var dir := 1 if int(pick[2]) == 2 else -1
	var x := at_x if anywhere else (-node.size.x - 20.0 if dir > 0 else VIEW.x + 20.0)
	var y := _rng.randf_range(tier.band.x, tier.band.y)
	for attempt in 10:                       # keep flyers from stacking on top of each other
		if _clear_of_others(x, y):
			break
		y = _rng.randf_range(tier.band.x, tier.band.y)
	node.position = Vector2(x, y)
	_flyer_layers[tier_i].add_child(node)
	_flyers.append({"node": node, "atlas": atlas, "meta": meta, "row": int(pick[2]), "dir": dir, "base_y": y,
			"speed": _rng.randf_range(tier.speed.x, tier.speed.y), "t": _rng.randf() * 3.0, "frame": 0, "ft": 0.0,
			"bob": _rng.randf_range(4.0, 10.0) * sc / 3.0})


func _step(f: Dictionary, delta: float) -> void:
	var node: TextureRect = f.node
	f.t += delta
	node.position.x += float(f.dir) * float(f.speed) * delta
	node.position.y = float(f.base_y) + sin(float(f.t) * 1.6) * float(f.bob)
	f.ft += delta
	var meta: Dictionary = f.meta
	var secs: float = float(meta.durations[f.frame]) / 60.0
	while f.ft >= secs:
		f.ft -= secs
		f.frame = (int(f.frame) + 1) % int(meta.durations.size())
		secs = float(meta.durations[f.frame]) / 60.0
	(f.atlas as AtlasTexture).region = Rect2(int(f.frame) * int(meta.w), int(f.row) * int(meta.h), int(meta.w), int(meta.h))


func _meta(species: String, anim: String) -> Dictionary:
	var key := species + "/" + anim
	if _meta_cache.has(key):
		return _meta_cache[key]
	var out := {}
	var base := PMD % species
	var path := base + "anims.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has(anim):
			var a: Dictionary = parsed[anim]
			var tex_path := base + String(a.file)
			if ResourceLoader.exists(tex_path):
				out = {"tex": load(tex_path), "w": int(a.w), "h": int(a.h), "durations": a.durations}
	_meta_cache[key] = out
	return out
