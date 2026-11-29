extends Node3D








const TIERS: = 3
const RISE: = 0.92
const DEPTH: = 1.05
const WIDTH: = 27.0
const BACK_Z: = -10.15
const SPACING: = 0.86
const SPRITES: = ["npc_youngster", "npc_lass", "npc_camper", "npc_girl", "npc_super_nerd", 
	"npc_cooltrainer_f", "npc_black_belt", "npc_bug_catcher", "npc_kid", "npc_woman", 
	"npc_worker", "npc_gentleman", "npc_channeler", "npc_hiker"]
const BANNER_TEXT: = "@DaiganGames"

var _crowd: Array[Sprite3D] = []
var _home: Array[Vector3] = []
var _phase: Array[float] = []
var _rate: Array[float] = []

var _excitement: = 0.0
var _t: = 0.0
var _rng: = RandomNumberGenerator.new()
var _banner: Label
var _banner_x: = 0.0
var _banner_w: = 0.0


func _ready() -> void :
	_rng.seed = 7300
	add_to_group("daily_crowd")
	_build_stand()
	_build_crowd()
	_build_banners()
	Moves.hit_landed.connect(_on_hit_landed)
	Moves.move_missed.connect(_on_move_missed)


func _exit_tree() -> void :
	if Moves.hit_landed.is_connected(_on_hit_landed):
		Moves.hit_landed.disconnect(_on_hit_landed)
	if Moves.move_missed.is_connected(_on_move_missed):
		Moves.move_missed.disconnect(_on_move_missed)




func _tier_z(i: int) -> float:

	return BACK_Z + DEPTH * (TIERS - i - 0.5)


func _tier_top(i: int) -> float:
	return RISE * (i + 1)


func _build_stand() -> void :


	var backdrop: = MeshInstance3D.new()
	var board: = BoxMesh.new()
	board.size = Vector3(WIDTH, 7.0, 0.3)
	backdrop.mesh = board
	var dark: = StandardMaterial3D.new()
	dark.albedo_color = Color(0.11, 0.14, 0.2)
	dark.roughness = 0.9
	backdrop.material_override = dark
	backdrop.position = Vector3(0, 3.5, BACK_Z - 0.2)
	add_child(backdrop)
	var stone: = StandardMaterial3D.new()
	stone.albedo_color = Color(0.2, 0.24, 0.31)
	stone.roughness = 0.85
	var seat: = StandardMaterial3D.new()
	seat.albedo_color = Color(0.32, 0.4, 0.52)
	seat.roughness = 0.7
	for i in TIERS:

		var tier: = MeshInstance3D.new()
		var box: = BoxMesh.new()
		box.size = Vector3(WIDTH, _tier_top(i), DEPTH)
		tier.mesh = box
		tier.material_override = stone if i % 2 == 0 else seat
		tier.position = Vector3(0, _tier_top(i) * 0.5, _tier_z(i))
		add_child(tier)
		var body: = StaticBody3D.new()
		var shape: = CollisionShape3D.new()
		var box_shape: = BoxShape3D.new()
		box_shape.size = box.size
		shape.shape = box_shape
		body.add_child(shape)
		body.position = tier.position
		add_child(body)


func _build_crowd() -> void :
	var seats: Array = []
	var count: = 0
	for i in TIERS:
		var z: = _tier_z(i) + DEPTH * 0.28
		var y: = _tier_top(i)
		var n: = int(WIDTH / SPACING)
		for k in n:
			var x: = - WIDTH * 0.5 + SPACING * (k + 0.5) + _rng.randf_range(-0.12, 0.12)
			var s: = _spectator(String(SPRITES[_rng.randi_range(0, SPRITES.size() - 1)]))
			if s == null:
				continue
			s.position = Vector3(x, y, z + _rng.randf_range(-0.1, 0.1))
			s.flip_h = _rng.randf() < 0.5
			s.modulate = Color(1, 1, 1).lerp(Color(0.86, 0.92, 1.0), _rng.randf_range(0.0, 0.35))
			add_child(s)
			_crowd.append(s)
			_home.append(s.position)
			_phase.append(_rng.randf_range(0.0, TAU))
			_rate.append(_rng.randf_range(0.85, 1.6))
			seats.append(Vector3(x, _tier_top(i), z - 0.16))
			count += 1
	_build_seats(seats)


func _spectator(sheet: String) -> Sprite3D:
	var path: = "res://assets/sprites/%s.png" % sheet
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var s: = Sprite3D.new()
	s.texture = tex

	s.hframes = 3
	s.vframes = 4
	s.frame = 0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED


	s.centered = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.pixel_size = 1.46 / (float(tex.get_height()) / 4.0)
	return s




func _build_seats(_spots: Array) -> void :
	var dividers: Array[Transform3D] = []
	var red: = StandardMaterial3D.new()
	red.albedo_color = Color(0.62, 0.14, 0.15)
	red.roughness = 0.6
	for i in TIERS:
		var top: = _tier_top(i)
		var z: = _tier_z(i) + DEPTH * 0.1
		var bench: = MeshInstance3D.new()
		var seat: = BoxMesh.new()
		seat.size = Vector3(WIDTH, 0.1, 0.36)
		bench.mesh = seat
		bench.material_override = red
		bench.position = Vector3(0, top + 0.05, z)
		add_child(bench)
		var rail: = MeshInstance3D.new()
		var rest: = BoxMesh.new()
		rest.size = Vector3(WIDTH, 0.34, 0.07)
		rail.mesh = rest
		rail.material_override = red
		rail.position = Vector3(0, top + 0.19, z - 0.22)
		add_child(rail)

		var n: = int(WIDTH / SPACING)
		for k in n + 1:
			var x: = - WIDTH * 0.5 + SPACING * k
			dividers.append(Transform3D(Basis.IDENTITY, Vector3(x, top + 0.17, z - 0.06)))
	_build_dividers(dividers)


func _build_dividers(spots: Array[Transform3D]) -> void :
	if spots.is_empty():
		return
	var dark: = StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.09, 0.1)
	dark.roughness = 0.7
	var box: = BoxMesh.new()
	box.size = Vector3(0.05, 0.36, 0.46)
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var node: = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = dark
	add_child(node)




func _build_banners() -> void :
	var vp: = SubViewport.new()
	vp.size = Vector2i(1024, 20)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(vp)
	var bg: = ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.11)
	bg.size = Vector2(1024, 20)
	vp.add_child(bg)
	_banner = Label.new()
	_banner.text = (BANNER_TEXT + "  ·  ").repeat(6)
	_banner.add_theme_font_override("font", UiKit.pixel_font())
	_banner.add_theme_font_size_override("font_size", 14)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	_banner.position = Vector2(0, 2)
	vp.add_child(_banner)
	_banner_w = _banner.get_minimum_size().x
	var sprite: = Sprite3D.new()
	sprite.texture = vp.get_texture()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = WIDTH / 1024.0
	sprite.shaded = true
	sprite.no_depth_test = false

	sprite.position = Vector3(0, 0.3, BACK_Z + TIERS * DEPTH + 0.05)
	add_child(sprite)


func _process(delta: float) -> void :
	_animate_crowd(delta)
	if _banner != null:
		_banner_x -= delta * 34.0
		if _banner_w > 0.0 and _banner_x < - _banner_w / 6.0:
			_banner_x += _banner_w / 6.0
		_banner.position.x = _banner_x




func _animate_crowd(delta: float) -> void :
	_t += delta
	var heat: = _excitement
	_excitement = maxf(0.0, _excitement - delta * 0.5)
	var speed: = 1.0 + heat * 3.2
	var amp: = 0.028 + heat * 0.24
	for i in _crowd.size():
		var s: = _crowd[i]
		if not is_instance_valid(s):
			continue
		var f: = _rate[i] * speed
		var home: = _home[i]
		s.position.y = home.y + absf(sin(_t * f + _phase[i])) * amp
		s.rotation.z = sin(_t * f * 0.5 + _phase[i]) * (0.015 + heat * 0.1)




func _on_hit_landed(_user, target: Node, info: Dictionary) -> void :
	var dmg: = int(info.get("damage", 0))
	var eff: = float(info.get("eff", 1.0))
	if dmg <= 0 and eff != 0.0:
		return
	var crit: = bool(info.get("crit", false))
	var mine: = _is_players(target)
	if mine and not crit:
		_groan()
		return
	var big: = crit or eff > 1.0
	_cheer(1.0 if big else 0.45)
	Audio.play_at("sfx/crowd/cheer_big" if big else "sfx/crowd/cheer_light", 
		global_position + Vector3(0, 2, -3), 2.0 if big else -4.0)


func _on_move_missed(_user, _target, _move) -> void :
	_cheer(0.3)


func _is_players(body: Node) -> bool:
	if body == null:
		return false
	if body.is_in_group("player"):
		return true
	var owner_id: Variant = body.get("owner_id")
	if owner_id != null:
		return String(owner_id) == ""
	return false


func _cheer(strength: float) -> void :
	_excitement = minf(1.5, _excitement + strength)


func _groan() -> void :
	Audio.play_at("sfx/crowd/groan", global_position + Vector3(0, 2, -3), -2.0)
	_excitement = maxf(0.0, _excitement - 0.6)
