extends Control
















const TEX: = preload("res://assets/vfx/pmd/bite_crunch.png")
const FireFang: = preload("res://scripts/vfx_fire_fang.gd")
const SOURCE: = preload("res://assets/vfx/pmd/bite.png")
const DARK_TEX: = preload("res://assets/vfx/pmd/thief_hit_dark.png")
const FRAME: = 56
const FRAMES: = 4
const ROW: = 0
const FPS: = 20.0
const LEAD_MS: = 20.0
const FADE_FROM_MS: = 180.0
const FADE_MS: = 240.0
const LIFE_MS: = 420.0
const DARK_FRAME: = 64
const DARK_FRAMES: = 10
const DARK_FPS: = 20.0
const DARK_MS: = 440.0

var anchor: = Vector3.ZERO
var body_h: = 1.0
var cfg: Dictionary = {}
var jaw_index: = 0
var final: = false
var _t: = 0.0
var _outline: Array[ImageTexture] = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_crunch")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	await FireFang.prepare()
	_outline = outline_textures()


func _process(delta: float) -> void :
	if _outline.size() != FRAMES:
		return
	_t += delta

	queue_redraw()
	if _t * 1000.0 > maxf(LIFE_MS, DARK_MS) + 40.0:
		queue_free()


func _offs() -> Array:
	var offs: Array = cfg.get("offs", [])
	return offs[jaw_index] if jaw_index >= 0 and jaw_index < offs.size() else []


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var age: = _t * 1000.0
	var p: = cam.unproject_position(anchor)
	var a_lo: = cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0))
	var a_hi: = cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0))
	var hpx: = absf(a_lo.y - a_hi.y)
	if hpx <= 0.0:
		return
	var off: = _offs()
	if not off.is_empty():
		var a: = alpha_for(age)
		if a > 0.0:
			var c: = p + Vector2(float(off[0]) * hpx, float(off[1]) * hpx)
			var size: = float(off[2]) * hpx
			var f: = frame_for(age)
			var pad: = float(FireFang.OUTLINE_PAD) * size / float(FRAME)
			if _outline.size() == FRAMES:
				draw_texture_rect(_outline[f], Rect2(c - Vector2(size, size) * 0.5 - Vector2(pad, pad), 
					Vector2(size, size) + Vector2(pad, pad) * 2.0), false, Color(1, 1, 1, a))
			draw_texture_rect_region(TEX, Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size)), 
				region_for(f), Color(1, 1, 1, a))

	if final and age < DARK_MS:
		var d: Dictionary = cfg.get("dark", {})
		var dsize: = float(d.get("size", 1.4)) * hpx
		draw_texture_rect_region(DARK_TEX, Rect2(p - Vector2(dsize, dsize) * 0.5, Vector2(dsize, dsize)), 
			dark_region_for(dark_frame_for(age)), Color(1, 1, 1, float(d.get("alpha", 0.9))))



static func region_for(f: int) -> Rect2:
	return Rect2(f * FRAME, ROW * FRAME, FRAME, FRAME)



static func frame_for(age_ms: float) -> int:
	return clampi(int(floor((age_ms + LEAD_MS) / 1000.0 * FPS)), 0, FRAMES - 1)



static func alpha_for(age_ms: float) -> float:
	return 1.0 - clampf((age_ms - FADE_FROM_MS) / FADE_MS, 0.0, 1.0)


static func dark_region_for(f: int) -> Rect2:
	return Rect2(f * DARK_FRAME, 0, DARK_FRAME, DARK_FRAME)



static func dark_frame_for(age_ms: float) -> int:
	return clampi(int(floor(age_ms / 1000.0 * DARK_FPS)), 0, DARK_FRAMES - 1)


static func baked_image() -> Image:
	return TEX.get_image() if TEX != null else null


static func source_image() -> Image:
	return SOURCE.get_image() if SOURCE != null else null




static func outline_textures() -> Array[ImageTexture]:
	return FireFang._outline_textures()
