extends RefCounted

static func build(parent: Node3D, definition: Dictionary, ground_y: float) -> Node3D:
	var root: = Node3D.new()
	root.name = "GardenWall_" + String(definition.id)
	parent.add_child(root)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color: = Color.html(String(definition.get("color", "#e5dcc6")))
	var height: = float(definition.get("height", 0.56))
	var width: = float(definition.get("width", 0.24))
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	var wall_courses: = int(definition.get("courses", 2))
	for segment in definition.segments:
		var a: = Vector2(float(segment[0][0]), float(segment[0][1]))
		var b: = Vector2(float(segment[1][0]), float(segment[1][1]))
		var length: = a.distance_to(b)
		if length < 0.02: continue
		var along: = (b - a).normalized()
		var count: = ceili(length / float(definition.get("stone_length", 0.65)))
		var stone: = length / count
		for course in wall_courses + 1:
			var course_h: = (height - 0.08) / wall_courses if course < wall_courses else 0.08
			var y: = ground_y + course_h * 0.5 + course * course_h if course < wall_courses else ground_y + height - 0.04

			var breaks: Array[float] = [0.0]
			for i in count:
				var joint: = (i + (0.5 if course == 1 else 1.0)) * stone
				if joint > 0 and joint < length - 0.005: breaks.append(joint)
			breaks.append(length)
			for i in breaks.size() - 1:
				var at: = a + along * (breaks[i] + breaks[i + 1]) * 0.5
				var span: = breaks[i + 1] - breaks[i] - 0.009
				var size: = Vector3(span, course_h - 0.009, width + (0.045 if course == wall_courses else 0)) if absf(along.x) > 0.5 else Vector3(width + (0.045 if course == wall_courses else 0), course_h - 0.009, span)
				_box(st, Vector3(at.x, y, at.y), size, color.darkened(0.012 * ((i + course) % 3)))
		var center: = (a + b) * 0.5
		var shape: = BoxShape3D.new()
		shape.size = Vector3(length, height, width) if absf(along.x) > 0.5 else Vector3(width, height, length)
		var cs: = CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(center.x, ground_y + height * 0.5, center.y)
		body.add_child(cs)
	var post_height: = float(definition.get("post_height", 0.75))
	var courses: = ceili((post_height - 0.07) / 0.24)
	var course_height: = (post_height - 0.07) / courses
	for p in definition.get("posts", []):
		for course in courses:
			_box(st, Vector3(float(p[0]), ground_y + course_height * (0.5 + course), float(p[1])), Vector3(0.32, course_height - 0.01, 0.32), color)
		_box(st, Vector3(float(p[0]), ground_y + post_height - 0.035, float(p[1])), Vector3(0.37, 0.07, 0.37), color)
	var mesh: = MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat: = ShaderMaterial.new()
	mat.shader = preload("res://shaders/garden_stone.gdshader")
	mesh.material_override = mat
	root.add_child(mesh)
	return root

static func _box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void :
	for n in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var normal: Vector3 = n
		var u: = Vector3.RIGHT if absf(normal.y) > 0.5 else Vector3.UP
		var v: = normal.cross(u)
		var c: = center + normal * size * 0.5
		var points: = [c - u * size * 0.5 - v * size * 0.5, c + u * size * 0.5 - v * size * 0.5, c + u * size * 0.5 + v * size * 0.5, c - u * size * 0.5 + v * size * 0.5]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_normal(normal)
			st.set_color(color)
			st.add_vertex(points[i])
