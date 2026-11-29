extends Control





var anchor: = Vector3.ZERO
var feet: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var gouges: Dictionary = {}
var foe: Node3D
var _t: = 0.0

const CREAM: = Color(1.0, 0.953, 0.816)
const UNDER: = Color(0.078, 0.078, 0.118)
const SHARD_LIGHT: = Color(0.788, 0.827, 0.863)
const SHARD_DARK: = Color(0.557, 0.604, 0.651)


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_crush_claw")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	feet = anchor - Vector3(0, body_h * 0.5, 0)


func _process(delta: float) -> void :
	_t += delta
	var spr: Node3D = foe.get("sprite") if is_instance_valid(foe) else null
	if spr != null:
		feet = spr.global_position
		var back: = Vector3(dir.x, 0.0, dir.z)
		back = back.normalized() * (0.05 * body_h) if back.length_squared() > 0.0001 else Vector3.ZERO
		anchor = feet - back + Vector3(0, body_h * 0.5, 0)
	queue_redraw()
	if _t * 1000.0 > float(gouges.get("ms", 800.0)) + 60.0:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var pf: = cam.unproject_position(feet)
	var a_lo: = cam.unproject_position(feet)
	var a_hi: = cam.unproject_position(feet + Vector3(0, body_h, 0))
	var hpx: = absf(a_lo.y - a_hi.y)
	if hpx <= 0.0:
		return
	var age: = _t * 1000.0
	var fade_at: = float(gouges.get("fade_at", 420.0))
	var fade_ms: = maxf(float(gouges.get("fade_ms", 380.0)), 1.0)
	_gouges(p, hpx, age, 1.0 - clampf((age - fade_at) / fade_ms, 0.0, 1.0))
	_shards(pf, hpx, age)




func _gouges(p: Vector2, hpx: float, age: float, a: float) -> void :
	if a <= 0.0:
		return
	var grow: = clampf(age / float(gouges.get("grow_ms", 220.0)), 0.0, 1.0)
	var length: = float(gouges.get("len", 1.3)) * hpx
	var drawn: = length * grow
	if drawn <= 0.5:
		return
	var gap: = float(gouges.get("gap", 0.24)) * hpx
	var th: = maxf(3.0, hpx / 9.0)
	draw_set_transform(p, PI * 0.5, Vector2.ONE)
	for i in 3:
		var off: = (float(i) - 1.0) * gap
		var w: = th * (1.0 - absf(float(i) - 1.0) * 0.12)
		draw_rect(Rect2( - length * 0.5, off - w * 0.5 - 1.0, drawn, w + 2.0), Color(UNDER, 0.55 * a))
		var lens: = PackedVector2Array([
			Vector2( - length * 0.5, off), 
			Vector2( - length * 0.5 + drawn * 0.5, off - w * 0.5), 
			Vector2( - length * 0.5 + drawn, off), 
			Vector2( - length * 0.5 + drawn * 0.5, off + w * 0.5), 
		])
		draw_colored_polygon(lens, Color(CREAM, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)




func _shards(pf: Vector2, hpx: float, age: float) -> void :
	var from: = float(gouges.get("shard_from", 60.0))
	if age <= from:
		return
	var q: = clampf((age - from) / maxf(float(gouges.get("shard_ms", 600.0)), 1.0), 0.0, 1.0)
	var sz: = Vector2(maxf(2.0, hpx / 16.0), maxf(2.0, hpx / 12.0))
	for i in int(gouges.get("shards", 8.0)):
		var col: = SHARD_LIGHT if i % 2 == 1 else SHARD_DARK
		var x: = pf.x - hpx * 0.25 + float(i) * hpx * 0.07
		var y: = pf.y - hpx * (1.0 - q * 0.8) + float(i % 3) * 5.0
		draw_rect(Rect2(x, y, sz.x, sz.y), Color(col, 1.0 - q))
