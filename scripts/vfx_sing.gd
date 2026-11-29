extends Control

const NOTES: = preload("res://assets/vfx/pmd/music_notes.png")
const FRAMES: = [2, 16, 29]
const LIFE: = 0.8
var body: Node3D
var age: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("sing_notes_fx")

func _process(delta: float) -> void :
	if not is_instance_valid(body) or not body.alive():
		queue_free()
		return
	age += delta * body.combat.battle_speed()
	if age >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(body) or cam.is_position_behind(body.global_position):
		return
	var feet: Vector3 = body.sprite.global_position
	var bottom: = cam.unproject_position(feet)
	var head: = cam.unproject_position(feet + Vector3.UP * body.look_height() * body.sprite.scale.y)
	var h: = maxf(bottom.distance_to(head), 24.0)
	var size: = maxf(12.0, h * 0.3)
	var alpha: = clampf(minf(age / 0.08, (LIFE - age) / 0.2), 0.0, 1.0)
	for i in 3:
		var p: = head + Vector2((i - 1) * h * 0.32, - h * (0.2 + age * 0.25) + sin(age * 6.0 + i * 1.5) * h * 0.07)
		draw_texture_rect_region(NOTES, Rect2(p - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(FRAMES[i] * 16, 0, 16, 16), Color(1, 1, 1, alpha))
