@tool
extends Node3D



enum Shape{BOX, CYLINDER, SPHERE, CONE}

@export var shape: Shape = Shape.BOX:
	set(v):
		shape = v
		_rebuild()
@export var size: = Vector3(1, 1, 1):
	set(v):
		size = v
		_rebuild()
@export var color: = Color(0.6, 0.45, 0.3):
	set(v):
		color = v
		_rebuild()
@export var texture: Texture2D:
	set(v):
		texture = v
		_rebuild()


@export var uv_fit: = false:
	set(v):
		uv_fit = v
		_rebuild()

@export var tex_scale: = 1.0:
	set(v):
		tex_scale = v
		_rebuild()

@export var unshaded: = false:
	set(v):
		unshaded = v
		_rebuild()

@export var emission: = 0.0:
	set(v):
		emission = v
		_rebuild()
@export var collide: = true:
	set(v):
		collide = v
		_rebuild()


@export var walkable_ground: = false


@export var hidden_by_flag: = ""



@export var fade_when_blocking: = false

const Props: = preload("res://scripts/world/props.gd")


func _ready() -> void :
	if not Engine.is_editor_hint() and hidden_by_flag != "":
		var g: = get_node_or_null("/root/Game")
		if g and g.flags.get(hidden_by_flag, false):
			queue_free()
			return


		if g:
			set_process(true)
	else:
		set_process(false)
	_build()
	if fade_when_blocking and not Engine.is_editor_hint():
		_register_fader()


func _process(_delta: float) -> void :
	if hidden_by_flag == "":
		set_process(false)
		return
	var g: = get_node_or_null("/root/Game")
	if g and g.flags.get(hidden_by_flag, false):
		queue_free()




func _register_fader() -> void :
	var mi: = get_node_or_null("_gen_mesh")
	if mi == null:
		return
	var rect: = Rect2(global_position.x - size.x / 2.0, global_position.z - size.z / 2.0, size.x, size.z)
	set_meta("geoms", [mi])
	set_meta("rect", rect)
	set_meta("height", size.y)
	Props.register_fader(self, rect)


func _rebuild() -> void :
	if is_inside_tree():
		_build()


func _build() -> void :
	for c in get_children():
		if String(c.name).begins_with("_gen"):
			remove_child(c)
			c.free()
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if texture:
		m.albedo_texture = texture
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if not uv_fit:
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(tex_scale, tex_scale, tex_scale)
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		if uv_fit and texture:
			m.emission_texture = texture
		m.emission_energy_multiplier = emission
	var mesh: Mesh
	match shape:
		Shape.BOX:
			if uv_fit:



				var q: = QuadMesh.new()
				if size.y <= 0.05 and size.z > 0.2:
					q.size = Vector2(size.x, size.z)
					q.orientation = PlaneMesh.FACE_Y
					q.center_offset = Vector3(0, size.y, 0)
				else:
					q.size = Vector2(size.x, size.y)
					q.center_offset = Vector3(0, 0, size.z / 2.0)
				mesh = q
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			else:
				var b: = BoxMesh.new()
				b.size = size
				mesh = b
		Shape.CYLINDER:
			var cy: = CylinderMesh.new()
			cy.top_radius = size.x / 2
			cy.bottom_radius = size.x / 2
			cy.height = size.y
			mesh = cy
		Shape.CONE:
			var co: = CylinderMesh.new()
			co.top_radius = 0.0
			co.bottom_radius = size.x / 2
			co.height = size.y
			mesh = co
		Shape.SPHERE:
			var sp: = SphereMesh.new()
			sp.radius = size.x / 2
			sp.height = size.y
			mesh = sp
	var mi: = MeshInstance3D.new()
	mi.name = "_gen_mesh"
	mi.mesh = mesh
	mi.material_override = m
	mi.position.y = size.y / 2
	add_child(mi)
	if collide:
		var sb: = StaticBody3D.new()
		sb.name = "_gen_body"
		if walkable_ground:
			sb.collision_layer = 1 | 4
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position.y = size.y / 2
		sb.add_child(cs)
		add_child(sb)
