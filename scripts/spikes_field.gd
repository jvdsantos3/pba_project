extends Node3D




const LIFE: = 30.0
const RADIUS: = 3.0
const MAX_LAYERS: = 3
const HIT_GAP: = 2.0
const PER_LAYER: = 16
const FALL: = 0.45

var side: = 0
var layers: = 0
var _age: = 0.0
var _spines: Array = []
var _cool: = {}
var _mat: StandardMaterial3D
var _mesh: CylinderMesh


func _ready() -> void :
	add_to_group("spikes_field")
	_mesh = CylinderMesh.new()
	_mesh.top_radius = 0.0
	_mesh.bottom_radius = 0.07
	_mesh.height = 0.34
	_mesh.radial_segments = 5
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color("e4dcf4")
	_mat.roughness = 0.55
	_mesh.material = _mat



func add_layer() -> void :
	if layers >= MAX_LAYERS:
		_age = 0.0
		return
	layers += 1
	_age = 0.0
	var rng: = RandomNumberGenerator.new()
	rng.seed = 1000 + layers * 77
	for i in PER_LAYER:
		var r: = RADIUS * sqrt(rng.randf()) * 0.97
		var a: = rng.randf() * TAU
		var mi: = MeshInstance3D.new()
		mi.mesh = _mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var base_y: = 0.15 + rng.randf() * 0.06
		mi.position = Vector3(cos(a) * r, 3.0, sin(a) * r)
		mi.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
		_spines.append({"node": mi, "base_y": base_y, "delay": rng.randf() * 0.35, "born": _age, "ph": rng.randf() * TAU, "rot": mi.rotation})


func _process(delta: float) -> void :
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var fade: = clampf((LIFE - _age) / 1.5, 0.0, 1.0)
	for s in _spines:
		var n: MeshInstance3D = s.node
		var since: float = _age - float(s.born) - float(s.delay)
		var k: = clampf(since / FALL, 0.0, 1.0)
		var jitter: = 0.0
		if k >= 1.0:
			jitter = sin(_age * 22.0 + float(s.ph)) * 0.035
		n.position.y = lerpf(3.0, float(s.base_y), k * k)
		n.rotation = (s.rot as Vector3) + Vector3(jitter, 0.0, jitter * 0.7)
		n.scale = Vector3.ONE * (0.2 + 0.8 * k) * fade
	_hurt(delta)


func _hurt(delta: float) -> void :
	var battle: = get_node_or_null("/root/Battle")
	for id in _cool.keys():
		_cool[id] = float(_cool[id]) - delta
		if float(_cool[id]) <= 0.0:
			_cool.erase(id)
	if battle == null or not battle.in_battle:
		return
	for b in get_tree().get_nodes_in_group("combatant"):
		if not is_instance_valid(b) or not b.alive() or b.side == side:
			continue
		if _cool.has(b.get_instance_id()) or _age < FALL + 0.4:
			continue
		var d: = Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length()
		if d > RADIUS or b.combat.floats() or b.combat.is_airborne() or b.combat.is_underground() or "flying" in b.types:
			continue
		_cool[b.get_instance_id()] = HIT_GAP
		var dmg: = maxi(1, int(float(b.max_hp) / 16.0) * layers)
		var vfx: = get_node("/root/Vfx")
		vfx.style_a_impact(b.global_position, b.look_height(), Vector3.ZERO, 0.45, 5, Color("e4dcf4"), true, Color(0, 0, 0, 0), true, -1.0, 0.0)
		b.take_damage(dmg, Vector3.ZERO, 0.0, {"kind": "spikes"})
