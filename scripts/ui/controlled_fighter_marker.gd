extends Control


const CYAN: = Color(0.15, 0.95, 1.0)
const OUTLINE: = Color(0.025, 0.06, 0.1, 0.95)
var target: Node3D
var _feet: = Vector2.ZERO
var _head: = Vector2.ZERO

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 30

func _process(_delta: float) -> void :
	target = Battle.partner if is_instance_valid(Battle.partner) else null
	var camera: = get_viewport().get_camera_3d()
	visible = Battle.in_battle and not Battle._intro and not Battle._ending\
	and target != null and target.alive() and camera != null\
	and not camera.is_position_behind(target.global_position)
	if visible:
		_feet = camera.unproject_position(target.global_position) - global_position
		_head = camera.unproject_position(target.head_pos(0.12)) - global_position
	queue_redraw()

func _draw() -> void :
	if not visible:
		return

	draw_set_transform(_feet, 0, Vector2(1, 0.42))
	draw_arc(Vector2.ZERO, 23, 0, TAU, 48, OUTLINE, 10, true)
	draw_arc(Vector2.ZERO, 23, 0, TAU, 48, CYAN, 5, true)
	draw_set_transform(Vector2.ZERO)
	var arrow: = PackedVector2Array([_head + Vector2(-10, -18), _head + Vector2(10, -18), _head + Vector2(0, -5)])
	draw_colored_polygon(arrow, CYAN)
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), OUTLINE, 3, true)
