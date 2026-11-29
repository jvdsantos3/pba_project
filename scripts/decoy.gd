extends Node3D






const LegendaryAura: = preload("res://scripts/world/legendary_aura.gd")

var owner_body: Node3D
var slot: = 0
var ahead: = 0.0
var side: = 0.0
var popped: = false

var _spr: Sprite3D
var _t: = 0.0
var _appear: = 0.0
var _flash: = 0.0


func _ready() -> void :
	top_level = true
	_spr = owner_body.sprite.duplicate()

	var own_aura: = _spr.get_node_or_null("LegendaryAura")
	if own_aura != null:
		_spr.remove_child(own_aura)
		own_aura.free()
	add_child(_spr)
	_spr.top_level = true
	add_to_group("decoy")




func _offset() -> Vector3:
	var fwd: Vector3 = owner_body.facing
	var foe = owner_body.opponent if "opponent" in owner_body else null
	if is_instance_valid(foe):
		fwd = foe.global_position - owner_body.global_position
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right: = fwd.cross(Vector3.UP)
	return (fwd * ahead + right * side) * _appear


func _process(delta: float) -> void :
	if not is_instance_valid(owner_body) or owner_body.sprite == null or not owner_body.alive():
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	var dt: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += dt
	_appear = clampf(_t / 0.42, 0.0, 1.0)
	_appear = 1.0 - pow(1.0 - _appear, 3.0)
	var src: Sprite3D = owner_body.sprite
	for s in [_spr]:

		s.texture = src.texture
		s.hframes = src.hframes
		s.vframes = src.vframes
		s.frame = src.frame
		s.flip_h = src.flip_h
		s.centered = src.centered
		s.offset = src.offset
		s.pixel_size = src.pixel_size
		s.region_enabled = src.region_enabled
		s.region_rect = src.region_rect
		s.billboard = src.billboard
		s.visible = src.visible
		var t: = src.global_transform
		t.origin += _offset()
		s.global_transform = t
	_spr.modulate = Color(1, 1, 1, 1)
	if _flash > 0.0:
		_flash -= dt
		_spr.modulate = Color(3.0, 3.0, 3.0, 1.0)
		if _flash <= 0.0:
			_finish_pop()
			return


	var mine: bool = is_instance_valid(Battle.partner) and Battle.partner == owner_body
	var aura: = _spr.get_node_or_null("LegendaryAura")
	if mine and aura == null and _appear >= 1.0:
		LegendaryAura.setup(_spr, "_decoy")
	elif not mine and aura != null:
		aura.queue_free()



func chest() -> Vector3:
	return owner_body.sprite.global_position + _offset() + Vector3.UP * owner_body.look_height() * 0.5


func ground_pos() -> Vector3:
	return owner_body.global_position + _offset()


func pop() -> void :
	if popped:
		return
	popped = true
	_flash = 0.06


func _finish_pop() -> void :
	var at: = chest()
	var h: float = owner_body.look_height()
	for i in 7:
		var a: = float(i) / 7.0 * TAU
		Vfx.style_a_dust(at - Vector3.UP * h * 0.1, h, Vector3(cos(a), 0.0, sin(a)) * 1.6, 1, 1.5, 0.5)
	Vfx.popup(at + Vector3.UP * owner_body.look_height() * 0.6, "Copy popped", Color(0.9, 0.96, 1.0), 1.0, "status")
	var c = owner_body.combat
	queue_free()
	c.decoy_gone()
