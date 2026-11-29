extends Control


var body: Node3D
var _t: = 0.0
var _indicator_born: = -1.0
var _cast_pending: = false
var _cast_gen: = -1
var _water_cast: = false
var _flash_at: = INF
var _mark_at: = INF
const FLASH_TIME: = 0.16
var _last_build: = -10.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_rage")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func attack_started() -> void :
	_cast_pending = true
	_cast_gen = body.combat.cast_n
	_water_cast = body.combat._leaping
	_flash_at = INF
	_mark_at = INF


func build() -> void :
	_last_build = _t
	if _indicator_born >= 0.0:
		_indicator_born = _t

func _process(delta: float) -> void :
	if not is_instance_valid(body) or not body.alive() or not body.combat.rage_active:
		queue_free()
		return
	_t += delta
	var combat = body.combat
	if _cast_pending:
		if combat.cast_n != _cast_gen:
			_cast_pending = false
		elif combat.dash_t <= 0.0 and not combat._dash_coasting and not combat._dash_settle\
		and not combat._leaping and not combat.in_impact():
			_cast_pending = false

			if (combat._leap_hit if _water_cast else combat._dash_hit or combat._dash_fx_done):
				_flash_at = _t + 0.12
	if _t >= _flash_at:
		_flash_at = INF
		_indicator_born = -1.0
		body._vfx().red_silhouette(body, FLASH_TIME, Color(1.0, 0.235, 0.196, 0.75))
		_mark_at = _t + FLASH_TIME
	if _t >= _mark_at:
		_mark_at = INF
		_indicator_born = _t
	queue_redraw()

func _draw() -> void :
	if not is_instance_valid(body):
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var spr = body.get("sprite")
	var feet: Vector3 = spr.global_position if spr is Node3D else body.global_position
	var h: float = body.look_height()
	var hpx: = absf(cam.unproject_position(feet).y - cam.unproject_position(feet + Vector3.UP * h).y)
	var head: = cam.unproject_position(feet + Vector3.UP * h * 0.98)
	var ms: = _t * 1000.0
	if _indicator_born >= 0.0:
		var q: = clampf((_t - _indicator_born) / 0.26, 0.0, 1.0)
		var pop: = 1.0
		if q < 0.55:
			pop = _ease(q / 0.55) * 1.45
		elif q < 1.0:
			pop = 1.45 - 0.45 * _ease((q - 0.55) / 0.45)
		var thr: = 1.0 + 0.1 * sin(ms * 0.045)
		var at: = head + Vector2(hpx * 0.26 + sin(ms * 0.09) * hpx * 0.012, 
			- hpx * 0.05 + cos(ms * 0.11) * hpx * 0.012)
		var col: = Color("#ff3a2a") if int(floor(ms / 110.0)) % 3 != 0 else Color("#ff7a52")
		_anger(at, hpx * 0.34 * pop * thr, col)
	var age: = _t - _last_build
	if age >= 0.03 and age < 1.25:
		var q: = (age - 0.03) / 1.22
		var alpha: = 1.0 - clampf((q - 0.75) / 0.25, 0.0, 1.0)
		var at: = head + Vector2( - hpx * 0.15, - hpx * 1.1 - 6.0 * (1.0 - _ease(clampf(q * 5.0, 0.0, 1.0))))
		var font: = ThemeDB.fallback_font
		var fs: = maxi(9, int(round(hpx * 0.17)))
		var text: = "RAGE IS BUILDING!"
		var width: = maxf(hpx * 2.35, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + hpx * 0.2)
		at.x = clampf(at.x, 8.0, maxf(8.0, get_viewport_rect().size.x - width - 8.0))
		at.y = maxf(8.0, at.y)
		var rect: = Rect2(at, Vector2(width, maxf(hpx * 0.34, fs + 5.0)))
		draw_rect(rect, Color(0.078, 0.039, 0.039, 0.85 * alpha))
		draw_rect(rect, Color(1.0, 0.353, 0.227, alpha), false, 2.0)
		draw_string(font, at + Vector2(hpx * 0.1, rect.size.y * 0.72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.69, 0.627, alpha))

func _ease(q: float) -> float:
	return 1.0 - pow(1.0 - clampf(q, 0.0, 1.0), 3.0)



func _anger(at: Vector2, size: float, col: Color) -> void :
	for i in 4:
		draw_set_transform(at, float(i + 1) * PI * 0.5, Vector2.ONE)
		_quarter(size, 0.55, 0.5, 0.28, 0.22, Color("#4a0a0a"))
		_quarter(size, 0.52, 0.42, 0.2, 0.16, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _quarter(size: float, centre: float, outer: float, _notch: float, inner: float, col: Color) -> void :
	if size < 0.1:
		return
	var c: = Vector2(centre, centre) * size
	for j in 8:
		var a0: = PI + float(j) / 8.0 * PI * 0.5
		var a1: = PI + float(j + 1) / 8.0 * PI * 0.5
		var o0: = c + Vector2(cos(a0), sin(a0)) * outer * size
		var o1: = c + Vector2(cos(a1), sin(a1)) * outer * size
		var i0: = c + Vector2(cos(a0), sin(a0)) * inner * size
		var i1: = c + Vector2(cos(a1), sin(a1)) * inner * size
		draw_colored_polygon(PackedVector2Array([o0, o1, i1]), col)
		draw_colored_polygon(PackedVector2Array([o0, i1, i0]), col)
