extends Control

const WIND: = preload("res://assets/vfx/pmd/gust_wind.png")
const SAND: = preload("res://assets/vfx/pmd/sand_tomb_sand.png")
var user: Node3D
var target: Node3D
var aim: = Vector3.FORWARD
var move_id: = "gust"
var reach: = 5.4
var travel: = 0.18
var age: = 0.0
var generation: = 0
var _landed_age: = -1.0
var _landed_position: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("stream_sweep")
	generation = user.combat.prepare_gen


func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.alive() or not user.can_act()\
	or user.combat.prepare_gen != generation:
		queue_free()
		return
	age += delta * user.combat.battle_speed()
	if move_id == "sand_attack" and _landed_age < 0.0 and age >= _contact_time():
		_landed_position = _sweep_position()
		_landed_age = age
	if age >= travel * 1.18 or (_landed_age >= 0.0 and age - _landed_age >= travel * 0.18):
		queue_free()
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var p: = clampf(age / _contact_time(), 0.0, 1.0)
	var h: float = user.look_height()
	var at: = _sweep_position()
	if cam.is_position_behind(at):
		return
	var screen: = cam.unproject_position(at)
	var hp: = absf(cam.unproject_position(at + Vector3.UP * h).y - screen.y)
	var fade: = clampf((1.18 - age / travel) / 0.18, 0.0, 1.0)
	if _landed_age >= 0.0:
		fade = clampf(1.0 - (age - _landed_age) / (travel * 0.18), 0.0, 1.0)
	if move_id == "gust":
		_sheet(WIND, 48, mini(11, int(p * 12)), screen, hp * (1.15 + 0.45 * p), fade)
	else:
		var dir: Vector3 = (at - user.sprite.global_position).normalized()
		var back: = cam.unproject_position(at - dir * h * 0.12) - screen
		for j in range(2, -1, -1):
			_sheet(SAND, 32, mini(4, int(p * 4)), screen + back * j, 
				hp * (0.85 + 0.4 * p) * (1.0 - j * 0.12), fade * (1.0 - j * 0.24))


func _contact_time() -> float:
	if move_id != "sand_attack" or not is_instance_valid(target) or not target.alive():
		return travel
	var distance: = Vector2(target.global_position.x - user.global_position.x, 
		target.global_position.z - user.global_position.z).length()
	return maxf(travel * maxf(distance - 0.55, 0.0) / reach, 0.001)


func _sweep_position() -> Vector3:
	if _landed_age >= 0.0:
		return _landed_position
	var dir: = aim
	if is_instance_valid(target) and target.alive() and user.confusion_t <= 0.0:
		dir = target.global_position - user.global_position
		dir.y = 0.0
		dir = dir.normalized()
	var p: = clampf(age / travel, 0.0, 1.0)
	var h: float = user.look_height()
	var source: Vector3 = user.sprite.global_position + Vector3.UP * h * 0.68 + dir * 0.55
	var step: = reach * p
	if move_id == "sand_attack" and is_instance_valid(target) and target.alive():
		var distance: = Vector2(target.global_position.x - user.global_position.x, 
			target.global_position.z - user.global_position.z).length()
		step = minf(step, maxf(distance - 0.55, 0.0))
	var at: = source + dir * step

	if is_instance_valid(target) and target.alive():
		var distance: = Vector2(target.global_position.x - user.global_position.x, 
			target.global_position.z - user.global_position.z).length()
		var progress: = clampf(step / maxf(distance - 0.55, 0.01), 0.0, 1.0)
		var centre: Vector3 = target.sprite.global_position + Vector3.UP * target.look_height() * 0.6
		at.y = lerpf(source.y, centre.y, progress)
	return at


func _sheet(tex: Texture2D, frame_size: int, frame: int, at: Vector2, size: float, alpha: float) -> void :
	draw_texture_rect_region(tex, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), 
		Rect2(frame * frame_size, 0, frame_size, frame_size), Color(1, 1, 1, alpha))
