extends Node3D

var _window_cookie: Texture2D
const FLOOR: = preload("res://shaders/giovanni_floor.gdshader")
func _plane(size: Vector2, y: float, stone: bool) -> void :
	var mesh: = MeshInstance3D.new()
	var plane: = PlaneMesh.new();plane.size = size
	mesh.mesh = plane
	var mat: = ShaderMaterial.new();mat.shader = FLOOR;mat.set_shader_parameter("stone", stone)
	mesh.material_override = mat
	mesh.position.y = y
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
func _stone(at: Vector3, size: Vector2, index: int) -> MeshInstance3D:
	var st: = SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: = size.x * 0.5; var d: = size.y * 0.5; var b: = 0.07
	var ring: Array[Vector2] = [Vector2( - w + b, - d), Vector2(w - b, - d), Vector2(w, - d + b), Vector2(w, d - b), Vector2(w - b, d), Vector2( - w + b, d), Vector2( - w, d - b), Vector2( - w, - d + b)]
	for i in 8:
		var a: = Vector3(ring[i].x, 0.075, ring[i].y)
		var c: = Vector3(ring[(i + 1) % 8].x, 0.075, ring[(i + 1) % 8].y)
		var triangles: = [Vector3(0, 0.075, 0), c, a, a, c, Vector3(c.x, 0, c.z), a, Vector3(c.x, 0, c.z), Vector3(a.x, 0, a.z)]
		for j in range(0, triangles.size(), 3):
			for p in [triangles[j], triangles[j + 2], triangles[j + 1]]:
				st.set_uv(Vector2(p.x, p.z));st.add_vertex(p)
	st.generate_normals()
	var mesh: = MeshInstance3D.new();mesh.mesh = st.commit()
	var mat: = ShaderMaterial.new();mat.shader = FLOOR
	mat.set_shader_parameter("stone", true)
	mat.set_shader_parameter("block", true)
	mesh.material_override = mat;mesh.position = at
	add_child(mesh)
	return mesh
func _ready() -> void :
	_architecture()
	_plane(Vector2(28, 26), 0.006, true)
	_plane(Vector2(16, 12), 0.012, false)
	for i in 12:
		for z in [-6.36, 6.36]: _stone(Vector3(-7.7 + i * 1.4, 0.014, z), Vector2(1.36, 0.66), i)
	for i in 9:
		for x in [-8.42, 8.42]: _stone(Vector3(x, 0.014, -5.6 + i * 1.4), Vector2(0.66, 1.36), i)
	for x in [-5.8, 5.8]: _window_spot(Vector3(x, 3.2, -12.25), Vector3(x * 0.45, 0, -5))
	for side in [-1, 1]: _window_spot(Vector3(side * 13.1, 3.2, -2.5), Vector3(side * 5, 0, 0.5))
	for x in [-4.0, 4.0]:
		var fire: = Node3D.new();fire.position = Vector3(x, 1.17, -8.9);add_child(fire)
		var mat: = ShaderMaterial.new();mat.shader = preload("res://shaders/gym_flame.gdshader")
		for yaw in [0.0, PI * 0.5]:
			var mesh: = MeshInstance3D.new(); var quad: = QuadMesh.new();quad.size = Vector2(0.5, 0.8)
			mesh.mesh = quad;mesh.material_override = mat;mesh.rotation.y = yaw;fire.add_child(mesh)

func _window_spot(at: Vector3, target: Vector3) -> void :
	var light: = SpotLight3D.new()
	light.name = "WindowBeam"
	light.position = at
	light.light_color = Color(0.7, 0.81, 1.0)
	light.light_energy = 5.0
	light.spot_range = 20
	light.spot_angle = 30
	light.spot_attenuation = 0.65
	light.light_size = 0.35
	light.shadow_enabled = true
	if _window_cookie == null:
		var image: = Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var value: float = (1.0 - smoothstep(0.24, 0.37, absf(x / 63.0 - 0.5))) * (1.0 - smoothstep(0.38, 0.49, absf(y / 63.0 - 0.5)))
				image.set_pixel(x, y, Color(value, value, value, 1))
		_window_cookie = ImageTexture.create_from_image(image)
	light.light_projector = _window_cookie
	add_child(light)
	light.look_at(to_global(target), Vector3.UP)

func _masonry_box(at: Vector3, size: Vector3, material: Material, name_hint: String) -> MeshInstance3D:
	var mesh: = MeshInstance3D.new(); var shape: = BoxMesh.new();shape.size = size
	mesh.mesh = shape;mesh.position = at;mesh.material_override = material;mesh.name = name_hint
	add_child(mesh);return mesh

func _architecture() -> void :
	var shell: = get_parent().get_node("Room/_Generated")

	for mesh in shell.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is BoxMesh and mesh.mesh.size.y > 4.5 and mesh.mesh.size.x < 0.4 and mesh.mesh.size.z > 20: mesh.hide()
		if mesh.material_override is ShaderMaterial:
			var material: ShaderMaterial = mesh.material_override
			var texture = material.get_shader_parameter("albedo_tex")
			if texture is Texture2D and texture.resource_path.ends_with("viridian_gym_brick.png"):
				material.set_shader_parameter("tiles_per_meter", 0.21)
				material.set_shader_parameter("levels", 128.0)
				material.set_shader_parameter("noise_amount", 0.015)
	var brick: = ShaderMaterial.new();brick.shader = preload("res://shaders/interior_surface.gdshader")
	brick.set_shader_parameter("albedo_tex", load("res://assets/textures/interior/viridian_gym_brick.png"))
	brick.set_shader_parameter("tiles_per_meter", 0.21)
	brick.set_shader_parameter("levels", 128.0)
	brick.set_shader_parameter("noise_amount", 0.015)
	var rng: = RandomNumberGenerator.new();rng.seed = 8071
	for side in [-1, 1]:
		_masonry_box(Vector3(side * 14.0, 2.5, -3.75), Vector3(0.4, 5, 18.5), brick, "StandingWall")
		var heights: = [5.0, 4.8, 4.5, 4.1, 3.0, 2.6, 2.4, 1.5, 0.9, 1.2, 0.75, 0.55, 0.85, 1.05]
		for i in heights.size():
			var h: float = heights[i]
			_masonry_box(Vector3(side * 14.0, h * 0.5, 5.5 + (i + 0.5) * 7.5 / 14), Vector3(0.4, h, 7.5 / 14 + 0.005), brick, "BrokenWall")
		for i in 22:
			var width: = rng.randf_range(0.3, 0.62); var height: = rng.randf_range(0.12, 0.22)
			var at: = Vector3(side * (12.7 + rng.randf_range( - 0.9, 0.65)), height * 0.5, 8.7 + rng.randf_range(-1.7, 1.8))
			var mesh: = _masonry_box(at, Vector3(width, height, rng.randf_range(0.18, 0.3)), brick, "MasonryDebris")
			mesh.rotation.y = rng.randf_range( - PI, PI)
		for i in 4:
			var stone: = _stone(Vector3(side * (11.7 + i * 0.33), 0.01, 7.2 + i * 0.65), Vector2(0.65, 0.42), i)
			stone.rotation.y = rng.randf_range(-1, 1)
	for at in [Vector3(-4.1, 0.01, -3.7), Vector3(4.1, 0.01, 3.5)]:
		var stone: = _stone(at, Vector2(0.55, 0.4), 0);stone.rotation.y = 0.6

func _process(_delta: float) -> void :
	var time: = Time.get_ticks_msec() * 0.001
	for i in 2:
		var light: = get_parent().get_node_or_null("Lamp" + str(i + 2)) as OmniLight3D
		if light != null: light.light_energy = 3.2 * (0.95 + 0.04 * sin(time * 5.1 + i * 2) + 0.02 * sin(time * 11.3 + i))
