extends Control




const CURE_AT: = 0.55
const LIFE: = 1.7
const TONGUE: = Color("e8607a")
const TONGUE_LIGHT: = Color("ff9aae")
const BUBBLE: = Color("bfeaff")
const BUBBLE_EDGE: = Color("5fb0e0")
const WHITE: = Color("ffffff")

var user: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_refresh")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var base: Vector3 = user.sprite.global_position if user.get("sprite") != null else user.global_position
	var feet: = cam.unproject_position(base)
	var hpx: = maxf(absf(cam.unproject_position(base + Vector3.UP * body_h).y - feet.y), 36.0)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var c: = feet + Vector2(0, - hpx * 0.5)

	for s in 2:
		var q: = clampf((_t - 0.05 - float(s) * 0.22) / 0.2, 0.0, 1.0)
		if q <= 0.0 or q >= 1.0:
			continue
		var dir: = 1.0 if s == 0 else -1.0
		var x: = c.x + dir * (q - 0.5) * hpx * 0.9
		var y: = c.y + (-0.18 + 0.36 * float(s)) * hpx
		var a: = sin(q * PI)
		for i in 6:
			var k: = float(i) / 5.0
			var p: = Vector2(x - dir * k * hpx * 0.28, y + sin(k * 3.0) * u * 2.0)
			var w: = u * (3.0 - 1.6 * k)
			draw_rect(Rect2(p.round() - Vector2(w, w) * 0.5, Vector2(w, w)), Color(TONGUE.lerp(TONGUE_LIGHT, k), a))

	for i in 12:
		var born: = CURE_AT * 0.7 + float(i) * 0.07
		var life: = 0.9
		var bt: = (_t - born) / life
		if bt <= 0.0 or bt >= 1.0:
			continue
		var r1: = fposmod(sin(float(i) * 127.1 + 311.7) * 43758.5453, 1.0)
		var bx: = c.x + (r1 - 0.5) * hpx * 0.9 + sin(bt * 6.0 + float(i)) * u * 2.0
		var by: = c.y + hpx * 0.2 - bt * hpx * 1.1
		var rad: = u * (2.0 + 2.0 * fposmod(r1 * 7.0, 1.0))
		if bt < 0.85:
			draw_arc(Vector2(bx, by).round(), rad, 0.0, TAU, 12, Color(BUBBLE_EDGE, 0.9), maxf(u * 0.6, 1.0), true)
			draw_circle(Vector2(bx, by).round(), rad - u * 0.6, Color(BUBBLE, 0.35))
			draw_rect(Rect2(Vector2(bx - rad * 0.4, by - rad * 0.5).round(), Vector2(u, u)), Color(WHITE, 0.9))
		else:
			var pq: = (bt - 0.85) / 0.15
			for j in 4:
				var an: = float(j) / 4.0 * TAU + 0.4
				var sp: = Vector2(bx, by) + Vector2(cos(an), sin(an)) * rad * (1.0 + pq * 1.5)
				draw_rect(Rect2(sp.round() - Vector2(u, u) * 0.5, Vector2(u, u)), Color(WHITE, 1.0 - pq))
