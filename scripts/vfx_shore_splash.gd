extends Sprite3D

const ENTRY: = preload("res://assets/vfx/windup/shore_entry.png")
const EXIT: = preload("res://assets/vfx/windup/shore_exit.png")
var body: Node3D
var shore_kind: = "entry"
var size_mult: = 1.0
var anchor: = Vector3.INF
var _tex: Texture2D
var _t: = 0.0

func _ready() -> void :
	_tex = ENTRY if shore_kind == "entry" else EXIT
	if not anchor.is_finite():
		anchor = body.global_position
		anchor.y = body._water_surface_y()
	global_position = anchor


	texture = _tex
	hframes = 6
	pixel_size = body.look_height() * 1.8 * size_mult / (float(_tex.get_width()) / 6.0)
	offset.y = ((531.0 if shore_kind == "entry" else 515.0) - 220.0 - 165.0) * 0.5
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void :
	var combat = body.get("combat") if is_instance_valid(body) else null
	_t += delta * (combat.battle_speed() if combat != null else 1.0)
	if _t >= 0.24:
		queue_free()
	else:
		frame = mini(5, int(_t / 0.04))
