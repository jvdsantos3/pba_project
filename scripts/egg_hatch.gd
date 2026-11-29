extends Node3D









const SHEET: = preload("res://assets/sprites/egg_sheet.png")
const GLOW: = preload("res://assets/evolution/glow.png")

const FRAME: = 64.0

const PIXEL: = 0.02

const T_CRACK1: = 1.6
const T_CRACK2: = 3.2
const T_SPLIT: = 4.6
const T_BURST: = 5.6
const AHEAD: = 1.6

signal cracked

var _t: = 0.0
var _egg: Sprite3D
var _frames: Array[AtlasTexture] = []
var _glow: Sprite3D
var _light: OmniLight3D
var _running: = false
var _spot: = Vector3.ZERO


static func begin(player: Node3D) -> Node3D:
	var h: Node3D = load("res://scripts/egg_hatch.gd").new()
	player.get_parent().add_child(h)
	var spot: Vector3 = player.global_position + player.facing_vector() * AHEAD
	spot.y = Transitions.ground_y(spot, player.global_position.y)
	h.global_position = spot
	h._spot = spot
	return h


func _ready() -> void :
	for i in 4:
		var a: = AtlasTexture.new()
		a.atlas = SHEET
		a.region = Rect2(Vector2(FRAME * i, 0), Vector2(FRAME, FRAME))
		_frames.append(a)
	_egg = Sprite3D.new()
	_egg.texture = _frames[0]
	_egg.pixel_size = PIXEL
	_egg.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_egg.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_egg.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_egg.shaded = false
	_egg.position = Vector3(0, FRAME * PIXEL * 0.5 - 0.02, 0)
	add_child(_egg)
	_glow = Sprite3D.new()
	_glow.texture = GLOW
	_glow.pixel_size = 0.004
	_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.shaded = false
	_glow.transparent = true
	_glow.modulate = Color(1, 1, 0.9, 0)
	_glow.position = Vector3(0, 0.4, 0.05)
	_glow.no_depth_test = true
	add_child(_glow)
	_light = OmniLight3D.new()
	_light.light_color = Color(1, 0.97, 0.85)
	_light.light_energy = 0.0
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.7, 0)
	add_child(_light)



func crack() -> void :
	_running = true
	Audio.start_loop("egg_wobble", "sfx/evolution/evo_charge")
	await cracked


func _process(delta: float) -> void :
	if not _running:
		return
	_t += delta
	var stage: = 0 if _t < T_CRACK1 else (1 if _t < T_CRACK2 else 2)
	var amp: float = [3.0, 7.0, 12.0][stage]
	var hz: float = [2.5, 4.0, 6.5][stage]
	if _t < T_SPLIT:
		_egg.texture = _frames[stage]
		_egg.rotation_degrees.z = sin(_t * hz * TAU) * amp
	else:
		_egg.texture = _frames[3]
		_egg.rotation_degrees.z = 0.0

	var k: = clampf((_t - T_CRACK2) / (T_BURST - T_CRACK2), 0.0, 1.0)
	_light.light_energy = k * k * 9.0
	_glow.modulate.a = k * k
	_glow.scale = Vector3.ONE * (0.6 + k * 1.4)
	if _t >= T_BURST:
		_running = false
		_egg.visible = false
		Audio.stop_loop("egg_wobble")
		cracked.emit()



func reveal(slot: int) -> void :
	await Game._release_body(slot, Game.party[slot], _spot)
	var tw: = create_tween()
	tw.tween_property(_light, "light_energy", 0.0, 0.8)
	tw.parallel().tween_property(_glow, "modulate:a", 0.0, 0.8)
	await tw.finished
	queue_free()
