extends Control


var user: Node3D
var target: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("leer_rays")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(user) or not is_instance_valid(target) or not user.alive() or not target.alive():
		queue_free()
		return
	_t += delta * user.combat.battle_speed()
	if _t >= 0.12:
		queue_free()
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	if cam.is_position_behind(user.global_position) or cam.is_position_behind(target.global_position):
		return
	var feet: = cam.unproject_position(user.sprite.global_position)
	var head: = cam.unproject_position(user.sprite.global_position + Vector3.UP * user.look_height() * user.sprite.scale.y)
	var foe_feet: = cam.unproject_position(target.sprite.global_position)
	var foe_head: = cam.unproject_position(target.sprite.global_position + Vector3.UP * target.look_height() * target.sprite.scale.y)
	var h: = absf(feet.y - head.y)
	var foe_h: = absf(foe_feet.y - foe_head.y)
	var a: = cam.unproject_position(Vfx._status_move_anchor(user, 0.76, 0.29))
	var direction: = (a - foe_feet.lerp(foe_head, 0.6)).normalized()
	var b: = foe_feet.lerp(foe_head, 0.6) + direction * foe_h * 0.19
	var alpha: = clampf((0.12 - _t) / 0.04, 0.0, 1.0)
	for eye in [-1.0, 1.0]:
		var start: = a + Vector2(0, eye * h * 0.045)
		var end: = b + Vector2(0, eye * foe_h * 0.045)
		draw_line(start, end, Color(0.98, 0.325, 0.42, alpha), maxf(2.0, h * 0.035), true)
		draw_line(start, end, Color(1.0, 0.91, 0.9, alpha), maxf(1.0, h * 0.012), true)
