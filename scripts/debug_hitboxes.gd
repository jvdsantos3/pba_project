extends MeshInstance3D




const SEG: = 32
var _im: = ImmediateMesh.new()
var _labels: = {}


func _ready() -> void :
	mesh = _im
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.render_priority = 10
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func _process(_dt: float) -> void :
	_im.clear_surfaces()
	var bodies: = _fighters()
	for k in _labels.keys():
		if not is_instance_valid(k) or not bodies.has(k):
			if is_instance_valid(_labels[k]):
				_labels[k].queue_free()
			_labels.erase(k)
	if bodies.is_empty():
		return
	_im.surface_begin(Mesh.PRIMITIVE_LINES)
	var partner = Battle.partner
	var foe = Battle.wild
	for b in bodies:
		var cs: = b.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if cs == null or not (cs.shape is CapsuleShape3D):
			continue
		var cap: = cs.shape as CapsuleShape3D
		var c: = cs.global_position
		var bot: Vector3 = Vector3(c.x, c.y - cap.height * 0.5, c.z)
		var top: Vector3 = Vector3(c.x, c.y + cap.height * 0.5, c.z)
		var col: = Color(0.2, 1.0, 0.3)
		_ring(bot + Vector3.UP * 0.02, cap.radius, col)
		_ring(top, cap.radius, col)
		for i in 4:
			var a: = TAU * i / 4.0
			var o: = Vector3(cos(a), 0, sin(a)) * cap.radius
			_line(bot + o, top + o, col)
		var txt: = "%s  r=%.2f m  x%.2f" % [b.species, cap.radius, b.cast_scale]
		if b == partner and is_instance_valid(foe):
			var reach: float = b.combat.reach_to(foe)
			var d: float = Vector2(b.global_position.x - foe.global_position.x, b.global_position.z - foe.global_position.z).length()

			var edge: float = reach - float(foe.body_radius())
			_ring(bot + Vector3.UP * 0.04, edge, Color(1.0, 0.85, 0.1) if d > reach else Color(1, 0.2, 0.2))
			txt += "\nreach %.0f cm  gap %.0f cm" % [(edge - cap.radius) * 100.0, (d - cap.radius - float(foe.body_radius())) * 100.0]
		_label(b, txt, top + Vector3.UP * 0.35)
	var r: Rect2 = Battle.arena_rect
	if r.size.x > 0.0:
		var y: float = (bodies[0] as Node3D).global_position.y + 0.05
		var p: = [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), 
			Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]
		for i in 4:
			_line(p[i], p[(i + 1) % 4], Color(0.2, 0.9, 1.0))
	_im.surface_end()


func _fighters() -> Array:
	var out: = []
	if not Battle.in_battle:
		return out
	for b in [Battle.partner, Battle.wild] + Battle.allies + Battle.extra_foes + Battle.guest_allies:
		if is_instance_valid(b) and not out.has(b):
			out.append(b)
	return out


func _ring(c: Vector3, r: float, col: Color) -> void :
	for i in SEG:
		var a0: = TAU * i / SEG
		var a1: = TAU * (i + 1) / SEG
		_line(c + Vector3(cos(a0), 0, sin(a0)) * r, c + Vector3(cos(a1), 0, sin(a1)) * r, col)


func _line(a: Vector3, b: Vector3, col: Color) -> void :
	_im.surface_set_color(col)
	_im.surface_add_vertex(a)
	_im.surface_set_color(col)
	_im.surface_add_vertex(b)


func _label(b: Node, txt: String, at: Vector3) -> void :
	var l: Label3D = _labels.get(b)
	if l == null or not is_instance_valid(l):
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.pixel_size = 0.0012
		l.font_size = 28
		l.outline_size = 8
		l.top_level = true
		add_child(l)
		_labels[b] = l
	l.text = txt
	l.global_position = at
