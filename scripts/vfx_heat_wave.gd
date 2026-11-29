extends Control


const TEX: = preload("res://assets/vfx/pmd/heat_wave_volume.png")
const HEAT_SHADER: = preload("res://shaders/heat_volume.gdshader")
var user: Node3D
var _had_target: = false
var target: Node3D
var aim: = Vector3.FORWARD
var reach: = 10.4
var travel: = 0.4
var duration: = 1.0
var _ground_reach: = 10.4
var tick: = 0.25
var tell: = false
var reaction: = false
var final: = false
var generation: = 0
var age: = 0.0
var ended: = -1.0
var waves: Array[float] = [0.0]
var _volume: Control
var _view: SubViewport
var _surface: TextureRect
var _glow: TextureRect
var _glow_mat: ShaderMaterial
var _mat: ShaderMaterial
var _mouth: = Vector3.ZERO
var _end: = Vector3.ZERO
var _feet: = Vector3.ZERO
var _heading: = Vector3.FORWARD
var _height: = 1.0

func _ready() -> void :
	_had_target = is_instance_valid(target)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("heat_wave_reaction" if reaction else "heat_wave")
	if reaction:
		material = get_node("/root/Vfx").silhouette_canvas_material()
	generation = user.combat.prepare_gen
	if not tell and not reaction:


		_view = SubViewport.new()
		_view.transparent_bg = true
		_view.disable_3d = true
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_view)
		_volume = Control.new()
		_volume.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_volume.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_volume.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_view.add_child(_volume)
		_volume.draw.connect(_draw_volume)
		_mat = ShaderMaterial.new()
		_mat.shader = HEAT_SHADER
		_surface = TextureRect.new()
		_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_surface.texture = _view.get_texture()
		_surface.material = _mat
		add_child(_surface)
		_glow = TextureRect.new()
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.texture = _view.get_texture()
		_glow_mat = ShaderMaterial.new()
		SpikeLog.mark("shader_new:vfx_heat_wave")
		var glow_shader: Shader = preload("res://scripts/perf/shader_cache.gd").of(HEAT_SHADER.code.replace("render_mode unshaded;", "render_mode unshaded, blend_add;"))
		_glow_mat.shader = glow_shader
		_glow.material = _glow_mat
		add_child(_glow)
	_sample()

func _sample() -> void :
	if not is_instance_valid(user) or (_had_target and not get_node("/root/Moves")._stream_target_live(target)):
		return
	_heading = get_node("/root/Moves")._stream_aim(user, aim, target)
	_height = user.look_height()
	_feet = user.global_position
	_mouth = user.sprite.global_position + Vector3.UP * _height * 0.72 + _heading * 0.55
	_end = _mouth + _heading * reach
	_ground_reach = reach
	if is_instance_valid(target) and target.alive():
		var distance: = Vector2(target.position.x - user.position.x, target.position.z - user.position.z).length()
		_ground_reach = minf(reach, distance * 1.05)
		if distance <= reach + 0.55:
			_end = _mouth + _heading * distance
			_end.y = target.sprite.global_position.y + target.look_height() * 0.5

func finish(cancelled: bool) -> void :
	if cancelled:
		queue_free()
	elif ended < 0.0:
		_sample()
		ended = age

func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return


	if not user.alive() or not user.combat.can_act(true) or user.combat.prepare_gen != generation:
		queue_free()
		return
	if tell and (user.combat.prepare_id != "heat_wave" or user.combat.prepare_t <= 0.0):
		queue_free()
		return
	if reaction and ( not is_instance_valid(target) or not target.alive()):
		queue_free()
		return
	age += delta * user.combat.battle_speed()
	if ended < 0.0:
		_sample()
	if reaction and age >= 0.3 or ended >= 0.0 and age - ended >= 0.22:
		queue_free()
		return
	if not tell and not reaction and ended < 0.0 and waves.size() < maxi(1, int(round(duration / tick))) and age >= waves.size() * tick:
		waves.append(waves.size() * tick)
	queue_redraw()
	if is_instance_valid(_volume):
		_volume.queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_mouth):
		return
	if reaction:
		if not is_instance_valid(target):
			return
		_draw_reaction(cam)
		return
	var mouth: = cam.unproject_position(_mouth)
	var h: = _hpx(cam, _mouth, _height)
	var fade: = 1.0 if ended < 0.0 else clampf(1.0 - (age - ended) / 0.22, 0.0, 1.0)
	var halo: = 0.0
	var g: = 1.0
	if tell:
		g = 1.0 - pow(user.combat.prepare_t / user.combat.prepare_total, 3.0)
		halo = g
	elif age < 0.4:
		halo = 0.8 * (1.0 - age / 0.4)
	if halo > 0.0:
		draw_arc(mouth, h * 0.42 * (1.25 - 0.25 * g), 0, TAU, 48, Color("ff8a2a") * Color(1, 1, 1, halo), maxf(1.5, h / 22.0), true)
		for i in 5:
			var a: = age / 0.22 + i * TAU / 5.0
			var at: = mouth + Vector2(cos(a), sin(a) * 0.8) * h * 0.5
			draw_rect(Rect2(at - Vector2.ONE * 1.5, Vector2.ONE * maxf(3, h / 14)), Color("ffd04a" if i % 2 else "fff6c8") * Color(1, 1, 1, halo))
	if tell:
		return

	for born in waves:
		var e: = age - born
		if e < 0.0 or e > 0.7:
			continue
		var p: = e / 0.7
		var r: = (1.0 - pow(1.0 - p, 3.0)) * _ground_reach
		for j in 3:
			var pts: = PackedVector2Array()
			for i in 41:
				var a: = -0.42 + 0.84 * i / 40.0
				var rr: float = r * (1.0 + 0.06 * sin(a * 7.0 + e * 12.0 * (1 if j < 2 else -1))) * [1.0, 0.93, 1.05][j]
				var world: Vector3 = _feet + _heading.rotated(Vector3.UP, a) * rr + Vector3.UP * _height * 0.18 * p
				pts.append(cam.unproject_position(world))
			var width: = maxf(4.0, h * (0.34 * (1.0 - p) + 0.05)) if j == 0 else maxf(1.5, h * 0.045)
			var col: = Color(["ff8a2a", "fff2c0", "ff4a20"][j], [0.7, 0.9, 0.7][j] * (1.0 - p) * fade)
			draw_polyline(pts, col, width, true)
	var axis: = (cam.unproject_position(_end) - mouth).normalized()
	var normal: = Vector2( - axis.y, axis.x)
	for i in 14:
		var q: = fposmod(age * 1.6 + i * 0.137, 1.0)
		var spread: = (sin(i * 78.233) * 0.5) * 0.5
		var d: = h * (0.4 + 4.3 * q)
		var at: = mouth + axis * d + normal * spread * d * 0.6 - Vector2(0, h * (0.3 * q * q + 0.2 * q))
		draw_rect(Rect2(at, Vector2.ONE * maxf(2, h / 18)), Color("ffd04a" if i % 2 else "ff7a2a", fade * (1.0 - q)))

func _draw_volume() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_mouth) or cam.is_position_behind(_end):
		_surface.hide()
		_glow.hide()
		return
	var mouth: = cam.unproject_position(_mouth)
	var end: = cam.unproject_position(_end)
	var axis: = (end - mouth).normalized()
	var normal: = Vector2( - axis.y, axis.x)
	var h: = _hpx(cam, _mouth, _height)
	var length: = mouth.distance_to(end) + h * 0.45

	var distance: = Vector2(_end.x - _mouth.x, _end.z - _mouth.z).length()
	var arrival: = travel * distance / maxf(reach, 0.001)
	var head: = length * minf(1.0, age / maxf(arrival, 0.001))
	var tail: = 0.0 if ended < 0.0 else length * clampf((age - ended) / 0.22, 0.0, 1.0)
	if head <= tail + 2:
		_surface.hide()
		_glow.hide()
		return
	_surface.show()
	_glow.show()
	var box: = Rect2(mouth, Vector2.ZERO).expand(end).grow(h * 0.9)
	box.position = box.position.floor()
	box.size = box.size.ceil()
	_view.size = Vector2i(box.size)
	_surface.position = box.position
	_surface.size = box.size
	_glow.position = box.position - Vector2(0, 2)
	_glow.size = box.size
	_volume.draw_set_transform( - box.position)
	for mat in [_mat, _glow_mat]:
		mat.set_shader_parameter("mouth", mouth - box.position)
		mat.set_shader_parameter("axis", axis)
		mat.set_shader_parameter("head", head)
		mat.set_shader_parameter("tail", tail)
		mat.set_shader_parameter("height_px", h)
	var slices: = []
	for i in 61:
		var u: = lerpf(tail, head, i / 60.0)
		var q: = u / length
		var centre: = mouth + axis * u + normal * sin(u * 0.04 - age * 10.0) * h * 0.05 * q - Vector2(0, h * (0.28 * q * q - 0.12 * q))
		var ry: = h * (0.08 + 0.5 * q)
		var rx: = ry * (0.6 + 0.4 * (1.0 - absf(axis.x)))
		slices.append({"at": centre + Vector2(0, ry * 0.35), "origin": centre, "rx": rx, "ry": ry})
	slices.sort_custom( func(a, b): return a.at.y < b.at.y if absf(a.at.y - b.at.y) > 1.0 else a.at.x > b.at.x)
	var fade: = 1.0 if ended < 0.0 else clampf(1.0 - (age - ended) / 0.22, 0.0, 1.0)
	_surface.modulate = Color(1, 1, 1, 0.88 * fade)
	_glow.modulate = Color(1, 1, 1, 0.3 * fade)
	for s in slices:
		var pts: = PackedVector2Array()
		var uv: = PackedVector2Array()
		for i in 48:
			var a: = TAU * i / 48.0
			var p: Vector2 = s.at + Vector2(cos(a) * s.rx, sin(a) * s.ry)
			pts.append(p)
			uv.append((p - s.origin + Vector2(age * 220 * h * 0.07, h * 1.6)) / Vector2(120, 32 * 0.9) / (h * 0.07))
		_volume.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, 0.9)]), uv, TEX)
		var uv2: = PackedVector2Array()
		for v in uv:
			uv2.append(v + Vector2(37.0 / 120.0, -7.0 / (h * 0.07 * 32.0 * 0.9)))
		_volume.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, 0.9)]), uv2, TEX)
		pts.append(pts[0])
		_volume.draw_polyline(pts, Color("ffe9a0", 0.08), 1.0, true)

func _draw_reaction(cam: Camera3D) -> void :
	var spr: Sprite3D = target.sprite
	if spr == null or spr.texture == null or cam.is_position_behind(spr.global_position):
		return
	var fw: = float(spr.texture.get_width()) / spr.hframes
	var fh: = float(spr.texture.get_height()) / spr.vframes
	var src: = Rect2((spr.frame % spr.hframes) * fw, (spr.frame / spr.hframes) * fh, fw, fh)
	var h: = _hpx(cam, spr.global_position, target.look_height())
	var ppm: float = h / target.look_height() * spr.pixel_size
	var size: Vector2 = Vector2(fw * spr.scale.x, fh * spr.scale.y) * ppm
	var centre: Vector2 = cam.unproject_position(spr.global_position) + Vector2(spr.offset.x * spr.scale.x, - spr.offset.y * spr.scale.y) * ppm
	if spr.flip_h:
		draw_set_transform(Vector2(centre.x * 2.0, 0), 0, Vector2(-1, 1))
	var q: = age / 0.3
	var dx: = (sin(q * 18.0) * 16.0 * (1.0 - q) + 8.0) * h / 76.0
	for side in [-1, 1]:
		draw_texture_rect_region(spr.texture, Rect2(centre - size * 0.5 + Vector2(dx * side, 0), size), src, Color("ff7828" if side > 0 else "ff3c28", 0.45 * (1.0 - q)))
	var flash: = age < (0.085 if final else 0.045)
	draw_texture_rect_region(spr.texture, Rect2(centre - size * 0.5, size), src, Color.WHITE if flash else Color("ff8c3c", 0.5 * (1.0 - q)))
	if spr.flip_h:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _hpx(cam: Camera3D, at: Vector3, h: float) -> float:
	return absf(cam.unproject_position(at + Vector3.UP * h).y - cam.unproject_position(at).y)
