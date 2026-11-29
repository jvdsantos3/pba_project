extends Node3D





@export var area: = Rect2()
@export var clamp_rect: = Rect2()


func _ready() -> void :
	add_to_group("cam_bounds")


func covers(p: Vector3) -> bool:
	return area.has_point(Vector2(p.x - global_position.x, p.z - global_position.z))


func clamp_point(p: Vector3) -> Vector3:
	var o: = global_position
	var r: = clamp_rect
	return Vector3(clampf(p.x, o.x + r.position.x, o.x + r.end.x), p.y, 
		clampf(p.z, o.z + r.position.y, o.z + r.end.y))
