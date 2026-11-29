extends StaticBody3D













const TRAMPOLINE_BOOST: = 2.0


@export var pool: = Rect2()

@export var band: = 0.9

@export var height: = 0.12
@export var texture: Texture2D
var _built: = Rect2()


func _ready() -> void :
	add_to_group("trampoline")
	_build()


func _build() -> void :
	if not is_inside_tree() or pool.size.x <= 0.0 or pool.size.y <= 0.0:
		return
	if _built == pool and get_child_count() > 0:
		return
	_built = pool
	for c in get_children():
		c.queue_free()
	var mat: = StandardMaterial3D.new()
	if texture != null:
		mat.albedo_texture = texture
		mat.uv1_scale = Vector3(6, 6, 6)
	mat.albedo_color = Color(1, 1, 1) if texture != null else Color(0.72, 0.87, 0.95)
	var p: = pool.position
	var e: = pool.end
	var top: = height
	var depth: = height + 0.3
	var boxes: = [

		[(p.x - band + e.x + band) / 2.0, (p.y - band + p.y) / 2.0, e.x - p.x + band * 2.0, band], 
		[(p.x - band + e.x + band) / 2.0, (e.y + e.y + band) / 2.0, e.x - p.x + band * 2.0, band], 
		[(p.x - band + p.x) / 2.0, (p.y + e.y) / 2.0, band, e.y - p.y], 
		[(e.x + e.x + band) / 2.0, (p.y + e.y) / 2.0, band, e.y - p.y], 
	]
	for b in boxes:
		var cx: float = b[0]
		var cz: float = b[1]
		var sx: float = b[2]
		var sz: float = b[3]
		var cs: = CollisionShape3D.new()
		var sh: = BoxShape3D.new()
		sh.size = Vector3(sx, depth, sz)
		cs.shape = sh
		cs.position = Vector3(cx, top - depth / 2.0, cz)
		add_child(cs)
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(sx, depth, sz)
		bm.material = mat
		mi.mesh = bm
		mi.position = cs.position
		add_child(mi)
	collision_layer = 1 | 4
	collision_mask = 0





func bounce(body) -> void :
	if body == null:
		return
	var combat: Variant = body.get("combat")
	if combat != null and combat.has_method("start_slam_jump"):
		combat.start_slam_jump(TRAMPOLINE_BOOST, 1.0)
	elif body.has_method("bounce"):
		body.bounce(TRAMPOLINE_BOOST)
