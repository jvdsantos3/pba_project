extends Control

















const TEX: = preload("res://assets/vfx/pmd/bite_super_fang.png")
const FRAME: = 56
const FRAMES: = 4
const ROW: = 0
const FPS: = 20.0
const LEAD_MS: = 20.0
const JAW_FADE_FROM_MS: = 260.0
const JAW_FADE_MS: = 300.0
const CUT_FROM_MS: = 160.0
const CUT_GROW_MS: = 90.0
const CUT_FADE_FROM_MS: = 600.0
const CUT_FADE_MS: = 300.0
const DIM_COL: = Color(16.0 / 255.0, 16.0 / 255.0, 24.0 / 255.0)


var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var foe: Node3D
var cfg: Dictionary = {}
var _t: = 0.0
var _spr: Sprite3D
var _atlas_tex: Texture2D
var _atlas_img: Image
var _used_cache: = {}


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_super_fang")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void :
	_t += delta


	_spr = foe.get("sprite") if is_instance_valid(foe) else null
	queue_redraw()
	if _t * 1000.0 > CUT_FADE_FROM_MS + CUT_FADE_MS + 40.0:
		queue_free()



func _used_rect(spr: Sprite3D) -> Rect2i:
	if spr == null or spr.texture == null:
		return Rect2i()
	if _atlas_tex != spr.texture:
		_atlas_tex = spr.texture
		_atlas_img = _atlas_tex.get_image()
		_used_cache.clear()
	var key: = spr.frame
	if _used_cache.has(key):
		return _used_cache[key]
	var fw: = int(_atlas_tex.get_width()) / maxi(spr.hframes, 1)
	var fh: = int(_atlas_tex.get_height()) / maxi(spr.vframes, 1)
	var col: = spr.frame % maxi(spr.hframes, 1)
	var row: = spr.frame / maxi(spr.hframes, 1)
	var box: = Rect2i()
	if _atlas_img != null:
		box = _atlas_img.get_region(Rect2i(col * fw, row * fh, fw, fh)).get_used_rect()
	if box.size.x <= 0 or box.size.y <= 0:
		box = Rect2i(0, 0, fw, fh)
	_used_cache[key] = box
	return box




static func axis_ppm(hpx: float, body_h: float, pixel_size: float, scale_axis: float) -> float:
	if body_h <= 0.0:
		return 0.0
	return (hpx / body_h) * pixel_size * scale_axis







static func lower_crop(origin: Vector2, fw: int, fh: int, offset: Vector2, used: Rect2i, 
		cut_y: float, ppm_x: float, ppm_y: float) -> Dictionary:
	if ppm_y <= 0.0 or ppm_x <= 0.0 or used.size.x <= 0 or used.size.y <= 0:
		return {}
	var top: = float(used.position.y)
	var bottom: = float(used.position.y + used.size.y)
	var sy0: = clampf(float(fh) * 0.5 + offset.y + (cut_y - origin.y) / ppm_y, top, bottom)
	if bottom - sy0 <= 0.0:
		return {}
	var left: = origin.x + (float(used.position.x) - float(fw) * 0.5 + offset.x) * ppm_x
	return {
		"src": Rect2(float(used.position.x), sy0, float(used.size.x), bottom - sy0), 
		"dest": Rect2(left, cut_y, float(used.size.x) * ppm_x, (bottom - sy0) * ppm_y), 
		"mirror_x": origin.x + offset.x * ppm_x, 
	}




static func cut_y_at(feet_y: float, hpx: float, cut_h: float) -> float:
	return feet_y - cut_h * hpx





func _draw_dim(spr: Sprite3D, hpx: float, ca: float, cut_h: float) -> void :
	if spr == null or spr.texture == null or ca <= 0.0:
		return
	var used: = _used_rect(spr)
	if used.size.y <= 0:
		return
	var fw: = int(spr.texture.get_width()) / maxi(spr.hframes, 1)
	var fh: = int(spr.texture.get_height()) / maxi(spr.vframes, 1)
	var col: = spr.frame % maxi(spr.hframes, 1)
	var row: = spr.frame / maxi(spr.hframes, 1)
	var ppm_x: = axis_ppm(hpx, body_h, spr.pixel_size, spr.scale.x)
	var ppm_y: = axis_ppm(hpx, body_h, spr.pixel_size, spr.scale.y)
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var origin: = cam.unproject_position(spr.global_position)
	var crop: = lower_crop(origin, fw, fh, spr.offset, used, cut_y_at(origin.y, hpx, cut_h), ppm_x, ppm_y)
	if crop.is_empty():
		return
	var src: Rect2 = crop.src
	var dest: Rect2 = crop.dest
	src.position += Vector2(float(col * fw), float(row * fh))
	var col_dim: = Color(DIM_COL, float(cfg.get("dim_alpha", 0.65)) * ca)
	if spr.flip_h:
		draw_set_transform(Vector2(float(crop.mirror_x) * 2.0, 0.0), 0.0, Vector2(-1, 1))
	draw_texture_rect_region(spr.texture, dest, src, col_dim)
	if spr.flip_h:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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

	var ja: = jaw_alpha(age)
	if ja > 0.0:
		var size: = float(cfg.get("size", 1.8)) * hpx
		draw_texture_rect_region(TEX, Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), 
			region_for(frame_for(age)), Color(1, 1, 1, ja))

	var ca: = cut_alpha(age)
	if ca > 0.0:
		var k: = clampf((age - CUT_FROM_MS) / CUT_GROW_MS, 0.0, 1.0)
		var cut_h: = float(cfg.get("cut", 0.45))
		var cut_y: = cut_y_at(p.y + 0.5 * hpx, hpx, cut_h)
		var half: = float(cfg.get("len", 0.6)) * hpx * k
		if is_instance_valid(_spr):
			_draw_dim(_spr, hpx, ca, cut_h)
		draw_line(Vector2(p.x - half, cut_y), Vector2(p.x + half, cut_y), 
			Color(1, 1, 1, ca), maxf(2.0, hpx / 16.0))



static func region_for(f: int) -> Rect2:
	return Rect2(f * FRAME, ROW * FRAME, FRAME, FRAME)



static func frame_for(age_ms: float) -> int:
	return clampi(int(floor((age_ms + LEAD_MS) / 1000.0 * FPS)), 0, FRAMES - 1)



static func jaw_alpha(age_ms: float) -> float:
	return 1.0 - clampf((age_ms - JAW_FADE_FROM_MS) / JAW_FADE_MS, 0.0, 1.0)



static func cut_alpha(age_ms: float) -> float:
	if age_ms < CUT_FROM_MS:
		return 0.0
	return 1.0 - clampf((age_ms - CUT_FADE_FROM_MS) / CUT_FADE_MS, 0.0, 1.0)



static func source_image() -> Image:
	return preload("res://assets/vfx/pmd/bite.png").get_image()


static func silver_image() -> Image:
	return TEX.get_image()
