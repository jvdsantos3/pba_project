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

# Each flyer uses the PMD animation that actually beats its wings, played slower than in battle
# ("rate" < 1). PMD row 2 faces right and row 6 faces left; a flyer moves the way it faces.
# "glide" is for a species whose sheets hold no wing beat at all (Charizard has a single gliding
# frame): it soars on that frame, tilting more with the bob instead of flapping.
const FLYERS := [
	{"sp": "moltres", "anim": "Walk", "rate": 0.8, "rare": true},
	{"sp": "articuno", "anim": "Walk", "rate": 0.8, "rare": true},
	{"sp": "zapdos", "anim": "Walk", "rate": 0.6, "rare": true},
	{"sp": "charizard", "anim": "Charge", "glide": true},
	{"sp": "pidgeot", "anim": "Fly", "rate": 0.35},
	{"sp": "pidgeotto", "anim": "Fly", "rate": 0.35},
	{"sp": "aerodactyl", "anim": "Idle", "rate": 1.0},
	{"sp": "fearow", "anim": "Walk", "rate": 0.6},
	{"sp": "golbat", "anim": "Walk", "rate": 0.8},
	{"sp": "spearow", "anim": "Hover", "rate": 0.5},
]

# depth tiers: pixel scale, speed range (px/s), colour fade towards the haze, height band (min y, max y)
const TIERS := [
	{"scale": 2, "speed": Vector2(22, 36), "haze": 0.55, "band": Vector2(40, 330)},
	{"scale": 3, "speed": Vector2(40, 62), "haze": 0.3, "band": Vector2(60, 420)},
	{"scale": 4, "speed": Vector2(66, 92), "haze": 0.0, "band": Vector2(50, 400)},
]
const HAZE := Color(0.93, 0.59, 0.59)
# Rare flyers (the legendary birds and Dragonite) are a special sighting: never at the start, at most
# one on screen, a long pause between sightings, and each one shows up once before any repeats.
const RARE_FIRST := 12.0
const RARE_PAUSE := Vector2(40.0, 70.0)

# The hero show: every HERO_EVERY seconds Dragonite rises from below the clouds to the spot on the
# right (where the old title's Charizard stood), faces the player, spins, strikes a pose and flies
# off the top. Phases run in order: seconds, animation, PMD row (0 front, 4 back), playback rate,
# loop, start and end offset from HERO_SPOT, easing ("out" decelerates, "in" accelerates), bob.
const HERO_SP := "dragonite"
const HERO_SCALE := 6
const HERO_SPOT := Vector2(1092, 322)
const HERO_EVERY := 15.0
const HERO_FIRST := 3.0
const HERO_PHASES := [
	{"secs": 1.8, "anim": "Fly", "row": 0, "rate": 0.8, "loop": true, "from": Vector2(0, 520), "to": Vector2.ZERO, "ease": "out"},
	{"secs": 1.4, "anim": "Fly", "row": 0, "rate": 0.8, "loop": true, "bob": true},
	{"secs": 0.9, "anim": "Rotate", "row": 0, "rate": 0.33, "loop": false},
	{"secs": 1.2, "anim": "Emit", "row": 0, "rate": 0.4, "loop": false},
	{"secs": 0.6, "anim": "Fly", "row": 0, "rate": 0.8, "loop": true, "bob": true},
	{"secs": 1.4, "anim": "Fly", "row": 4, "rate": 1.0, "loop": true, "from": Vector2.ZERO, "to": Vector2(0, -560), "ease": "in"},
]

var _flyer_layers: Array[Control] = []
var _cloud_strips: Array = []          # [[TextureRect, TextureRect, speed], ...]
var _flyers: Array = []                # active Flyer dictionaries
var _rare_wait := RARE_FIRST           # seconds until a rare flyer may appear
var _rare_seen := {}                   # rare species already shown in the current round
var _last_rare := ""                   # never the same rare twice in a row, even across rounds
var _next_spawn := 1.0
var _hero: TextureRect
var _hero_layer: Control
var _hero_atlas: AtlasTexture
var _hero_clock := HERO_EVERY - HERO_FIRST    # the first show starts HERO_FIRST seconds in
var _hero_phase := -1
var _hero_anim := {}                          # current animation: meta, row, seq, secs, loop, i, ft
var _meta_cache := {}
var _tex_cache := {}
var _rng := RandomNumberGenerator.new()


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
		if i == CLOUDS.size() - 1:
			# Dragonite's own layer: above every other flyer, still behind the near clouds it rises from
			_hero_layer = Control.new()
			_hero_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_hero_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_hero_layer)
		_add_texture(DIR + String(CLOUDS[i][0]) + ".png", float(CLOUDS[i][1]))
	_populate()
	_hero_atlas = AtlasTexture.new()
	_hero = TextureRect.new()
	_hero.texture = _hero_atlas
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.visible = false
	_hero_layer.add_child(_hero)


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
	_step_hero(delta)
	_rare_wait -= delta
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
	# one of each species on screen at a time
	var on_screen := {}
	for f in _flyers:
		on_screen[f.sp] = true
	var rare_out := false
	for f in _flyers:
		rare_out = rare_out or bool(f.rare)
	var rare_ok := _rare_wait <= 0.0 and not rare_out and not anywhere
	var free: Array = FLYERS.filter(func(e): return not on_screen.has(e.sp) and not e.get("rare", false))
	var rares: Array = FLYERS.filter(func(e): return e.get("rare", false) and not _rare_seen.has(e.sp) and e.sp != _last_rare)
	if rares.is_empty():
		_rare_seen.clear()
		rares = FLYERS.filter(func(e): return e.get("rare", false) and e.sp != _last_rare)
	var pick: Dictionary
	if rare_ok:
		pick = rares[_rng.randi() % rares.size()]
		_rare_seen[pick.sp] = true
		_last_rare = String(pick.sp)
		_rare_wait = _rng.randf_range(RARE_PAUSE.x, RARE_PAUSE.y)
	elif free.is_empty():
		return
	else:
		pick = free[_rng.randi() % free.size()]
	var row := 2 if _rng.randf() < 0.5 else 6
	var tier_i: int = [0, 0, 1, 1, 1, 2][_rng.randi() % 6]
	var tier: Dictionary = TIERS[tier_i]
	var meta := _meta(String(pick.sp), String(pick.anim))
	if meta.is_empty():
		return
	# the frame loop and how long each frame stays, in seconds
	var seq: Array = []
	var secs: Array = []
	if pick.get("glide", false):
		seq.append(0)
		secs.append(1.0)
	else:
		var rate: float = float(pick.get("rate", 1.0))
		for i in meta.durations.size():
			seq.append(i)
			secs.append(float(meta.durations[i]) / 60.0 / rate)
	var sc: int = tier.scale
	var node := TextureRect.new()
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = Vector2(meta.w, meta.h) * sc
	node.pivot_offset = node.size / 2.0
	var atlas := AtlasTexture.new()
	atlas.atlas = meta.tex
	atlas.region = Rect2(int(seq[0]) * meta.w, row * meta.h, meta.w, meta.h)
	node.texture = atlas
	if float(tier.haze) > 0.0:
		node.self_modulate = Color(1, 1, 1).lerp(HAZE, float(tier.haze))
	var dir := 1 if row == 2 else -1
	var x := at_x if anywhere else (-node.size.x - 20.0 if dir > 0 else VIEW.x + 20.0)
	var y := _rng.randf_range(tier.band.x, tier.band.y)
	for attempt in 10:                       # keep flyers from stacking on top of each other
		if _clear_of_others(x, y):
			break
		y = _rng.randf_range(tier.band.x, tier.band.y)
	node.position = Vector2(x, y)
	_flyer_layers[tier_i].add_child(node)
	_flyers.append({"sp": String(pick.sp), "rare": bool(pick.get("rare", false)), "node": node, "atlas": atlas, "meta": meta, "row": row, "dir": dir, "base_y": y,
			"speed": _rng.randf_range(tier.speed.x, tier.speed.y), "t": _rng.randf() * 3.0,
			"seq": seq, "secs": secs, "i": _rng.randi() % seq.size(), "ft": 0.0,
			"bob": _rng.randf_range(4.0, 10.0) * sc / 3.0, "tilt": 0.10 if pick.get("glide", false) else 0.04})


func _step(f: Dictionary, delta: float) -> void:
	var node: TextureRect = f.node
	f.t += delta
	node.position.x += float(f.dir) * float(f.speed) * delta
	node.position.y = float(f.base_y) + sin(float(f.t) * 1.6) * float(f.bob)
	# nose follows the bob: down while sinking, up while rising
	node.rotation = float(f.dir) * cos(float(f.t) * 1.6) * float(f.tilt)
	f.ft += delta
	var seq: Array = f.seq
	var secs: Array = f.secs
	while float(f.ft) >= float(secs[f.i]):
		f.ft -= float(secs[f.i])
		f.i = (int(f.i) + 1) % seq.size()
	var meta: Dictionary = f.meta
	(f.atlas as AtlasTexture).region = Rect2(int(seq[f.i]) * int(meta.w), int(f.row) * int(meta.h), int(meta.w), int(meta.h))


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


func _step_hero(delta: float) -> void:
	if not is_visible_in_tree():                  # wait for the title to be on screen
		_hero_clock = HERO_EVERY - HERO_FIRST
		_hero.visible = false
		_hero_phase = -1
		return
	_hero_clock += delta
	if _hero_clock >= HERO_EVERY:
		_hero_clock -= HERO_EVERY
	# which phase are we in, and how far through it
	var t := _hero_clock
	var phase := -1
	for i in HERO_PHASES.size():
		var secs: float = float(HERO_PHASES[i].secs)
		if t < secs:
			phase = i
			break
		t -= secs
	if phase < 0:
		_hero.visible = false
		_hero_phase = -1
		return
	var p: Dictionary = HERO_PHASES[phase]
	if phase != _hero_phase:
		_hero_phase = phase
		_set_hero_anim(String(p.anim), int(p.row), float(p.rate), bool(p.loop))
	_advance_hero_anim(delta)
	var k: float = clampf(t / float(p.secs), 0.0, 1.0)
	var offset := Vector2.ZERO
	if p.has("from"):
		var e := k
		if String(p.get("ease", "")) == "out":
			e = 1.0 - pow(1.0 - k, 3.0)
		elif String(p.get("ease", "")) == "in":
			e = k * k
		offset = (p.from as Vector2).lerp(p.to, e)
	if p.get("bob", false):
		offset.y += sin(_hero_clock * 2.4) * 8.0
	_hero.visible = true
	_hero.position = (HERO_SPOT + offset - _hero.size / 2.0).round()


func _set_hero_anim(anim: String, row: int, rate: float, loop: bool) -> void:
	var meta := _meta(HERO_SP, anim)
	if meta.is_empty():
		return
	var secs: Array = []
	for d in meta.durations:
		secs.append(float(d) / 60.0 / rate)
	_hero_anim = {"meta": meta, "row": row, "secs": secs, "loop": loop, "i": 0, "ft": 0.0}
	_hero_atlas.atlas = meta.tex
	_hero.size = Vector2(meta.w, meta.h) * HERO_SCALE
	_show_hero_frame()


func _advance_hero_anim(delta: float) -> void:
	if _hero_anim.is_empty():
		return
	var secs: Array = _hero_anim.secs
	_hero_anim.ft += delta
	while float(_hero_anim.ft) >= float(secs[_hero_anim.i]):
		if int(_hero_anim.i) == secs.size() - 1 and not bool(_hero_anim.loop):
			_hero_anim.ft = 0.0                    # one-shot animations hold their last frame
			break
		_hero_anim.ft -= float(secs[_hero_anim.i])
		_hero_anim.i = (int(_hero_anim.i) + 1) % secs.size()
	_show_hero_frame()


func _show_hero_frame() -> void:
	var meta: Dictionary = _hero_anim.meta
	_hero_atlas.region = Rect2(int(_hero_anim.i) * int(meta.w), int(_hero_anim.row) * int(meta.h), int(meta.w), int(meta.h))
