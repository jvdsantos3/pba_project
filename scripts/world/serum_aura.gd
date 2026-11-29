extends Node3D








const SHEET_COL: = Color(0.78, 0.2, 0.95, 1.0)
const OUTLINE_PX: = 2.2
const SYNC_PROPS: = ["pixel_size", "billboard", "centered", "offset", "flip_h", "flip_v", "alpha_cut", 
	"texture_filter", "double_sided", "hframes", "vframes", "frame", "region_enabled", "region_rect"]

var body: Node3D
var tint: = SHEET_COL
var _copies: Array[Sprite3D] = []
var _t: = 0.0
var _spark_t: = 0.0
var _strength: = 1.0
var _leaving: = false
var _bubbles: GPUParticles3D


func _ready() -> void :
	for i in 8:
		var c: = Sprite3D.new()
		c.shaded = false
		c.transparent = true
		c.material_override = Vfx.silhouette_sprite_material(null, tint)
		c.material_override.render_priority = -5
		add_child(c)
		_copies.append(c)
	_bubbles = Vfx.emitter(Color(tint.r * 1.05, tint.g + 0.15, tint.b * 1.05, 0.9).clamp(), 14, 1.3, 0.9, 0.09, 25.0, Vector3.UP, Vector3(0, 0.2, 0), 0.5)
	add_child(_bubbles)
	_bubbles.emitting = true
	set_process(true)


func _process(delta: float) -> void :
	if not is_instance_valid(body):
		queue_free()
		return
	var spr = body.get("sprite")
	if spr == null or not (spr is Sprite3D) or spr.texture == null:
		return
	_t += delta
	var cam: = get_viewport().get_camera_3d()
	var cb: Basis = cam.global_transform.basis if cam else Basis.IDENTITY
	var right: = cb.x.normalized()
	var up: = cb.y.normalized()
	var fwd: = - cb.z.normalized()
	var pulse: = 0.55 + 0.35 * sin(_t * 6.6)
	var radius: float = OUTLINE_PX * float(spr.pixel_size) * (1.0 + 0.4 * sin(_t * 6.6)) * _strength
	var jitter: = right * (sin(_t * 70.0) * radius * 0.6 if int(_t * 3.3) % 3 == 0 else 0.0)
	for i in _copies.size():
		var c: = _copies[i]
		for p in SYNC_PROPS:
			c.set(p, spr.get(p))
		c.texture = spr.texture
		var a: = float(i) / _copies.size() * TAU
		c.global_transform = spr.global_transform
		c.global_position += right * cos(a) * radius + up * sin(a) * radius + jitter + fwd * 0.12
		c.visible = _strength > 0.03
		var m: = c.material_override as ShaderMaterial
		m.set_shader_parameter("source_tex", spr.texture)
		m.set_shader_parameter("billboard_mode", spr.billboard)
		m.set_shader_parameter("tint_color", Color(tint.r, tint.g, tint.b, clampf(0.35 + pulse * 0.65, 0.0, 1.0) * clampf(_strength * 2.0, 0.0, 1.0)))
	_bubbles.amount_ratio = _strength
	_spark_t -= delta
	if _spark_t <= 0.0 and _strength > 0.2:
		_spark_t = randf_range(0.12, 0.3)
		var h: = _body_height()
		var at: = body.global_position + right * randf_range(-0.6, 0.6) * h + Vector3(0, randf_range(0.2, 1.0) * h, 0)
		Vfx.burst(at, Color(1.0, 0.9, 0.4) if randf() < 0.4 else tint.lightened(0.45), 4, 0.25, 1.4, 0.07, 180.0, Vector3.UP, Vector3.ZERO)


func _body_height() -> float:
	return body.look_height() if body.has_method("look_height") else 1.5



func fade_out(secs: float) -> void :
	_leaving = true
	var tw: = create_tween()
	tw.tween_property(self, "_strength", 0.0, secs)
	tw.tween_callback(queue_free)



func drain(secs: = 1.6) -> void :
	if _leaving or not is_instance_valid(body):
		return
	var h: = _body_height()
	for i in 12:
		var at: = body.global_position + Vector3(randf_range(-0.5, 0.5) * h, randf_range(0.3, 0.9) * h, randf_range(-0.2, 0.2) * h)
		Vfx.burst(at, tint.darkened(0.25), 3, 1.2, 1.6, 0.12, 25.0, Vector3.UP, Vector3(0, 0.6, 0))
	Vfx.shockwave(body.global_position, 1.6 * h, Color(0.7, 0.85, 1.0), 0.5 * h)
	fade_out(secs)



func into_ball(ball_pos: Vector3, secs: = 0.9) -> void :
	if _leaving or not is_instance_valid(body):
		return
	var h: = _body_height()
	for i in 14:
		var at: = ball_pos + Vector3(randf_range(-0.5, 0.5) * h, randf_range(0.3, 1.1) * h, randf_range(-0.2, 0.2) * h)
		var orb: = Vfx.flat_box(Vector3(0.12, 0.12, 0.12), Color(0.62, 0.12, 0.85, 0.95))
		Vfx.root().add_child(orb)
		orb.global_position = at
		var tw: = orb.create_tween()
		tw.tween_property(orb, "global_position", ball_pos, secs * randf_range(0.6, 1.0)).set_ease(Tween.EASE_IN)
		tw.tween_callback(orb.queue_free)
	fade_out(secs)
