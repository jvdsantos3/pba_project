extends Control







const SLASH: = preload("res://assets/vfx/pmd/air_slash_slash.png")
const BLAST: = preload("res://assets/vfx/pmd/charge_beam_hit.png")
const TRI: = preload("res://assets/vfx/pmd/tri_attack_hit.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var kind: = "tri"
var anchor: = Vector3.ZERO
var body_h: = 1.0
var idx: = 0
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_wind_hit")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > 0.9:
		queue_free()
		return
	queue_redraw()


static func _e(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _sheet(tex: Texture2D, cell: float, frames: int, frame: int, at: Vector2, size: float, rot: float, alpha: float) -> void :
	if frame < 0 or frame >= frames:
		return
	draw_set_transform(at, rot, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(Vector2( - size, - size) * 0.5, Vector2(size, size)), Rect2(frame * cell, 0, cell, cell), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var c: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h * 0.5).y - cam.unproject_position(anchor - Vector3.UP * body_h * 0.5).y) * ART_BOOST, ART_MIN_PX)
	match kind:
		"tri":
			_sheet(TRI, 80.0, 16, int(_age * 22.0), c, hpx * 2.2, 0.0, 1.0)
		"slash":
			var rot: = -0.7 if idx == 0 else 0.7
			_sheet(SLASH, 48.0, 8, int(_age * 24.0), c, hpx * 1.7, rot, 1.0)
			if _age < 0.42:
				var q: = _age / 0.42
				var l2: = hpx * (0.6 + 0.3 * _e(q * 2.0))
				var d: = Vector2(cos(rot), sin(rot)) * l2
				draw_line(c - d, c + d, Color(1, 1, 1, 1.0 - q), maxf(2.0, hpx * 0.09 * (1.0 - q)), true)
		"boom":
			for k in 3:
				var e: = _age - k * 0.06
				if e < 0.0 or e >= 0.42:
					continue
				var q: = e / 0.42
				var pts: = PackedVector2Array()
				for j in 33:
					var an: = TAU * j / 32.0
					pts.append(c + Vector2(cos(an) * hpx * (0.2 + 1.1 * _e(q)), sin(an) * hpx * (0.25 + 1.2 * _e(q))))
				draw_polyline(pts, Color(Color("c8e0ff") if k > 0 else Color.WHITE, (1.0 - q) * 0.9), maxf(2.0, hpx / 12.0 * (1.0 - q)), true)
			_sheet(BLAST, 104.0, 9, int(_age * 22.0), c, hpx * 1.2, 0.0, 0.9)
