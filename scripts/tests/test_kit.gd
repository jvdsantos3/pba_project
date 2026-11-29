extends RefCounted
# RECOVERY_FIX: the original res://scripts/tests/ folder was not part of the exported package, but
# ball_lab.gd, move_lab.gd and move_feel_lab.gd preload this file. These stubs only make those dev labs parse;
# they are not reachable from the game and do not recreate the original test kit.
static func environment(_root: Node) -> void:
	push_warning("test_kit.environment is a recovery stub")
static func ground(_root: Node, _size: Vector2) -> void:
	push_warning("test_kit.ground is a recovery stub")
static func spawn(_root: Node, _species: String, _level: int, _pos: Vector3, _brain = null, _flag: bool = false) -> Node3D:
	push_warning("test_kit.spawn is a recovery stub")
	return null
static func camera_rig(_root: Node, _target: Node3D, _a: float, _b: float) -> Node3D:
	push_warning("test_kit.camera_rig is a recovery stub")
	return null
static func reset_party(_party: Array) -> void:
	push_warning("test_kit.reset_party is a recovery stub")
