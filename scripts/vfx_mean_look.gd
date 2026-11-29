extends Control

const EYE: = preload("res://assets/vfx/pmd/mean_look.png")
var target: Node3D
var art: = "eye"
var age: = 0.0
var ending: = -1.0
var anchor: = Vector2.ZERO
var height: = 24.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("mean_look_fx")

func flash() -> void :
	age = 0.0

func _process(delta: float) -> void :
	var battle: = get_node_or_null("/root/Battle")
	var dt: float = delta * (battle.fight_speed() if battle != null else 1.0)
	age += dt
	var active: bool = battle != null and battle.in_battle and is_instance_valid(target) and target.combat.mean_look_active()
	if not active and ending < 0.0:
		ending = 0.0
	if ending >= 0.0:
		ending += dt
		if ending >= 0.4:
			queue_free()
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if is_instance_valid(target) and target.sprite != null:
		if cam.is_position_behind(target.global_position):
			return
		var feet: Vector3 = target.sprite.global_position
		var p: = cam.unproject_position(feet)
		var head: = cam.unproject_position(feet + Vector3.UP * target.look_height())
		height = maxf(p.distance_to(head), 24.0)
		anchor = head + Vector2(0, - height * 0.7)
	if art == "wall":
		_draw_bars(cam)
		return
	var size: = height * 104.0 / 73.0
	var f: = mini(18, int(age * 20.0)) if age < 0.95 else 6
	var alpha: = 1.0 if ending < 0.0 else 1.0 - ending / 0.4
	draw_texture_rect_region(EYE, Rect2(anchor - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(f * 32, 0, 32, 32), Color(1, 1, 1, alpha))



func _draw_bars(cam: Camera3D) -> void :
	if not is_instance_valid(target) or target.sprite == null:
		return
	var feet: = cam.unproject_position(target.sprite.global_position)
	var h: = height
	var alpha: = 1.0 if ending < 0.0 else 1.0 - ending / 0.4
	var src = target.combat.mean_look_source
	var side: = -1.0
	if is_instance_valid(src) and not cam.is_position_behind(src.global_position):

		side = - signf(cam.unproject_position(src.global_position).x - feet.x)
		if side == 0.0:
			side = 1.0
	var rise: = 1.0 - pow(1.0 - clampf(age / 0.3, 0.0, 1.0), 3.0)
	var jolt: = sin(age * 60.0) * h * 0.04 * clampf(1.0 - age / 0.4, 0.0, 1.0) * (1.0 if age > 0.3 else 0.0)
	var w: = h * 0.42
	var wh: = h * 1.25 * rise
	var x: = feet.x + side * h * 0.62 + jolt
	var rect: = Rect2(x - w * 0.5, feet.y + h * 0.05 - wh, w, wh)
	draw_rect(rect, Color(0.24, 0.18, 0.38, 0.62 * alpha))

	var rows: = 5
	for r in range(1, rows):
		var y: = rect.position.y + rect.size.y * float(r) / float(rows)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0.7, 0.62, 0.95, 0.35 * alpha), 2.0)
	draw_line(Vector2(rect.position.x + w * 0.5, rect.position.y), Vector2(rect.position.x + w * 0.5, rect.position.y + rect.size.y / float(rows)), Color(0.7, 0.62, 0.95, 0.35 * alpha), 2.0)
	draw_rect(Rect2(rect.position.x, rect.position.y, w, maxf(3.0, h * 0.05)), Color(0.85, 0.8, 1.0, 0.9 * alpha))
	draw_rect(rect, Color(0.85, 0.8, 1.0, 0.7 * alpha), false, 2.0)
