extends Control

const LAUNCH: = 0.12
const BURST: = 0.65
const FULL: = 1.35
const END: = FULL + 5.0
const FADE: = 0.7
var powder_status: = "poison"

var drop: = false
var palette: Array[Color] = [Color("ce9cdb"), Color("a16ab9"), Color("dcc1d7"), Color("86479f")]
var user: Node3D
var arena: = Rect2()
var age: = 0.0
var origin: = Vector3.ZERO
var apex: = Vector3.ZERO
var height: = 1.0
var mist: ImageTexture
var grains: Array[Vector4] = []
var patches: Array[Vector3] = []

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if powder_status == "cure":
		palette = [Color("bfe5b4"), Color("7eb99c"), Color("f5e8b4"), Color("73997e")]
	elif powder_status == "sleep":
		palette = [Color("c2e4aa"), Color("8fbcad"), Color("e4efce"), Color("6f9e91")]
	elif powder_status == "paralysis":
		palette = [Color("f0d47e"), Color("c4a04b"), Color("f9ebba"), Color("a88846")]
	elif powder_status == "scent":
		palette = [Color("edb5ce"), Color("c482a3"), Color("f5dce4"), Color("ab7198")]
	var mist_color: = Color(0.62, 0.32, 0.7)
	if powder_status == "cure":
		mist_color = Color(0.43, 0.65, 0.5)
	elif powder_status == "sleep":
		mist_color = Color(0.48, 0.68, 0.59)
	elif powder_status == "paralysis":
		mist_color = Color(0.73, 0.59, 0.28)
	elif powder_status == "scent":
		mist_color = Color(0.74, 0.44, 0.59)
	var image: = Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in range(96):
		for x in range(96):
			var radius: = Vector2(x - 47.5, y - 47.5).length() / 48.0
			var alpha: = pow(maxf(0.0, 1.0 - radius), 1.5)
			image.set_pixel(x, y, Color(mist_color, alpha))
	mist = ImageTexture.create_from_image(image)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 731
	for i in range(62):

		patches.append(Vector3((float(i % 9) + rng.randf_range(0.1, 0.9)) / 9.0, rng.randf_range(0.35, 1.2), (float(i / 9) + rng.randf_range(0.1, 0.9)) / 7.0))
	for i in range(3400):
		grains.append(Vector4(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf(), rng.randf()))
	height = user.look_height()
	origin = user.global_position - user.aim_dir() * height * 0.22 + Vector3.UP * height * 0.8
	var center: = arena.get_center()
	apex = Vector3(center.x, origin.y + height * 1.2, center.y)
	if drop:
		apex = user.global_position + Vector3.UP * height * 0.5
		age = BURST - 0.1

func spread() -> float:
	return 1.0 - pow(1.0 - clampf((age - BURST) / (FULL - BURST), 0.0, 1.0), 3.0)

func covers(at: Vector3) -> bool:
	if age < BURST or age >= END:
		return false
	var center: = arena.get_center()
	var half: = arena.size * 0.5 * spread()
	return absf(at.x - center.x) <= half.x and absf(at.z - center.y) <= half.y

func _process(delta: float) -> void :
	var battle = get_node("/root/Battle")
	if not is_instance_valid(user) or not battle.in_battle:
		queue_free()
		return
	age += delta * battle.fight_speed()
	if age >= END + FADE:
		queue_free()
		return
	queue_redraw()

func _dot(camera: Camera3D, at: Vector3, radius: float, col: Color) -> void :
	if camera.is_position_behind(at):
		return
	var screen: = camera.unproject_position(at)
	var edge: = camera.unproject_position(at + camera.global_basis.x * radius)
	draw_circle(screen, maxf(1.0, screen.distance_to(edge)), col)

func _draw() -> void :
	var camera: = get_viewport().get_camera_3d()
	if camera == null:
		return
	if not drop and age >= LAUNCH and age < BURST:
		var p: = (age - LAUNCH) / (BURST - LAUNCH)
		var at: = origin.lerp(apex, p) + Vector3.UP * height * 0.8 * sin(p * PI)
		for j in range(1, 6):
			_dot(camera, at - (apex - origin).normalized() * j * height * 0.06, height * (0.1 - j * 0.013), Color(palette[1], 0.12))
		_dot(camera, at, height * 0.135, palette[0] if powder_status != "poison" else Color("bb81d2"))
		_dot(camera, at + Vector3.UP * height * 0.05, height * 0.05, palette[2] if powder_status != "poison" else Color("eed4e6"))
	if age < BURST:
		return
	var p: = spread()
	var fade: = 1.0 - clampf((age - END) / FADE, 0.0, 1.0)
	var age_burst: = age - BURST
	var screen_h: = camera.unproject_position(apex).distance_to(camera.unproject_position(apex + camera.global_basis.x * height))

	for k in range(patches.size()):
		var center: = _patch(k, p)
		if camera.is_position_behind(center):
			continue
		var pos: = camera.unproject_position(center)
		var radius: = minf(arena.size.x, arena.size.y) * (0.1 + float(k % 5) * 0.012) * (0.3 + 0.7 * p)
		var pixels: = pos.distance_to(camera.unproject_position(center + camera.global_basis.x * radius))
		draw_texture_rect(mist, Rect2(pos - Vector2.ONE * pixels, Vector2.ONE * pixels * 2.0), false, Color(1, 1, 1, fade * 0.22))
	for i in range(grains.size()):
		var grain: = grains[i]
		var k: = i % patches.size()
		var at: = _patch(k, p)
		at.x += grain.x * arena.size.x * 0.12 * p
		at.z += grain.y * arena.size.y * 0.12 * p
		at.y += (grain.z - 0.5) * height * 0.6 * p + sin(age + float(i)) * height * 0.02
		if camera.is_position_behind(at):
			continue
		var pos: = camera.unproject_position(at)
		var size: = maxf(1.4, screen_h * (0.01 + grain.z * 0.028))
		var col: = palette[i % 4]
		col.a = fade * (0.12 + grain.w * 0.45)
		draw_rect(Rect2(pos, Vector2(size, size * 0.6)), col)
		if i % 7 == 0:
			draw_rect(Rect2(pos + Vector2(size * 0.3, - size * 0.4), Vector2(size * 0.5, size * 1.3)), col)

	if age_burst < 1.0:
		var pr: = clampf(age_burst / 0.75, 0.0, 1.0)
		for l in range(6):
			for j in range(85):
				var theta: = float(l) * PI / 3.0
				var dist: = height * (0.25 + float(j) * 0.007) * (1.0 - pow(1.0 - pr, 3.0))
				var offset: = Vector3(cos(theta), sin(theta) * 0.5, sin(theta)) * dist
				offset += Vector3(float(j % 11 - 5), float(j % 7 - 3), 0) * height * 0.025
				if not camera.is_position_behind(apex + offset):
					var pos: = camera.unproject_position(apex + offset)
					draw_rect(Rect2(pos, Vector2.ONE * maxf(1.0, screen_h * 0.02)), Color(palette[0] if powder_status != "poison" else Color(0.75, 0.48, 0.83), (1.0 - pr) * 0.55))

func _patch(k: int, p: float) -> Vector3:
	var patch: = patches[k]
	var target: = Vector3(arena.position.x + patch.x * arena.size.x, patch.y * height, arena.position.y + patch.z * arena.size.y)
	var at: = apex.lerp(target, p)
	at.x += sin(age * 0.65 + float(k) * 1.8) * height * 0.12 * p
	at.z += cos(age * 0.85 + float(k)) * height * 0.07 * p
	at.y += sin(age * 0.8 + float(k)) * height * 0.06 * p
	return at
