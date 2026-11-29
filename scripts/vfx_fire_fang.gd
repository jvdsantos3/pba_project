extends Control












const AsyncAssets: = preload("res://scripts/async_assets.gd")
const TEX: = preload("res://assets/vfx/pmd/bite.png")
const TOOTH_TEX: = preload("res://assets/vfx/pmd/bite_fire_fang.png")
const FRAME: = 56
const FRAMES: = 4
const ROW: = 0
const FPS: = 20.0
const LEAD_MS: = 20.0
const END_MS: = 620.0
const FADE_FROM_MS: = 330.0
const FADE_MS: = 290.0
const OUTLINE_PAD: = 3
const OUTLINE_R: = 1.35
const OUTLINE_COL: = Color(23.0 / 255.0, 23.0 / 255.0, 29.0 / 255.0)

static var _poison_tex: ImageTexture
var _tooth_tex: Texture2D = TOOTH_TEX

var anchor: = Vector3.ZERO
var body_h: = 1.0
var jaws: Dictionary = {}
var _t: = 0.0
var _outline: Array[ImageTexture] = []

static var _preparing: = false
static var _outline_cache: Array[ImageTexture] = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_fire_fang")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if String(jaws.get("palette", "")) == "poison":
		if _poison_tex == null:
			_poison_tex = ImageTexture.create_from_image(poison_image())
		_tooth_tex = _poison_tex
	await prepare()
	_outline = _outline_textures()


func _process(delta: float) -> void :
	if _outline.size() != FRAMES:
		return
	_t += delta

	queue_redraw()
	if _t * 1000.0 > END_MS + 40.0:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or _outline.size() != FRAMES:
		return
	var age: = _t * 1000.0
	var a: = alpha_for(age)
	if a <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var a_lo: = cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0))
	var a_hi: = cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0))
	var hpx: = absf(a_lo.y - a_hi.y)
	if hpx <= 0.0:
		return
	var size: = float(jaws.get("size", 2.5)) * hpx
	var f: = frame_for(age)
	var pad: = OUTLINE_PAD * size / float(FRAME)


	draw_texture_rect(_outline[f], Rect2(p - Vector2(size, size) * 0.5 - Vector2(pad, pad), 
		Vector2(size, size) + Vector2(pad, pad) * 2.0), false, Color(1, 1, 1, a))

	draw_texture_rect_region(_tooth_tex, Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), 
		region_for(f), Color(1, 1, 1, a))



static func region_for(f: int) -> Rect2:
	return Rect2(f * FRAME, ROW * FRAME, FRAME, FRAME)



static func frame_for(age_ms: float) -> int:
	return clampi(int(floor((age_ms + LEAD_MS) / 1000.0 * FPS)), 0, FRAMES - 1)



static func alpha_for(age_ms: float) -> float:
	return 1.0 - clampf((age_ms - FADE_FROM_MS) / FADE_MS, 0.0, 1.0)



static func source_image() -> Image:
	return TEX.get_image() if TEX != null else null



static func tooth_image() -> Image:
	return TOOTH_TEX.get_image() if TOOTH_TEX != null else null




static func outline_image(f: int) -> Image:
	return _outline_image(source_image(), f)


static func _outline_image(src: Image, f: int) -> Image:
	if src == null:
		return null
	var out: = Image.create(FRAME + OUTLINE_PAD * 2, FRAME + OUTLINE_PAD * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var r2: = OUTLINE_R * OUTLINE_R
	for y in FRAME:
		for x in FRAME:
			if src.get_pixel(f * FRAME + x, y).a <= 0.0:
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if dx * dx + dy * dy > r2:
						continue
					var px: = x + OUTLINE_PAD + dx
					var py: = y + OUTLINE_PAD + dy
					if px < 0 or py < 0 or px >= out.get_width() or py >= out.get_height():
						continue
					out.set_pixel(px, py, OUTLINE_COL)
	return out


static func prepare() -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	while _preparing:
		await tree.process_frame
	if not _outline_cache.is_empty():
		return
	_preparing = true
	var images: Array = await AsyncAssets.cpu(_outline_images.bind(source_image()))
	for image: Image in images:
		_outline_cache.append(ImageTexture.create_from_image(image))
		if tree != null:
			await tree.process_frame
	_preparing = false


static func _outline_images(src: Image) -> Array:
	var images: = []
	for f in FRAMES:
		images.append(_outline_image(src, f))
	return images


static func _outline_textures() -> Array[ImageTexture]:
	if _outline_cache.is_empty():
		for f in FRAMES:
			_outline_cache.append(ImageTexture.create_from_image(outline_image(f)))
	return _outline_cache



static func poison_image() -> Image:
	var im: = tooth_image().duplicate() as Image
	for y in im.get_height():
		for x in im.get_width():
			var c: = im.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var hi: = maxf(c.r, maxf(c.g, c.b))
			var lo: = minf(c.r, minf(c.g, c.b))
			var sat: = (hi - lo) / maxf(hi, 1.0 / 255.0)
			if sat > 0.13:
				var low: = hi * (1 - maxf(0.28, sat))
				c = Color(low + (hi - low) * 0.55, low, hi, c.a)
			else:
				c = Color(minf(1, c.r + 3.0 / 255), c.g * 0.95, minf(1, c.b + 8.0 / 255), c.a)
			im.set_pixel(x, y, c)
	return im
