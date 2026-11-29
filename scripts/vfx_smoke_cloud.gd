extends Node3D





const SHEET: = preload("res://assets/vfx/pmd/smoke_black.png")
const PUFFS: = 90
const BASE_M: = 0.6
const TINT: = Color(0.62, 0.62, 0.7)
const ALPHA: = 0.55

var owner_side: = 0
var radius: = 5.0
var grow: = 1.2
var life: = 20.0
var acc_penalty: = 2
var _age: = 0.0
var _puffs: Array = []
var _marked: = {}


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


func setup(user: Node3D, cfg: Dictionary) -> void :
	owner_side = int(user.side)
	radius = float(cfg.get("radius", radius))
	grow = float(cfg.get("grow", grow))
	life = float(cfg.get("seconds", life))
	acc_penalty = int(cfg.get("acc", acc_penalty))
	add_to_group("smoke_cloud")
	global_position = Vector3(user.global_position.x, user.global_position.y, user.global_position.z)
	var seed_off: = randf() * 40.0
	for i in PUFFS:
		var s: = Sprite3D.new()
		s.texture = SHEET
		s.hframes = 12
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.transparent = true
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		s.visible = false
		add_child(s)
		_puffs.append({"sprite": s, "ang": _h(i + seed_off, 1.0) * TAU, "fr": sqrt(_h(i + seed_off, 2.0)), 
			"hgt": _h(i + seed_off, 3.0), "sz": 0.7 + _h(i + seed_off, 4.0) * 0.8, 
			"ph": _h(i + seed_off, 5.0) * 6.28, "sp": 0.6 + _h(i + seed_off, 6.0) * 0.8})



func front() -> float:
	return radius * (1.0 - pow(1.0 - clampf(_age / grow, 0.0, 1.0), 3.0))



func covers(pos: Vector3) -> bool:
	if _age >= life:
		return false
	var d: = Vector2(pos.x - global_position.x, pos.z - global_position.z).length()
	return d <= front()


func _frame(age: float, t: float) -> int:
	if age < 0.5:
		return mini(5, int(age / 0.09))
	if t > life - 3.2:
		return 9 + mini(2, int((t - (life - 3.2)) / 1.1))
	return 5 + int(fmod(age * 3.0, 4.0))


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > life:
		queue_free()
		return
	var dying: = 1.0 - smoothstep(life - 3.5, life, _age)
	for p in _puffs:
		var s: Sprite3D = p.sprite
		var tr: = grow * (1.0 - pow(1.0 - clampf(float(p.fr), 0.0, 1.0), 1.0 / 3.0))
		var age: = _age - tr
		if age < 0.0:
			s.visible = false
			continue
		var rr: float = radius * float(p.fr) * (0.9 + 0.1 * sin(_age * 0.5 + float(p.ph)))
		var gx: float = cos(float(p.ang)) * rr + sin(_age * 0.35 * float(p.sp) + float(p.ph)) * 0.12
		var gz: float = sin(float(p.ang)) * rr + cos(_age * 0.3 * float(p.sp) + float(p.ph)) * 0.1
		var hy: float = 0.08 + float(p.hgt) * 0.65 + sin(_age * 0.9 * float(p.sp) + float(p.ph)) * 0.05
		var size: float = BASE_M * (0.85 + float(p.sz) * 0.55) * (0.5 + 0.5 * clampf(1.0 - pow(1.0 - clampf(age / 0.5, 0.0, 1.0), 3.0), 0.0, 1.0))
		s.visible = true
		s.global_position = global_position + Vector3(gx, hy, gz)
		s.pixel_size = size / 32.0
		s.frame = _frame(age, _age)
		s.modulate = Color(TINT.r, TINT.g, TINT.b, ALPHA * dying)

	var vfx = get_node_or_null("/root/Vfx")
	if vfx != null:
		for n in get_tree().get_nodes_in_group("combatant"):
			if is_instance_valid(n) and n.side != owner_side and n.alive() and not _marked.has(n.get_instance_id()) and covers(n.global_position):
				_marked[n.get_instance_id()] = true
				vfx.popup(n.head_pos(0.3), "ACCURACY ▼", Color(0.75, 0.8, 1.0), 1.0, "status")
