@tool
extends Node3D





@export_file("*.png") var texture: = "":
	set(v):
		texture = v
		_rebuild()

@export var height: = 0.45:
	set(v):
		height = v
		_rebuild()

@export var shadow: = true:
	set(v):
		shadow = v
		_rebuild()


@export var requires_flag: = ""

@export var hidden_by_flag: = ""


func _ready() -> void :
	if not Engine.is_editor_hint():
		var g: = get_node_or_null("/root/Game")
		if g != null:
			if requires_flag != "" and not g.flags.get(requires_flag, false):
				queue_free()
				return
			if hidden_by_flag != "" and g.flags.get(hidden_by_flag, false):
				queue_free()
				return
	_rebuild()


func _rebuild() -> void :
	if not is_inside_tree():
		return
	for c in get_children():
		remove_child(c)
		c.free()
	if texture.is_empty():
		return
	var tex: Texture2D = load(texture)
	if tex == null:
		push_warning("[sprite_prop] missing texture %s" % texture)
		return
	var s: = Sprite3D.new()
	s.name = "_gen_sprite"
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow\
	else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	s.pixel_size = height / maxf(1.0, float(tex.get_height()))
	s.position.y = height * 0.5
	add_child(s)
