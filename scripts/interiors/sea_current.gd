extends Node3D
# A strong sea current across a strip of a floor (feature seafoam-floors). While not every flag of `flags` is set the
# current is active: the water moves, a collider blocks the whole strip and walking up to its edge shows a warning.
# Once all the flags are set the water stops, the collider leaves a gap (the bridge) and an ice bridge shows there.
# Nothing pushes the player: the current is a barrier with moving water.
const SHADER: = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\nuniform float flow = 1.0;\nuniform vec3 tint = vec3(0.22, 0.52, 0.88);\nvoid fragment() {\n\tfloat band = sin((UV.y * 28.0) - TIME * 5.0 * flow) * 0.5 + 0.5;\n\tfloat wave = sin((UV.x * 9.0) + (UV.y * 6.0) - TIME * 2.0 * flow) * 0.5 + 0.5;\n\tvec3 c = tint + vec3(0.18, 0.2, 0.1) * (band * 0.6 + wave * 0.4) * (0.35 + 0.65 * flow);\n\tALBEDO = c;\n\tALPHA = 0.88;\n}\n"
const CHECK_EVERY: = 0.5
const WARN_COOLDOWN_MS: = 6000
const BLOCK_HEIGHT: = 2.2

# Names of the flags that stop the current when all of them are set.
@export var flags: PackedStringArray = PackedStringArray()
# The strip: x = width across the flow, y = length along it (metres), centred on this node.
@export var size: = Vector2(7.0, 14.0)
# Where the bridge opens along the length (local z) and how wide the gap is.
@export var bridge_z: = 0.0
@export var bridge_width: = 3.0
# False on a floor where the current is only scenery (no collider, warning or bridge).
@export var blocks: = true

var active: = true
var blocker_mode: = "none"           # none | full | gap
var water_flow: = 1.0
var _last_warn_ms: = -100000
var warn_count: = 0
var _t: = 0.0
var _water: MeshInstance3D
var _full: CollisionShape3D
var _part_a: CollisionShape3D
var _part_b: CollisionShape3D
var _bridge: MeshInstance3D
var _warn_area: Area3D


func _ready() -> void :
	_build()
	refresh()


func _process(delta: float) -> void :
	_t += delta
	if _t >= CHECK_EVERY:
		_t = 0.0
		refresh()


func _all_flags() -> bool:
	for f in flags:
		if not bool(Game.flags.get(String(f), false)):
			return false
	return true


func refresh() -> void :
	active = not _all_flags()
	water_flow = 1.0 if active else 0.0
	if _water != null:
		(_water.material_override as ShaderMaterial).set_shader_parameter("flow", water_flow)
		(_water.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(0.22, 0.52, 0.88) if active else Vector3(0.45, 0.74, 0.94))
	if not blocks:
		blocker_mode = "none"
		return
	blocker_mode = "full" if active else "gap"
	_full.disabled = blocker_mode != "full"
	_part_a.disabled = blocker_mode != "gap"
	_part_b.disabled = blocker_mode != "gap"
	_bridge.visible = not active
	_warn_area.monitoring = active


# Total length (m) of the river that the active colliders cover.
func blocked_length() -> float:
	var total: = 0.0
	for cs in [_full, _part_a, _part_b]:
		if cs != null and not cs.disabled:
			total += (cs.shape as BoxShape3D).size.z
	return total


# Length (m) of the gap the colliders leave (0 when the whole river is blocked or nothing blocks).
func gap_length() -> float:
	if blocker_mode != "gap":
		return 0.0
	var a: = _part_a.position.z + (_part_a.shape as BoxShape3D).size.z * 0.5
	var b: = _part_b.position.z - (_part_b.shape as BoxShape3D).size.z * 0.5
	return b - a


func bridge_visible() -> bool:
	return _bridge != null and _bridge.visible


# Shows the warning unless it was shown a moment ago or the current is not active. Returns true when it was shown.
func try_warn() -> bool:
	if not active or not blocks:
		return false
	var now: = Time.get_ticks_msec()
	if now - _last_warn_ms < WARN_COOLDOWN_MS:
		return false
	_last_warn_ms = now
	warn_count += 1
	Game._msg("The current is too strong! Something upstairs must block it.", 3.0, "info")
	return true


func _on_warn_entered(body: Node) -> void :
	if body.is_in_group("player"):
		try_warn()


func _build() -> void :
	var plane: = PlaneMesh.new()
	plane.size = size
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.mesh = plane
	_water.position.y = 0.03
	var sh: = Shader.new()
	sh.code = SHADER
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	_water.material_override = mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	if not blocks:
		return
	var body: = StaticBody3D.new()
	body.name = "Blockers"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_full = _box_shape(body, "Full", -size.y * 0.5, size.y * 0.5)
	_part_a = _box_shape(body, "PartA", -size.y * 0.5, bridge_z - bridge_width * 0.5)
	_part_b = _box_shape(body, "PartB", bridge_z + bridge_width * 0.5, size.y * 0.5)
	_bridge = MeshInstance3D.new()
	_bridge.name = "IceBridge"
	var bm: = BoxMesh.new()
	bm.size = Vector3(size.x + 0.6, 0.14, bridge_width)
	_bridge.mesh = bm
	var bmat: = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.86, 0.94, 1.0)
	bmat.roughness = 0.35
	_bridge.material_override = bmat
	_bridge.position = Vector3(0, 0.07, bridge_z)
	add_child(_bridge)
	_warn_area = Area3D.new()
	_warn_area.name = "Warning"
	_warn_area.collision_layer = 0
	_warn_area.collision_mask = 1
	var cs: = CollisionShape3D.new()
	var shape: = BoxShape3D.new()
	shape.size = Vector3(1.4, 2.0, size.y)
	cs.shape = shape
	_warn_area.position = Vector3(-size.x * 0.5 - 0.9, 1.0, 0)
	_warn_area.add_child(cs)
	add_child(_warn_area)
	_warn_area.body_entered.connect(_on_warn_entered)


func _box_shape(body: StaticBody3D, label: String, z0: float, z1: float) -> CollisionShape3D:
	var cs: = CollisionShape3D.new()
	cs.name = label
	var shape: = BoxShape3D.new()
	shape.size = Vector3(size.x, BLOCK_HEIGHT, maxf(z1 - z0, 0.01))
	cs.shape = shape
	cs.position = Vector3(0, BLOCK_HEIGHT * 0.5, (z0 + z1) * 0.5)
	body.add_child(cs)
	return cs
