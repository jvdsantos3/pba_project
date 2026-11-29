extends RefCounted






























const AsyncAssets: = preload("res://scripts/async_assets.gd")
const Dex: = preload("res://scripts/dex.gd")
const SpriteOutlines: = preload("res://scripts/sprite_outlines.gd")
const SpriteLook: = preload("res://scripts/sprite_look.gd")
const ROOT: = "res://assets/pokemon/"
const PMD_ANIMS: = "res://data/pmd_anims.json"
const DEFAULT_ROWS: = {"down": 0, "left": 1, "right": 2, "up": 3}
const PLACEHOLDER_PIXEL: = 0.05

static var _cache: = {}
static var _preparing: = {}


const CORE_ANIMS: = ["Idle", "Walk", "Sleep", "Hop", "Fly", "Hover"]
static var _full_loading: = {}






static func trim(keep: Dictionary) -> int:
	_owners.clear()
	var dropped: = 0
	for k in _cache.keys():
		if not keep.has(k) and not _preparing.has(k):
			_cache.erase(k)
			dropped += 1
	return dropped





static var _owners: = {}


static func claim(owner: String, species: Array) -> void :
	for name in species:
		var k: = _key(String(name), false)
		if not _owners.has(k):
			_owners[k] = {}
		_owners[k][owner] = true


static func release(owner: String, keep: Dictionary) -> int:
	var dropped: = 0
	for k in _owners.keys():
		var by: Dictionary = _owners[k]
		if not by.erase(owner):
			continue
		if by.is_empty():
			_owners.erase(k)
			if not keep.has(k) and not _preparing.has(k) and _cache.erase(k):
				dropped += 1
	return dropped



static func party_keys(party: Array) -> Dictionary:
	var keep: = {}
	for mon in party:
		keep[_key(String(mon.species), bool(mon.shiny))] = true
	return keep



static func _key(species: String, shiny: bool) -> String:
	return species + ("|shiny" if shiny else "")


static func slug(species: String) -> String:
	return species.to_lower().replace(" ", "_").replace(".", "").replace("'", "")




static func prepare_species(species: String, shiny: = false) -> Dictionary:
	if _cache.has(_key(species, shiny)):
		return _cache[_key(species, shiny)]
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null or not OS.has_feature("threads"):
		return spec(species, shiny)
	while _preparing.has(_key(species, shiny)):
		await tree.process_frame
	if _cache.has(_key(species, shiny)):
		return _cache[_key(species, shiny)]
	_preparing[_key(species, shiny)] = true
	var paths: = _texture_paths(species, shiny)
	var requested: Array[String] = []
	for path: String in paths:
		if ResourceLoader.load_threaded_request(path) == OK:
			requested.append(path)
	var kept: Array[Resource] = []
	var budget: = Time.get_ticks_usec()
	for path in requested:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			kept.append(ResourceLoader.load_threaded_get(path))
		if Time.get_ticks_usec() - budget > 4000:
			await tree.process_frame
			budget = Time.get_ticks_usec()
	var result: = spec(species, shiny)
	_preparing.erase(_key(species, shiny))
	return result


static func _texture_paths(species: String, shiny: = false) -> Array[String]:
	var dir: = ROOT + slug(species) + "/"
	var paths: Array[String] = []
	for file in ["overworld.png", "icon.png", "front_still.png", "party_icon.png"]:
		if ResourceLoader.exists(dir + file):
			paths.append(dir + file)
	if shiny:
		for file in ["icon_shiny.png", "front_still_shiny.png", "party_icon_shiny.png"]:
			if ResourceLoader.exists(dir + file):
				paths.append(dir + file)
	if not ResourceLoader.exists(dir + "overworld.png"):
		paths.append(String(Dex.species(species).get("sprite", "res://assets/sprites/critter_green.png")))
	var folders: Array[String] = ["pmd"]
	if shiny:
		folders = ["pmd_shiny", "pmd"]
	for folder: String in folders:
		var manifest: String = dir + folder + "/anims.json"
		if not FileAccess.file_exists(manifest):
			continue
		var raw = JSON.parse_string(FileAccess.get_file_as_string(manifest))
		if raw is Dictionary:
			for name in raw:
				if not name in CORE_ANIMS:
					continue
				var path: String = dir + folder + "/" + String(raw[name].file)
				if not paths.has(path) and ResourceLoader.exists(path):
					paths.append(path)
		break
	return paths



static func spec(species: String, shiny: = false) -> Dictionary:
	if _cache.has(_key(species, shiny)):
		return _cache[_key(species, shiny)]
	var sp: = Dex.species(species)
	var dir: = ROOT + slug(species) + "/"
	var s: = {}
	if ResourceLoader.exists(dir + "overworld.png"):
		var tex: Texture2D = load(dir + "overworld.png")
		var cfg: = {}
		if FileAccess.file_exists(dir + "sprite.json"):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(dir + "sprite.json"))
			if parsed is Dictionary:
				cfg = parsed
		var w: = tex.get_width()
		var h: = tex.get_height()
		var hf: = int(cfg.get("hframes", 0))
		var vf: = int(cfg.get("vframes", 0))
		if hf <= 0 or vf <= 0:
			if h == w * 2:
				hf = 2
				vf = 4
			else:
				hf = 1
				vf = 1
		var fh: = float(h) / vf
		var height_m: = float(cfg.get("height_m", sp.get("height_m", 1.4)))
		s = {"texture": tex, "hframes": hf, "vframes": vf, "rows": cfg.get("rows", DEFAULT_ROWS), 
			"frames_per_row": hf, "pixel_size": height_m / fh, "offset_y": fh / 2.0, 
			"visible_m": float(cfg.get("visible_m", height_m * 0.6)), 
			"tint": Color.WHITE, "static": hf * vf == 1, "faces": cfg.get("faces", "left"), "real": true}
	else:
		var tex2: Texture2D = load(sp.get("sprite", "res://assets/sprites/critter_green.png"))
		s = {"texture": tex2, "hframes": 2, "vframes": 4, "rows": DEFAULT_ROWS, "frames_per_row": 2, 
			"pixel_size": PLACEHOLDER_PIXEL * float(sp.get("placeholder_scale", 1.0)), "offset_y": 16.0, "static": false, "faces": "left", "real": false, 
			"visible_m": 1.0, "tint": Color(sp.get("placeholder_tint", "#ffffff"))}
	_pack_sprites(s, dir, shiny)
	_pack_pmd(s, (dir + "pmd_shiny/") if shiny and ResourceLoader.exists(dir + "pmd_shiny/anims.json") else (dir + "pmd/"))
	_cache[_key(species, shiny)] = s
	return s





static func _pack_pmd(s: Dictionary, pmd_dir: String) -> void :
	if not ResourceLoader.exists(pmd_dir + "anims.json"):
		return
	var raw = JSON.parse_string(FileAccess.get_file_as_string(pmd_dir + "anims.json"))
	if not raw is Dictionary:
		return
	var pmd: = {}
	for name in raw:
		var a: Dictionary = raw[name]
		var path: = pmd_dir + String(a.file)
		var tex: Texture2D = null
		if name in CORE_ANIMS or ResourceLoader.has_cached(path):
			tex = load(path)
			if tex == null:
				continue
		elif not ResourceLoader.exists(path):
			continue
		var secs: Array = []
		for t in a.durations:
			secs.append(float(t) / 60.0)
		pmd[name] = {"texture": tex, "path": path, "w": int(a.w), "h": int(a.h), "dirs": int(a.dirs), 
			"frames": secs.size(), "durations": secs, "anchor": a.get("anchor", []), 
			"rush": int(a.get("rush", -1)), "hit": int(a.get("hit", -1)), "return": int(a.get("return", -1))}
	if not pmd.has("Idle"):
		return
	s["pmd"] = pmd
	var idle: Dictionary = pmd["Idle"]
	var fh: = int(idle.h)
	var used: = _metric_rect(pmd_dir.trim_prefix(ROOT).get_slice("/", 0), "idle_used")
	if used.size.x <= 0:
		used = (idle.texture as Texture2D).get_image().get_region(Rect2i(0, 0, int(idle.w), fh)).get_used_rect()
	s["texture"] = idle.texture
	s["hframes"] = int(idle.frames)
	s["vframes"] = int(idle.dirs)
	s["frames_per_row"] = int(idle.frames)
	s["static"] = false
	s["pixel_size"] = float(s.get("visible_m", 1.0)) / maxf(float(used.size.y), 1.0)
	s["offset_y"] = float(used.position.y + used.size.y) - fh / 2.0


static var _pmd_data: = {}



static func pmd_anims() -> Dictionary:
	if _pmd_data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PMD_ANIMS))
		_pmd_data = parsed if parsed is Dictionary else {}
	return _pmd_data




static func resolve_chain(species: String, chain: Array, shiny: = false) -> String:
	var pmd: Dictionary = spec(species, shiny).get("pmd", {})
	for name in chain:
		if pmd.has(name):
			if pmd[name].texture != null:
				return String(name)
			want_full(species, shiny)
	return ""



static func is_full(species: String, shiny: = false) -> bool:
	for a in spec(species, shiny).get("pmd", {}).values():
		if a.texture == null:
			return false
	return true



static func want_full(species: String, shiny: = false) -> void :
	if not _full_loading.has(_key(species, shiny)) and not is_full(species, shiny):
		load_full(species, shiny)





static func load_full(species: String, shiny: = false) -> void :
	var k: = _key(species, shiny)
	var tree: = Engine.get_main_loop() as SceneTree
	while _full_loading.has(k) and tree != null:
		await tree.process_frame
	var missing: Array[String] = []
	for a in spec(species, shiny).get("pmd", {}).values():
		if a.texture == null and not missing.has(String(a.path)):
			missing.append(String(a.path))
	if missing.is_empty():
		return
	if tree == null or not OS.has_feature("threads"):
		full_now(species, shiny)
		return
	_full_loading[k] = true
	for path in missing:
		ResourceLoader.load_threaded_request(path)
	var got: = {}
	for path in missing:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			got[path] = ResourceLoader.load_threaded_get(path)

	for a in spec(species, shiny).get("pmd", {}).values():
		if a.texture == null and got.has(String(a.path)):
			a.texture = got[String(a.path)]
	_full_loading.erase(k)



static func full_now(species: String, shiny: = false) -> Dictionary:
	var pmd: Dictionary = spec(species, shiny).get("pmd", {})
	for a in pmd.values():
		if a.texture == null:
			a.texture = load(String(a.path))
	return pmd





static func drop_full(keep: Dictionary) -> int:
	var dropped: = 0
	for k in _cache:
		if keep.has(k):
			continue
		for name in _cache[k].get("pmd", {}):
			var a: Dictionary = _cache[k].pmd[name]
			if a.texture != null and not name in CORE_ANIMS:
				a.texture = null
				dropped += 1
	return dropped


static var _footprint_cache: = {}
static var _metrics: = {}
const METRICS: = "res://data/sprite_metrics.json"




static func _metric_rect(slug_id: String, key: String) -> Rect2i:
	if _metrics.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(METRICS)) if FileAccess.file_exists(METRICS) else null
		_metrics = parsed if parsed is Dictionary else {"_": {}}
	var m: Dictionary = _metrics.get(slug_id, {})
	var v = m.get(key, null)
	if key == "ui" and v is Dictionary:
		v = v.get("used", null)
	if v is Array and v.size() == 4:
		return Rect2i(int(v[0]), int(v[1]), int(v[2]), int(v[3]))
	return Rect2i()





static func footprint_m(species: String) -> float:
	if _footprint_cache.has(species):
		return _footprint_cache[species]
	var s: = spec(species)
	var w: = 0.0
	if bool(s.get("real", false)):


		var box: = _metric_rect(slug(species), "idle_used" if s.has("pmd") else "ow_used")
		if box.size.x > 0:
			w = float(box.size.x) * float(s.pixel_size)
		else:
			var tex: Texture2D = s.texture
			var fw: = int(tex.get_width() / maxi(1, int(s.hframes)))
			var fh: = int(tex.get_height() / maxi(1, int(s.vframes)))
			var img: = tex.get_image()
			if img != null and fw > 0 and fh > 0:
				w = float(img.get_region(Rect2i(0, 0, fw, fh)).get_used_rect().size.x) * float(s.pixel_size)
	if w <= 0.0:
		w = float(s.get("visible_m", 1.0)) * 0.9
	_footprint_cache[species] = w
	return w







static func _pack_sprites(s: Dictionary, dir: String, shiny: = false) -> void :
	var icon: Texture2D = load(_picked(dir, "icon.png", shiny)) if ResourceLoader.exists(_picked(dir, "icon.png", shiny)) else _frame0(s)
	var party: = _strip(_picked(dir, "party_icon.png", shiny))
	var still: = _picked(dir, "front_still.png", shiny)
	s["dir"] = dir
	s["icon"] = icon
	s["front"] = load(still) if ResourceLoader.exists(still) else _strip(_picked(dir, "front.png", shiny)).get("frame", icon)
	s["party_icon"] = party.get("frame", icon)
	s["party_icon_frames"] = {"texture": party.get("texture", s["party_icon"]), "frames": party.get("frames", 1)}



static func _picked(dir: String, file: String, shiny: bool) -> String:
	if shiny:
		var alt: = dir + file.get_basename() + "_shiny.png"
		if ResourceLoader.exists(alt):
			return alt
	return dir + file


static func _strip(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var tex: Texture2D = load(path)
	var fh: = tex.get_height()
	if fh <= 0:
		return {}
	var frames: = maxi(1, int(tex.get_width() / fh))
	return {"texture": tex, "frames": frames, "frame": _atlas(tex, 0, frames)}


static func _atlas(tex: Texture2D, index: int, frames: int) -> AtlasTexture:
	var at: = AtlasTexture.new()
	at.atlas = tex
	var w: = tex.get_width() / float(maxi(1, frames))
	at.region = Rect2(index * w, 0, w, tex.get_height())
	return at


static func _frame0(s: Dictionary) -> Texture2D:
	var tex: Texture2D = s.texture
	var at: = AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, tex.get_width() / s.hframes, tex.get_height() / s.vframes)
	return at



static func icon(species: String, shiny: = false) -> Texture2D:
	return spec(species, shiny).icon



static func front(species: String, shiny: = false) -> Texture2D:
	return spec(species, shiny).front


static func back(species: String, shiny: = false) -> Texture2D:
	return back_frames(species, shiny).get("frame")


static func party_icon(species: String, shiny: = false) -> Texture2D:
	return spec(species, shiny).party_icon


static var _disc_cache: = {}
static var _icons_preparing: = {}




static func icon_fitted(species: String, size_px: int, fill: = 0.95, shiny: = false) -> Texture2D:
	return _fit_icon(species, size_px, fill, false, shiny)





static func disc_icon(species: String, size_px: int, fill: = 0.85, shiny: = false) -> Texture2D:
	return _fit_icon(species, size_px, fill, true, shiny)


static func _fit_icon(species: String, size_px: int, fill: float, circle: bool, shiny: = false) -> Texture2D:
	var key: = "%s|%d|%.2f|%s|%s" % [species, size_px, fill, circle, shiny]
	if _disc_cache.has(key):
		return _disc_cache[key]


	if DisplayServer.get_name() != "headless" and OS.has_feature("threads"):
		var texture: = ImageTexture.create_from_image(Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8))
		_disc_cache[key] = texture
		_populate_icon(species, size_px, fill, circle, key, texture, shiny)
		return texture
	var img: = _icon_image(species, shiny)
	if img == null:
		return null
	var out: = ImageTexture.create_from_image(_fit_icon_image(img, size_px, fill, circle))
	_disc_cache[key] = out
	return out



static func prepare_icon(species: String, size_px: int, fill: = 0.95, circle: = false, shiny: = false) -> Texture2D:
	var key: = "%s|%d|%.2f|%s|%s" % [species, size_px, fill, circle, shiny]
	var tree: = Engine.get_main_loop() as SceneTree
	while _icons_preparing.has(key):
		await tree.process_frame
	if _disc_cache.has(key):
		return _disc_cache[key]
	var texture: = ImageTexture.create_from_image(Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8))
	_disc_cache[key] = texture
	await _populate_icon(species, size_px, fill, circle, key, texture, shiny)
	return _disc_cache[key]


static func _populate_icon(species: String, size_px: int, fill: float, circle: bool, key: String, texture: ImageTexture, shiny: = false) -> void :
	_icons_preparing[key] = true
	await prepare_species(species, shiny)
	var img: = _icon_image(species, shiny)
	if img != null:
		var canvas: Image = await AsyncAssets.cpu(_fit_icon_image.bind(img, size_px, fill, circle))
		if DisplayServer.get_name() == "headless":

			_disc_cache[key] = ImageTexture.create_from_image(canvas)
		else:
			texture.set_image(canvas)
	_icons_preparing.erase(key)


static func _icon_image(species: String, shiny: = false) -> Image:
	var tex: Texture2D = icon(species, shiny)
	if tex is AtlasTexture:
		return tex.atlas.get_image().get_region(Rect2i(tex.region))
	return tex.get_image() if tex != null else null


static func _fit_icon_image(img: Image, size_px: int, fill: float, circle: bool) -> Image:
	var used: = img.get_used_rect()
	var crop: Image = img.get_region(used) if used.size.x > 0 and used.size.y > 0 else img.duplicate()
	var k: = (size_px * fill) / maxf(float(crop.get_width()), float(crop.get_height()))
	crop.resize(maxi(1, int(round(crop.get_width() * k))), maxi(1, int(round(crop.get_height() * k))), Image.INTERPOLATE_NEAREST)
	var canvas: = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), 
		Vector2i((size_px - crop.get_width()) / 2, (size_px - crop.get_height()) / 2))
	if circle:
		var r: = size_px * 0.5
		var rr: = r * r
		for y in size_px:
			for x in size_px:
				var dx: = x + 0.5 - r
				var dy: = y + 0.5 - r
				if dx * dx + dy * dy > rr:
					canvas.set_pixel(x, y, Color(0, 0, 0, 0))
	return canvas




static func front_frames(species: String, shiny: = false) -> Dictionary:
	return _strip_or(species, shiny, "front.png", spec(species, shiny).front)


static func back_frames(species: String, shiny: = false) -> Dictionary:
	return _strip_or(species, shiny, "back.png", spec(species, shiny).front)


static func _strip_or(species: String, shiny: bool, file: String, fallback: Texture2D) -> Dictionary:
	var s: = spec(species, shiny)
	var strip: = _strip(_picked(String(s.get("dir", ROOT + slug(species) + "/")), file, shiny))
	if strip.is_empty():
		return {"texture": fallback, "frames": 1, "frame": fallback}
	return strip


static func party_icon_frames(species: String, shiny: = false) -> Dictionary:
	return spec(species, shiny).party_icon_frames


static func tint(species: String, shiny: = false) -> Color:
	return spec(species, shiny).tint




const CARD_H: = 1.3
static func card(tex: Texture2D) -> Dictionary:
	var h: = maxf(float(tex.get_height()), 1.0) if tex != null else 1.0
	return {"texture": tex, "hframes": 1, "vframes": 1, "rows": {}, "frames_per_row": 1, 
		"pixel_size": CARD_H / h, "offset_y": h / 2.0, "tint": Color.WHITE, 
		"static": true, "faces": "left", "visible_m": CARD_H}



static func apply_look(sprite: Sprite3D, s: Dictionary) -> Dictionary:
	sprite.texture = s.texture
	sprite.hframes = s.hframes
	sprite.vframes = s.vframes
	sprite.frame = 0
	sprite.pixel_size = s.pixel_size
	sprite.offset = Vector2(0, s.offset_y)
	sprite.modulate = s.tint
	sprite.flip_h = false
	SpriteLook.setup(sprite)
	return s



static func apply(sprite: Sprite3D, species: String, shiny: = false) -> Dictionary:
	return apply_look(sprite, spec(species, shiny))



static func animate(sprite: Sprite3D, s: Dictionary, facing: Vector3, step: int) -> void :
	if s.static :
		sprite.frame = 0
		if absf(facing.x) > 0.1:
			var faces_right: bool = s.faces == "right"
			sprite.flip_h = (facing.x > 0.0) != faces_right
		return
	var dir: = "down"
	if absf(facing.x) > absf(facing.z):
		dir = "left" if facing.x < 0.0 else "right"
	else:
		dir = "down" if facing.z > 0.0 else "up"
	var row: = int(s.rows.get(dir, 0))
	sprite.frame = row * int(s.frames_per_row) + (step % int(s.frames_per_row))







static var _ui_cache: = {}



static func pmd_ui(species: String, shiny: = false) -> Dictionary:
	var ck: = _key(species, shiny)
	if _ui_cache.has(ck):
		return _ui_cache[ck]
	var pmd: Dictionary = spec(species, shiny).get("pmd", {})
	var name: = "Walk" if pmd.has("Walk") else ("Idle" if pmd.has("Idle") else "")
	var d: = {}
	if name != "":
		var a: Dictionary = pmd[name]
		var row: = 7 if int(a.dirs) > 7 else 0



		var used: = Rect2i()
		var m: Dictionary = (_metrics.get(slug(species), {}) as Dictionary).get("ui", {}) if not shiny and _metric_rect(slug(species), "ui").size.x > 0 else {}
		if String(m.get("anim", "")) == name and int(m.get("row", -1)) == row:
			used = _metric_rect(slug(species), "ui")
		else:
			var img: = (a.texture as Texture2D).get_image()
			for i in int(a.frames):
				var box: = img.get_region(Rect2i(i * int(a.w), row * int(a.h), int(a.w), int(a.h))).get_used_rect()
				if box.size.x > 0:
					used = box if used.size.x <= 0 else used.merge(box)
		d = {"texture": a.texture, "w": int(a.w), "h": int(a.h), "frames": int(a.frames), 
			"durations": a.durations, "row": row, "used": used}
	_ui_cache[ck] = d
	return d



static func pmd_frame(d: Dictionary, t: float) -> int:
	var total: = 0.0
	for x in d.durations:
		total += float(x)
	if total <= 0.0:
		return 0
	t = fmod(t, total)
	var acc: = 0.0
	for i in d.durations.size():
		acc += float(d.durations[i])
		if t < acc:
			return i
	return int(d.frames) - 1




static func draw_pmd(canvas: CanvasItem, species: String, dst: Rect2, t: float, 
		tint: = Color.WHITE, frozen: = false, shiny: = false) -> bool:
	var d: = pmd_ui(species, shiny)
	if d.is_empty() or dst.size.x < 1.0 or dst.size.y < 1.0:
		return false
	var used: = Rect2i(d.used)
	if used.size.x <= 0 or used.size.y <= 0:
		return false
	var fit: = minf(dst.size.x / float(used.size.x), dst.size.y / float(used.size.y))

	var k: float = floorf(fit) if fit >= 1.0 else fit
	var w: int = maxi(1, int(round(used.size.x * k)))
	var h: int = maxi(1, int(round(used.size.y * k)))
	var f: int = 0 if frozen else pmd_frame(d, t)
	var src: = Rect2(used.position.x + f * int(d.w), used.position.y + int(d.row) * int(d.h), 
		used.size.x, used.size.y)
	var pos: = Vector2(dst.get_center().x - w * 0.5, dst.end.y - h).round()
	canvas.draw_texture_rect_region(d.texture, Rect2(pos, Vector2(w, h)), src, tint)
	return true



static func reload() -> void :
	SpriteOutlines.clear()
	_cache.clear()
	_ui_cache.clear()
