extends Control




const SHADER: = preload("res://shaders/hyper_plasma.gdshader")
const COLUMN_LIFE: = 0.55
const SKY_M: = 7.0

var user: Node3D
var target: Node3D
var body_h: = 1.0
var strike_in: = 2.2
var _t: = 0.0
var _beam: MeshInstance3D
var _mesh: = ImmediateMesh.new()
var _mat: = ShaderMaterial.new()
var _feet: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_future_sight")
	_feet = target.global_position
	_mat.shader = SHADER
	_mat.set_shader_parameter("mode", 1)
	_mat.set_shader_parameter("pixel_m", 0.04)
	_mat.set_shader_parameter("seed", randf() * 40.0)
	var pal: = {"hot": "#ffffff", "warm": "#f0e0ff", "mid": "#c79bff", "edge": "#8a4ad8", "glow": "#d8b8ff", "spark": "#f4e8ff"}
	for k in pal:
		var col: = Color(String(pal[k]))
		_mat.set_shader_parameter("col_" + String(k), Vector3(col.r, col.g, col.b))
	_beam = MeshInstance3D.new()
	_beam.mesh = _mesh
	_beam.material_override = _mat
	_beam.top_level = true
	_beam.visible = false
	get_node("/root/Vfx").root().add_child(_beam)


func _exit_tree() -> void :
	if is_instance_valid(_beam):
		_beam.queue_free()


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > strike_in + COLUMN_LIFE + 0.3 or not is_instance_valid(target):
		queue_free()
		return
	if is_instance_valid(target) and target.alive():
		_feet = target.global_position
	_update_column()
	queue_redraw()


func _update_column() -> void :
	var cam: = get_viewport().get_camera_3d()
	_mesh.clear_surfaces()
	var fl: = _t - (strike_in - 0.1)
	_beam.visible = fl >= 0.0 and fl < COLUMN_LIFE and cam != null
	if not _beam.visible:
		return
	var h: = maxf(body_h, 0.3)
	var bw: = 0.9 * maxf(h, 0.6)
	var head: = clampf(fl / 0.12, 0.0, 1.0)
	var tail: = clampf((fl - 0.3) / 0.25, 0.0, 1.0)
	var base: = _feet + Vector3(0, 0.05, 0)
	var top: = base + Vector3.UP * SKY_M
	var view: = cam.global_position - base
	var side: = Vector3.UP.cross(view).normalized() * (bw * 1.45 * 0.5)
	_mat.set_shader_parameter("size_m", Vector2(SKY_M, bw * 1.45))
	_mat.set_shader_parameter("t", fl)
	_mat.set_shader_parameter("head", head)
	_mat.set_shader_parameter("tail", tail)
	_mat.set_shader_parameter("beam_w", bw)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 2:

		var p: = top.lerp(base, float(i))
		_mesh.surface_set_uv(Vector2(float(i), 0.0))
		_mesh.surface_add_vertex(p + side)
		_mesh.surface_set_uv(Vector2(float(i), 1.0))
		_mesh.surface_add_vertex(p - side)
	_mesh.surface_end()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target) or cam.is_position_behind(_feet):
		return
	var feet: = cam.unproject_position(_feet)
	var hpx: = absf(cam.unproject_position(_feet + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 28.0))
	var c: = Vector2(feet.x, feet.y - hpx * 1.5)
	var a: = clampf(_t / 0.3, 0.0, 1.0) * (1.0 - clampf((_t - strike_in) / 0.25, 0.0, 1.0))
	if a <= 0.0:
		return

	for i in 20:
		var an: = float(i) / 20.0 * TAU + _t * 2.5
		var col: = Color("b070ff") if i % 3 != 0 else Color("e8d0ff")
		col.a = a
		draw_rect(Rect2((c + Vector2(cos(an) * hpx * 0.85, sin(an) * hpx * 0.28)).round() - Vector2(u, u) * 2.0, Vector2(u, u) * 4.0), col)
	for i in 12:
		var an: = - float(i) / 12.0 * TAU - _t * 3.3
		draw_rect(Rect2((c + Vector2(cos(an) * hpx * 0.48, sin(an) * hpx * 0.16)).round() - Vector2(u, u) * 1.5, Vector2(u, u) * 3.0), Color(1, 1, 1, a * 0.85))
