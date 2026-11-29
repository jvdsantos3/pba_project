extends Control

var body: Node3D
var generation: = 0
var _ms: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_revenge_tell")
	material = get_node("/root/Vfx").silhouette_canvas_material()

func _process(_delta: float) -> void :
	if not is_instance_valid(body) or not body.alive():
		queue_free()
		return
	var c = body.combat
	if c.prepare_gen == generation and c.prepare_id == "revenge" and c.revenge_bonus:
		_ms = (c.prepare_total - c.prepare_t) * 1000.0
	elif c.prepare_gen == generation + 1 and c.dash_t > 0 and c.dash_move.get("_revenge_bonus", false) and not c._dash_hit:
		_ms = (c.prepare_total + c.dash_total - c.dash_t) * 1000.0
	else:
		queue_free()
		return
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(body) or int(_ms / 60.0) % 2 == 0:
		return
	var spr: Sprite3D = body.sprite
	if spr == null or spr.texture == null:
		return
	var origin: = cam.unproject_position(spr.global_position)
	var ppm: = absf(cam.unproject_position(spr.global_position + Vector3.UP).y - origin.y) * spr.pixel_size
	var fw: = float(spr.texture.get_width()) / spr.hframes
	var fh: = float(spr.texture.get_height()) / spr.vframes
	var scale2: = Vector2(spr.scale.x, spr.scale.y) * ppm
	var dest: = Rect2(Vector2( - fw * 0.5, - fh * 0.5 - spr.offset.y) * scale2, 
		Vector2(fw, fh) * scale2)
	var source: = Rect2((spr.frame % spr.hframes) * fw, int(spr.frame / spr.hframes) * fh, fw, fh)
	draw_set_transform(origin + Vector2(spr.offset.x * scale2.x, 0), 0, Vector2(-1 if spr.flip_h else 1, 1))
	draw_texture_rect_region(spr.texture, dest, source, Color(1, 50.0 / 255, 40.0 / 255, 0.28))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
