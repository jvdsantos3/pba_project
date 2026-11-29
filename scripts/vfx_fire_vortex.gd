extends Node3D





const SHEET: = preload("res://assets/vfx/pmd/flamethrower.png")
const FLAMES: = 20
const RADIUS: = 0.75
const TURN: = 2.6
const FRAME_PX: = 54.0
const BASE_M: = 0.5

var follow: Node3D
var state: Dictionary = {}
var life: = 10.0
var _age: = 0.0
var _released_at: = -1.0
var _sprites: Array = []


func _ready() -> void :
	for i in FLAMES:
		var s: = Sprite3D.new()
		s.texture = SHEET
		s.hframes = 12
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.transparent = true
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.visible = false
		add_child(s)
		_sprites.append(s)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if not is_instance_valid(follow) or _age > life + 0.4:
		queue_free()
		return
	if _released_at < 0.0 and bool(state.get("released", false)):
		_released_at = _age
	var env: = smoothstep(0.0, 0.4, _age) * (1.0 - smoothstep(life - 1.0, life, _age))
	if _released_at >= 0.0:
		env *= 1.0 - smoothstep(_released_at, _released_at + 0.35, _age)
		if _age > _released_at + 0.4:
			queue_free()
			return
	var c: = follow.global_position
	for i in FLAMES:
		var s: Sprite3D = _sprites[i]
		var h: = fposmod(float(i) / FLAMES + _age * 0.18, 1.0)
		var ang: = float(i) * 2.399 + TURN * _age + h * 5.2
		var rr: = RADIUS * (1.05 - 0.5 * h)
		var a: = env * 0.9 * smoothstep(0.0, 0.12, h) * (1.0 - smoothstep(0.75, 1.0, h))
		s.visible = a > 0.02
		s.global_position = c + Vector3(cos(ang) * rr, 0.05 + h * 1.25, sin(ang) * rr)
		s.pixel_size = BASE_M * (1.0 - 0.35 * h) / FRAME_PX
		s.frame = 2 + int(_age * 18.0 + float(i) * 1.26) % 3
		s.modulate = Color(1, 1, 1, a)
