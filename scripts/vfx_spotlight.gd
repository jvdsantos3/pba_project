extends Control




var target: Node3D
var hold: = 0.8
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("flatter_spotlight")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > hold + 0.35 or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or target.sprite == null:
		return
	var feet_w: Vector3 = target.sprite.global_position
	if cam.is_position_behind(feet_w):
		return
	var feet: = cam.unproject_position(feet_w)
	var h: = absf(cam.unproject_position(feet_w + Vector3.UP * target.look_height()).y - feet.y)
	h = maxf(h, 30.0)
	var a: = smoothstep(0.0, 0.3, _age) * (1.0 - smoothstep(hold, hold + 0.3, _age))
	if a <= 0.0:
		return
	var half_b: = h * 0.75
	var half_t: = h * 0.22
	var top: = Vector2(feet.x, minf(feet.y - h * 3.0, 0.0))
	var lit: = Color(1.0, 0.94, 0.67, 0.5 * a)
	var dim: = Color(1.0, 0.94, 0.67, 0.0)
	draw_polygon(PackedVector2Array([top + Vector2( - half_t, 0), top + Vector2(half_t, 0), feet + Vector2(half_b, h * 0.05), feet + Vector2( - half_b, h * 0.05)]), 
		PackedColorArray([dim, dim, lit, lit]))
	var pool: = PackedVector2Array()
	for i in 24:
		var an: = TAU * float(i) / 24.0
		pool.append(feet + Vector2(cos(an) * half_b, sin(an) * h * 0.2 + h * 0.05))
	draw_colored_polygon(pool, Color(1.0, 0.95, 0.69, 0.4 * a))
	for i in 18:
		var fall: = fposmod(_h(i, 1.0) + _age * 0.9, 1.0)
		var y: = lerpf(top.y, feet.y, fall)
		var w: = lerpf(half_t, half_b, fall) * 0.9
		var p: = Vector2(feet.x + (_h(i, 2.0) - 0.5) * 2.0 * w, y)
		_star(p, maxf(2.0, h * 0.045) * (0.6 + 0.6 * absf(sin(_age * 9.0 + i))), Color(1.0, 0.97, 0.75, a))


func _star(c: Vector2, r: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for k in 8:
		var an: = k * PI / 4.0
		var rr: = r if k % 2 == 0 else r * 0.35
		pts.append(c + Vector2(cos(an), sin(an)) * rr)
	draw_colored_polygon(pts, col)
