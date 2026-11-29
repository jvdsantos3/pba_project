extends Control


const FOOT: = preload("res://assets/vfx/pmd/print_foot.png")
const FRAME: = 16
const ROW: = 2
const PHASE: = 0.5
const LEAD_MS: = 20.0
const GHOST_END_MS: = 420.0
const STAMP_START_MS: = 50.0
const LIFE_MS: = 1000.0
const TINT: = Color(1.0, 240.0 / 255.0, 200.0 / 255.0, 0.9)
var anchor: = Vector3.ZERO
var body_h: = 1.0
var ghost: Texture2D
var ghost_anchor: = Vector2.ZERO
var ghost_base: = 1.0
var ghost_frame: = 0
var _t: = 0.0


func capture_kick(species: String) -> void :
	var look: = preload("res://scripts/pokemon_sprites.gd").spec(species)
	var kick: Dictionary = look.get("pmd", {}).get("Kick", {})
	if kick.is_empty():

		look = preload("res://scripts/pokemon_sprites.gd").spec("Charmander")
		kick = look.pmd.Kick
	if kick.texture == null:
		kick.texture = load(String(kick.path))
	var total: = 0.0
	for duration in kick.durations:
		total += roundf(float(duration) * 60.0)
	var remaining: = total * PHASE
	for i in kick.durations.size():
		ghost_frame = i
		if remaining < roundf(float(kick.durations[i]) * 60.0):
			break
		remaining -= roundf(float(kick.durations[i]) * 60.0)
	var row: = mini(ROW, int(kick.dirs) - 1)
	ghost_anchor = Vector2(kick.anchor[row][ghost_frame][0], kick.anchor[row][ghost_frame][1])
	ghost_base = float(look.visible_m) / float(look.pixel_size)
	var image: Image = kick.texture.get_image().get_region(Rect2i(ghost_frame * int(kick.w), row * int(kick.h), int(kick.w), int(kick.h)))
	image.convert(Image.FORMAT_RGBA8)

	for y in image.get_height():
		for x in image.get_width():
			var col: = image.get_pixel(x, y)
			var tinted: = col.lerp(TINT, TINT.a)
			tinted.a = col.a
			image.set_pixel(x, y, tinted)
	ghost = ImageTexture.create_from_image(image)


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_sole_print")


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 >= LIFE_MS:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor - Vector3.UP * body_h * 0.5).y
		- cam.unproject_position(anchor + Vector3.UP * body_h * 0.5).y)
	var age: = _t * 1000.0
	if age < GHOST_END_MS and ghost != null:
		var pr: = clampf((age + LEAD_MS) / 90.0, 0.0, 1.0)
		var k: = h * (1.2 + 0.5 * pr) / ghost_base
		var alpha: = 0.55 * (1.0 - clampf((age - 160.0) / 260.0, 0.0, 1.0))
		draw_texture_rect(ghost, Rect2(p + Vector2(-0.45, 0.62) * h - ghost_anchor * k, 
			ghost.get_size() * k), false, Color(1, 1, 1, alpha))
	if age >= STAMP_START_MS:
		var k: = 1.0 - pow(1.0 - clampf((age - STAMP_START_MS) / 90.0, 0.0, 1.0), 3.0)
		var size: = h * 1.5 * (0.7 + 0.3 * k)
		var alpha: = 0.95 * (1.0 - clampf((age - 500.0) / 500.0, 0.0, 1.0))

		draw_texture_rect_region(FOOT, Rect2(p + Vector2( - size / 2.0, - size * 0.55), Vector2.ONE * size), 
			Rect2(0, 0, FRAME, FRAME), Color(1, 1, 1, alpha))
