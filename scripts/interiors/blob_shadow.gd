



const NAME: = "BlobShadow"
const ALPHA: = 0.34
static var _mat: StandardMaterial3D



static func _no_cast(n: Node) -> void :
	for c in n.get_children():
		if c is SpriteBase3D and (c as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is Node3D and c.name != NAME:
			_no_cast(c)

static func ensure(body: Node3D) -> void :
	_no_cast(body)
	if body.has_node(NAME):
		return
	var r: = 0.35
	var cs: = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if cs != null and cs.shape != null:
		if cs.shape is CapsuleShape3D:
			r = (cs.shape as CapsuleShape3D).radius
		elif cs.shape is SphereShape3D:
			r = (cs.shape as SphereShape3D).radius
		elif cs.shape is BoxShape3D:
			var s: = (cs.shape as BoxShape3D).size
			r = maxf(s.x, s.z) * 0.5
	var m: = MeshInstance3D.new()
	m.name = NAME
	var plane: = PlaneMesh.new()
	plane.size = Vector2.ONE * clampf(r * 2.6, 0.5, 2.2)
	m.mesh = plane
	m.material_override = _material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.0, 0.02, -0.12)
	body.add_child(m)

static func _material() -> StandardMaterial3D:
	if _mat == null:
		var g: = Gradient.new()
		g.set_color(0, Color(0.03, 0.03, 0.04, ALPHA))
		g.set_color(1, Color(0.03, 0.03, 0.04, 0.0))
		g.add_point(0.5, Color(0.03, 0.03, 0.04, ALPHA * 0.6))
		var t: = GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.disable_receive_shadows = true
		_mat.albedo_texture = t
	return _mat
