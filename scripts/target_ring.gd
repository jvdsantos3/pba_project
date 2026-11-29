extends MeshInstance3D




const BodySize: = preload("res://scripts/combat/body_size.gd")
const COLOR: = Color(1.0, 0.88, 0.29)
const MIN_R: = 0.5
const MAX_R: = 1.8
const BAND: = 0.1
const SNAP_SECS: = 0.15

var _t: = 0.0



static func make(body: Node3D) -> MeshInstance3D:
	var ring: MeshInstance3D = load("res://scripts/target_ring.gd").new()
	ring.name = "TargetRing"
	var outer: = clampf(BodySize.radius(String(body.get("species"))) * 1.35, MIN_R, MAX_R)
	var torus: = TorusMesh.new()
	torus.inner_radius = outer - BAND
	torus.outer_radius = outer
	torus.rings = 40
	torus.ring_segments = 8
	ring.mesh = torus
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = COLOR
	mat.emission_enabled = true
	mat.emission = COLOR
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.position = Vector3(0, 0.05, 0)
	ring.add_to_group("target_ring")
	body.add_child(ring)
	return ring


func _process(delta: float) -> void :
	_t += delta
	var pulse: = 1.0 + 0.05 * sin(_t * 5.0)
	var snap: = 1.0 + 0.5 * maxf(0.0, 1.0 - _t / SNAP_SECS)
	scale = Vector3(pulse * snap, 1.0, pulse * snap)
