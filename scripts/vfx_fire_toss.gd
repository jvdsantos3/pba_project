extends Node3D



const FLAME: = preload("res://assets/vfx/pmd/flamethrower.png")
const BURST: = preload("res://assets/vfx/pmd/burned.png")
const FLIGHT: = 0.3

var from: = Vector3.ZERO
var to: = Vector3.ZERO
var _age: = 0.0
var _head: Sprite3D
var _trail: Array = []
var _burst: Sprite3D


func _ready() -> void :
	_head = _sprite(FLAME, 12, 0.5 / 54.0)
	for i in 5:
		_trail.append(_sprite(FLAME, 12, 0.4 / 54.0))
	_burst = _sprite(BURST, 12, 0.95 / 96.0)
	_burst.visible = false


func _sprite(tex: Texture2D, frames: int, px: float) -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = tex
	s.hframes = frames
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.pixel_size = px
	add_child(s)
	return s


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	var q: = clampf(_age / FLIGHT, 0.0, 1.0)
	_head.visible = q < 1.0
	_head.global_position = from.lerp(to, q) + Vector3(0, 0.2, 0)
	_head.frame = 2 + int(_age * 18.0) % 3
	for i in _trail.size():
		var s: Sprite3D = _trail[i]
		var qq: = q - 0.06 * float(i + 1)
		s.visible = qq > 0.0 and q < 1.0
		s.global_position = from.lerp(to, maxf(qq, 0.0)) + Vector3(0, 0.18, 0)
		s.frame = 2 + int(_age * 18.0 + i) % 3
		s.modulate = Color(1, 1, 1, 0.7 * (1.0 - float(i) / _trail.size()))
	if q >= 1.0:
		var e: = _age - FLIGHT
		_burst.visible = e < 0.6
		_burst.global_position = to + Vector3(0, 0.35, 0)
		_burst.frame = mini(11, int(e * 20.0))
		if e > 0.65:
			queue_free()
