extends Control


const TEX: = preload("res://assets/vfx/windup/compression_dust.png")
const GRASS: = preload("res://assets/vfx/windup/grass_clippings.png")
const RAIN: = preload("res://assets/vfx/windup/rain_splash.png")
const PathMask: = preload("res://scripts/world/terrain/path_mask.gd")
const Water: = preload("res://scripts/world/water.gd")
static var _path_masks: Dictionary = {}
var material_kind: = "dust"
var _tex: Texture2D = TEX
var body: Node3D
var generation: = 0
var turn: = false
var water: = false
var _frame_time: = 0.025


var _source_top: = 0.0
var _source_height: = 110.0
var size_mult: = 1.0
var _t: = 0.0
var anchor: = Vector3.ZERO

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor = body.global_position
	var weather: = get_tree().get_first_node_in_group("weather")
	var combat = body.get("combat")
	if water or (combat != null and combat.surface() != Water.Surface.GROUND):
		material_kind = "rain"
	elif weather != null and weather.type_at("rain", anchor) > 0.05:
		material_kind = "rain"
	else:
		var streamer: = get_tree().get_first_node_in_group("zone_streamer")
		if streamer != null:
			for id in streamer.loaded:
				var zone: Node = streamer.loaded[id]
				var world: = zone.get_node_or_null("World")
				if world == null:
					continue
				var rect: Array = world.data.get("rect", [])
				if rect.size() == 4 and _contains(rect, anchor):
					material_kind = terrain_kind(world.data, anchor, world.mask_dir)
					break
	_tex = GRASS if material_kind == "grass" else RAIN if material_kind == "rain" else TEX


static func _contains(rect: Array, pos: Vector3) -> bool:
	return Rect2(rect[0], rect[1], rect[2], rect[3]).has_point(Vector2(pos.x, pos.z))



static func terrain_kind(data: Dictionary, pos: Vector3, mask_dir: = PathMask.MASK_DIR) -> String:
	for entry in data.get("floor", []) + PathMask.paving_entries(data) + data.get("bridges", []):
		if _contains(entry.rect, pos):
			return "dust"
	for plateau in data.get("plateaus", []):
		if plateau.get("top", "") == "rock" and _contains(plateau.rect, pos)\
		and absf(pos.y - float(plateau.h)) < 0.5:
			return "dust"
	var levels: = PathMask.levels(PathMask.dirt_paths(data), func(x: float, z: float) -> float: return PathMask.height_at(data, x, z))
	var index: = 0
	for level in levels:
		var path: = PathMask.mask_file(String(data.get("id", "")), index, mask_dir)
		index += 1
		if absf(pos.y - float(level)) > 0.5:
			continue
		var area: = PathMask.bounds(levels[level])
		if not area.has_point(Vector2(pos.x, pos.z)):
			continue
		if not _path_masks.has(path):
			_path_masks[path] = PathMask.load_mask(path)
		var mask: Image = _path_masks[path]
		if mask != null:
			var uv: = (Vector2(pos.x, pos.z) - area.position) / area.size
			if mask.get_pixel(mini(int(uv.x * mask.get_width()), mask.get_width() - 1), mini(int(uv.y * mask.get_height()), mask.get_height() - 1)).r >= 0.5:
				return "dust"
	return "grass"

func _process(delta: float) -> void :
	if not is_instance_valid(body):
		queue_free()
		return


	var combat = body.get("combat")
	if turn:
		_t += delta * (combat.battle_speed() if combat != null else 1.0)
	elif combat == null or combat.prepare_gen != generation or combat.prepare_t <= 0.0:
		queue_free()
		return
	if _age() >= 6.0 * _frame_time:
		queue_free()
		return
	queue_redraw()

func _age() -> float:
	if turn:
		return _t
	return (1.0 - body.combat.prepare_t / body.combat.prepare_total) * 0.3

func _draw() -> void :
	if not is_instance_valid(body):
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var at: = cam.unproject_position(anchor)
	var up_h: float = body.look_height() if body.has_method("look_height") else 1.0
	var h: = at.distance_to(cam.unproject_position(anchor + Vector3.UP * up_h))
	var cw: = float(_tex.get_width()) / 6.0
	var w: = h * 1.5 * size_mult
	var hh: = w * _source_height / cw
	var side: float = 0.0 if turn else body._cam_side(body.aim_dir())
	var baseline: = 0.78 if material_kind == "dust" else 0.78 + 15.0 / 220.0
	var dst: = Rect2(at + Vector2( - w * 0.5 - side * 0.1 * h, - hh * baseline), Vector2(w, hh))
	var src: = Rect2(mini(5, int(maxf(_age(), 0.0) / _frame_time)) * cw, _source_top, cw, _source_height)
	draw_texture_rect_region(_tex, dst, src)
