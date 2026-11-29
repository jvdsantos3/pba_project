@tool
extends Node3D



const STEEL: = Color(0.227, 0.271, 0.376)
const DARK: = Color(0.34, 0.4, 0.52)
const YELLOW: = Color(1.0, 0.831, 0.0)
const TEX: = preload("res://assets/textures/interior/wall_gym.png")
const CAP: = Color(0.55, 0.6, 0.72)
const DECK_Y: = 0.02

@export var width: = 3.0
@export var length: = 9.0


@export var outer: = -1.0


func _ready() -> void :
	_rebuild()


func _rebuild() -> void :
	if not is_inside_tree():
		return
	for c in get_children():
		remove_child(c)
		c.free()
	_box("Deck", Vector3(width, 0.4, length), Vector3(0, DECK_Y - 0.2, 0), STEEL, true, 0.0, TEX)

	var deck_body: = get_node_or_null("DeckBody") as StaticBody3D
	if deck_body != null:
		deck_body.position.y = -0.2

	_box("RailN", Vector3(width, 1.0, 0.1), Vector3(0, DECK_Y + 0.5, - length / 2 + 0.05), DARK, true)
	_box("RailS", Vector3(width, 1.0, 0.1), Vector3(0, DECK_Y + 0.5, length / 2 - 0.05), DARK, true)
	_box("RailOuter", Vector3(0.1, 1.0, length), 
		Vector3(outer * (width / 2 - 0.05), DECK_Y + 0.5, 0), DARK, true)

	_box("CapN", Vector3(width, 0.06, 0.14), Vector3(0, DECK_Y + 1.03, - length / 2 + 0.05), CAP, false, 0.0)
	_box("CapS", Vector3(width, 0.06, 0.14), Vector3(0, DECK_Y + 1.03, length / 2 - 0.05), CAP, false, 0.0)
	_box("CapOuter", Vector3(0.14, 0.06, length), 
		Vector3(outer * (width / 2 - 0.05), DECK_Y + 1.03, 0), CAP, false, 0.0)

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box("Leg", Vector3(0.16, 1.4, 0.16), 
				Vector3(sx * (width / 2 - 0.25), -1.1, sz * (length / 2 - 0.35)), DARK)

	_box("Step", Vector3(0.08, 0.05, length - 0.3), 
		Vector3( - outer * (width / 2 - 0.04), DECK_Y + 0.01, 0), YELLOW, false, 1.4)


func _box(n: String, size: Vector3, pos: Vector3, color: Color, collide: = false, glow: = 0.0, 
		tex: Texture2D = null) -> void :
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if tex != null:
		m.albedo_color = Color(1.4, 1.45, 1.55)
		m.albedo_texture = tex
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	var mi: = MeshInstance3D.new()
	mi.name = n
	var bm: = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	if collide:
		var body: = StaticBody3D.new()
		body.name = n + "Body"
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.position = pos
		add_child(body)
