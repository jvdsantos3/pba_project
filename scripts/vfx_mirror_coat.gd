extends Control




const GUARD_FADE: = 0.2
const BEAM: = 0.28
const BURST: = 0.35
const PANE: = Color("bff4ff")
const PANE_DARK: = Color("5fb0d8")
const WHITE: = Color("ffffff")

var user: Node3D
var guard: = 1.5
var foe: Node3D = null
var _t: = 0.0
var _reflect_t: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_mirror_coat")



func reflect(target: Node3D) -> void :
	foe = target
	_reflect_t = 0.0


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += d
	if _reflect_t >= 0.0:
		_reflect_t += d
	var done: = _reflect_t > BEAM + BURST or (_reflect_t < 0.0 and _t > guard + GUARD_FADE + 0.2)
	if done or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.sprite.global_position if user.get("sprite") != null else user.global_position)
	var hpx: = maxf(absf(cam.unproject_position(user.global_position + Vector3.UP * user.look_height()).y - feet.y), 36.0)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var facing: = 1.0
	if is_instance_valid(user.opponent):
		facing = 1.0 if cam.unproject_position(user.opponent.global_position).x >= feet.x else -1.0
	var rise: = clampf(_t / 0.18, 0.0, 1.0)
	var guard_a: = rise * (1.0 - clampf((_t - guard) / GUARD_FADE, 0.0, 1.0)) if _reflect_t < 0.0 else 1.0 - clampf(_reflect_t / 0.3, 0.0, 1.0)
	var c: = feet + Vector2(facing * hpx * 0.62, - hpx * 0.52)
	var w: = hpx * 0.34
	var h: = hpx * 1.05 * rise
	if guard_a > 0.0:
		_pane(c, w, h, u, guard_a)
	if _reflect_t >= 0.0 and is_instance_valid(foe):
		var tp: = cam.unproject_position(foe.global_position + Vector3.UP * foe.look_height() * 0.5)
		var k: = clampf(_reflect_t / BEAM, 0.0, 1.0)
		var end: = c.lerp(tp, 1.0 - pow(1.0 - k, 3.0))
		var fa: = 1.0 - clampf((_reflect_t - BEAM) / BURST, 0.0, 1.0)
		draw_line(c, end, Color(PANE, 0.55 * fa), maxf(u * 7.0, 8.0))
		draw_line(c, end, Color(WHITE, fa), maxf(u * 3.0, 4.0))
		if _reflect_t > BEAM * 0.8:
			var q: = clampf((_reflect_t - BEAM * 0.8) / BURST, 0.0, 1.0)
			draw_arc(tp, hpx * (0.3 + 0.9 * q), 0.0, TAU, 28, Color(PANE, 1.0 - q), maxf(u * 2.0, 3.0), true)
			draw_circle(tp, hpx * (0.5 - 0.3 * q), Color(WHITE, (1.0 - q) * 0.6))
			for i in 8:
				var an: = float(i) / 8.0 * TAU + 0.4
				var at: = tp + Vector2(cos(an), sin(an) * 0.8) * hpx * (0.3 + 0.8 * q)
				draw_rect(Rect2(at.round() - Vector2(u, u), Vector2(u * 2.0, u * 2.0)), Color(WHITE, 1.0 - q))



func _pane(c: Vector2, w: float, h: float, u: float, a: float) -> void :
	var rect: = Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	var flash: = 0.0
	if _reflect_t >= 0.0:
		flash = 1.0 - clampf(_reflect_t / 0.18, 0.0, 1.0)
	draw_rect(rect.grow(u * 2.0), Color(PANE_DARK, 0.45 * a))
	draw_rect(rect.grow(u), Color(PANE_DARK, 0.9 * a))
	draw_rect(rect, Color(PANE.lerp(WHITE, flash), 0.55 * a + 0.4 * flash))
	var sweep: = fposmod(_t * 1.4, 1.6) - 0.3
	var band_y: = rect.position.y + h * clampf(sweep, 0.0, 1.0)
	draw_rect(Rect2(rect.position.x, band_y, w, u * 3.0), Color(WHITE, 0.55 * a))
	draw_rect(Rect2(rect.position.x + u * 2.0, rect.position.y + u * 2.0, u * 2.0, h - u * 4.0), Color(WHITE, 0.35 * a))
	for i in 3:
		var ph: = fposmod(_t * 1.2 + float(i) * 0.37, 1.0)
		var gp: = Vector2(rect.position.x + w * (0.25 + 0.5 * fposmod(float(i) * 0.53, 1.0)), rect.position.y + h * ph)
		draw_rect(Rect2(gp.round() - Vector2(u * 2.0, 0), Vector2(u * 4.0, u)), Color(WHITE, sin(ph * PI) * a))
		draw_rect(Rect2(gp.round() - Vector2(0, u * 2.0), Vector2(u, u * 4.0)), Color(WHITE, sin(ph * PI) * a))
