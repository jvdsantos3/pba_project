extends Control

const Pmd: = preload("res://scripts/vfx_pmd.gd")
signal mote_arrived(index: int, amount: int)

var radius: = 1.8
var shares: Array[int] = []
var gains: Array[int] = []
var arrived: Array[bool] = []
var source: Node3D
var body: Node3D
var anchor: = Vector3.ZERO
var height: = 1.0
var move: = ""
var age: = 0.0
var duration: = 1.4
var destination: = Vector3.ZERO
var flight: = 0.5
var _sheet: Texture2D

static func spawn(parent: Node, id: String, at: Vector3, h: float, target: Node3D = null) -> Control:
	var fx = load("res://scripts/vfx_moon.gd").new()
	fx.move = id
	fx.anchor = at
	fx.height = h
	fx.body = target
	fx.duration = 0.2 if id == "astonish" else (4.0 if id == "poison_powder" else (3.2 if id.ends_with("powder") or id == "stun_spore" else 1.4))
	var sheet: = {"stun_spore": "yellow", "poison_powder": "purple", "sleep_powder": "green"}
	if id == "confusion":
		fx._sheet = load("res://assets/vfx/pmd/puff_purple.png")
	if sheet.has(id):
		fx._sheet = load("res://assets/vfx/pmd/spores_rse_%s.png" % sheet[id])
	var layer: = CanvasLayer.new()
	layer.layer = 4
	parent.add_child(layer)
	layer.add_child(fx)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return fx

func _process(delta: float) -> void :
	age += delta * get_node("/root/Battle").fight_speed()
	if move == "drain":
		if not is_instance_valid(body) or not body.alive():
			get_parent().queue_free()
			return
		for i in shares.size():
			if not arrived[i] and age >= arrival_time(i):
				arrived[i] = true
				mote_arrived.emit(i, shares[i])
	if age >= duration or (body != null and not is_instance_valid(body)):
		get_parent().queue_free()
		return
	queue_redraw()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var at: Vector3 = body.sprite.global_position if is_instance_valid(body) else anchor
	if cam.is_position_behind(at):
		return
	var feet: = cam.unproject_position(at)
	var h: = feet.distance_to(cam.unproject_position(at + Vector3.UP * height))
	var centre: = feet - Vector2(0, h * 0.5)
	if move == "supersonic":
		var end: = cam.unproject_position(destination)
		var e: = Pmd.entry("wave_circle_white")
		var sd: = Vector2(end.x - feet.x, feet.y - end.y).normalized()
		var row: = Pmd._row(e, sd)
		var frames: = Pmd.frames("wave_circle_white", row, 0, 10, false)
		for i in 3:
			var p: = (age - i * 0.085) / maxf(flight, 0.01)
			if p < 0.0 or p > 1.0:
				continue
			var q: = 1.0 - pow(1.0 - p, 3.0)
			var pos: = feet.lerp(end, q)
			var size: = Vector2.ONE * h * 1.1
			var tex: = frames.get_frame_texture("play", mini(10, 3 + int(p * 8)))
			draw_texture_rect(tex, Rect2(pos - size * 0.5, size), false)
	elif move == "drain" and is_instance_valid(body):
		var start: = cam.unproject_position(anchor + Vector3.UP * height * 0.5)
		var end: = cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * 0.5)
		var hh: = absf(feet.y - cam.unproject_position(at + Vector3.UP * body.look_height()).y)
		for i in shares.size():
			var p: = (age - i * 0.12) / (0.65 + _rand(i + 300) * 0.17)
			if p < 0.0 or p > 1.0:
				continue
			var q: = pow(p, 1.7)
			var u: = 1.0 - q
			var side: = 1.0 if i % 2 else -1.0
			var c1: = start + Vector2((_rand(i + 20) * 1.6 - 0.8) * hh, side * hh * (0.65 + _rand(i + 30) * 0.8))
			var c2: = end + Vector2(signf(start.x - end.x) * hh * (0.2 + _rand(i + 40) * 1.2), - side * hh * (0.3 + _rand(i + 50) * 0.7))
			var pos: = u * u * u * start + 3.0 * u * u * q * c1 + 3.0 * u * q * q * c2 + q * q * q * end
			var size: = Vector2.ONE * hh * 0.22
			draw_texture_rect_region(_sheet, Rect2(pos - size * 0.5, size), Rect2(int(age * 24.0) % 12 * 32, 0, 32, 32))
		for i in shares.size():
			var t: = age - arrival_time(i)
			if not arrived[i] or t < 0.0 or t >= 0.3:
				continue
			_draw_heal(cam, hh, t)
	elif move == "heal" and is_instance_valid(body):
		_draw_heal(cam, h, age)
	elif move == "confusion":
		if age < 0.4:
			var size: = Vector2.ONE * h * 0.65
			draw_texture_rect_region(_sheet, Rect2(centre - size * 0.5, size), Rect2(mini(6, int(age * 18.0)) * 32, 0, 32, 32), Color(1, 1, 1, 1.0 - age / 0.4))
		var p: = clampf(age / 1.4, 0.0, 1.0)
		var squeeze: = 0.48 * pow(sin(PI * p), 0.65)
		var pts: = PackedVector2Array()
		for i in 100:
			var a: = i * 0.16 + age * 8.0
			var r: = h * (0.65 - 0.25 * sin(PI * p)) * i / 100.0
			pts.append(centre + Vector2(cos(a) * r * (1.0 - squeeze), sin(a) * r))
		draw_polyline(pts, Color(0.894, 0.702, 1.0, clampf((1.4 - age) / 0.3, 0.0, 1.0)), 2.0, true)
	elif move == "astonish":
		var p: = age / 0.2
		var side: = signf(cam.unproject_position(source.global_position).x - centre.x) if is_instance_valid(source) else -1.0
		var at_hit: = centre + Vector2(side * h * 0.3, 0)
		var pts: = PackedVector2Array()
		for i in 49:
			var a: = TAU * i / 48.0
			pts.append(at_hit + Vector2(cos(a) * h * (0.12 + 0.42 * p), sin(a) * h * 0.33))
		draw_polyline(pts, Color(0.427, 0.259, 0.498, 1.0 - p), 2.0, true)
		for i in 5:
			draw_rect(Rect2(at_hit + Vector2(cos(i * 1.25), sin(i * 1.25)) * h * 0.4, Vector2.ONE * maxf(2.0, h * 0.04)), Color(0.78, 0.55, 0.92, 1.0 - p))
	elif _sheet != null:
		var count: = int(ceil(PI * radius * radius * 10.0))
		_powder(cam, h, 0.0, count)
		if move == "poison_powder":
			_powder(cam, h, 2.2, count)

func _powder(cam: Camera3D, h: float, delay: float, count: int) -> void :
	for i in count:
		var p: = (age - delay - (i % 32) * 0.045) / 1.8
		if p < 0.0 or p > 1.0:
			continue
		var ground: = powder_offset(i, count, radius)
		var at_world: = anchor + ground + Vector3.UP * height * 1.95 * (1.0 - p)
		at_world += cam.global_basis.x * height * sin(p * 3.0 + i) * 0.1
		var at: = cam.unproject_position(at_world)
		var frame: = int((age + i * 0.03) * 18.0) % 8
		var size: = Vector2.ONE * h * 0.29
		draw_texture_rect_region(_sheet, Rect2(at - size * 0.5, size), Rect2(frame * 16, 0, 16, 16), Color(1, 1, 1, 0.85 * minf(1.0, minf(p * 8.0, (1.0 - p) * 6.0))))


static func powder_offset(i: int, count: int, r: float) -> Vector3:
	var radius_i: = r * sqrt((float(i) + 0.5) / float(count))
	var angle: = i * 2.399963229728653
	return Vector3(cos(angle), 0, sin(angle)) * radius_i

func arrival_time(i: int) -> float:
	return 0.65 + _rand(i + 300) * 0.17 + i * 0.12


func _rand(seed_i: int) -> float:
	var n: = sin(seed_i * 127.1 + 311.7) * 43758.5453
	return n - floor(n)



func _draw_heal(cam: Camera3D, hh: float, t: float) -> void :
	var p: = t / 0.3
	var e: = 1.0 - pow(1.0 - p, 3.0)
	var pts: = PackedVector2Array()
	var at_heal: = cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * 0.5)
	for j in 49:
		var a: = TAU * j / 48.0
		pts.append(at_heal + Vector2(cos(a) * hh * (0.18 + 0.45 * e), sin(a) * hh * (0.26 + 0.42 * e)))
	draw_polyline(pts, Color(0.725, 0.937, 0.588, 1.0 - p), 2.0, true)
	for j in 4:
		var a: = j * PI * 0.5
		var pos: = at_heal + Vector2(cos(a) * hh * 0.38, sin(a) * hh * 0.42 - hh * p * 0.2)
		draw_rect(Rect2(pos - Vector2.ONE * 2.0, Vector2.ONE * 4.0), Color(0.808, 1.0, 0.663, 1.0 - p))
