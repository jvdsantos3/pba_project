extends Control

var user: Node3D
var age: = 0.0
const LIFE: = 1.4

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("cosmic_power_fx")

func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.alive():
		queue_free()
		return
	age += delta * user.combat.battle_speed()
	if age >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: Vector3 = user.sprite.global_position
	var bottom: = cam.unproject_position(feet)
	var top: = cam.unproject_position(feet + Vector3.UP * user.look_height())
	var h: = maxf(bottom.distance_to(top), 24.0)
	var centre: = bottom.lerp(top, 0.55)
	var color: = Color("e7d5ff")
	color.a = sin(clampf(age / LIFE, 0.0, 1.0) * PI)
	for i in 7:
		var angle: = float(i) * TAU / 7.0 + age * 4.0
		var at: = centre + Vector2(cos(angle) * h * 0.63, sin(angle) * h * 0.38)
		var r: = maxf(4.0, h * 0.15)
		for j in 10:
			var a: = float(j) * PI / 5.0 - PI * 0.5
			var b: = float(j + 1) * PI / 5.0 - PI * 0.5
			var ra: = r if j % 2 == 0 else r * 0.45
			var rb: = r if (j + 1) % 2 == 0 else r * 0.45
			draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a) * ra, at + Vector2.from_angle(b) * rb]), color)
