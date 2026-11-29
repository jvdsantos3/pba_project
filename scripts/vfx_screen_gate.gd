extends Control











const MIN_DEPTH: = 1.5

const NODE_VARS: = ["user", "target", "foe", "body", "anchor", "caster", "source"]
const POINT_VARS: = ["anchor", "point", "feet", "origin", "cue_pos"]


func _ready() -> void :
	child_entered_tree.connect(_gate)


func _process(_delta: float) -> void :
	for c in get_children():
		_gate(c)


func _gate(c: Node) -> void :
	var art: = c as CanvasItem
	var cam: = get_viewport().get_camera_3d()
	if art == null or cam == null:
		return
	var ok: = drawable(cam.global_transform, subjects(art))
	if art.visible != ok:
		art.visible = ok
	if not ok and "_samples" in art:
		art._samples.clear()



static func subjects(art: Object) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n in NODE_VARS:
		var v = art.get(n)
		if is_instance_valid(v) and v is Node3D and v.is_inside_tree():
			out.append(v.global_position)
	for n in POINT_VARS:
		var v = art.get(n)
		if v is Vector3 and v.is_finite() and v != Vector3.ZERO:
			out.append(v)
	return out



static func drawable(cam: Transform3D, points: Array[Vector3]) -> bool:
	var fwd: = - cam.basis.z
	for p in points:
		if fwd.dot(p - cam.origin) < MIN_DEPTH:
			return false
	return true
