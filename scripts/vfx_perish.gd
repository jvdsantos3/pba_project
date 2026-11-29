extends Control



const NOTES_LIFE: = 1.5
const NOTE: = Color("c8a8ff")
const NOTE_DARK: = Color("6a40a8")
const BONE: = Color("f4f0ff")

var user: Node3D
var bodies: Array = []
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_perish")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	var any: = false
	for body in bodies:
		if is_instance_valid(body) and body.alive() and body.combat.perish_n > 0:
			any = true
	if not any or (b != null and not b.in_battle):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	for body in bodies:
		if not is_instance_valid(body) or not body.alive() or body.combat.perish_n <= 0 or body.get("sprite") == null:
			continue
		var base2: Vector3 = body.sprite.global_position
		var f2: = cam.unproject_position(base2)
		var h2: = maxf(absf(cam.unproject_position(base2 + Vector3.UP * body.look_height()).y - f2.y), 36.0)
		var u2: = maxf(2.0, roundf(h2 / 32.0))
		var at2: = f2 + Vector2(0, - h2 * 1.28 + sin(_t * 4.0) * u2)
		_skull(at2.round(), u2)
		var font: = ThemeDB.fallback_font
		var txt: = str(body.combat.perish_n)
		draw_string(font, at2 + Vector2(u2 * 5.0 + 1, u2 * 3.0 + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(u2 * 8.0, 14.0)), Color.BLACK)
		draw_string(font, at2 + Vector2(u2 * 5.0, u2 * 3.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(u2 * 8.0, 14.0)), Color("e0c8ff"))


func _note(at: Vector2, u: float, a: float) -> void :
	var p: = at.round()
	draw_rect(Rect2(p + Vector2(0, - u * 5.0), Vector2(u, u * 5.0)), Color(NOTE, a))
	draw_rect(Rect2(p + Vector2( - u * 2.0, - u), Vector2(u * 3.0, u * 2.0)), Color(NOTE, a))
	draw_rect(Rect2(p + Vector2(u, - u * 5.0), Vector2(u * 2.0, u)), Color(NOTE_DARK, a))


func _skull(p: Vector2, u: float) -> void :
	draw_rect(Rect2(p + Vector2( - u * 3.0, - u * 3.0), Vector2(u * 6.0, u * 5.0)), BONE)
	draw_rect(Rect2(p + Vector2( - u * 2.0, u * 2.0), Vector2(u * 4.0, u * 2.0)), BONE)
	draw_rect(Rect2(p + Vector2( - u * 2.0, - u * 1.5), Vector2(u * 1.5, u * 1.5)), Color("201030"))
	draw_rect(Rect2(p + Vector2(u * 0.5, - u * 1.5), Vector2(u * 1.5, u * 1.5)), Color("201030"))
	draw_rect(Rect2(p + Vector2( - u * 0.5, u * 0.5), Vector2(u, u)), Color("201030"))
	draw_rect(Rect2(p + Vector2( - u * 1.5, u * 3.0), Vector2(u * 0.6, u)), Color("201030"))
	draw_rect(Rect2(p + Vector2(u * 0.9, u * 3.0), Vector2(u * 0.6, u)), Color("201030"))
