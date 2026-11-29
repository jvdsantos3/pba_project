class_name AiBrain
extends RefCounted





var id: = "default"
var p: Dictionary = {}






func pick_move(_c, _pool: Array, _dmg: Dictionary, _best: String) -> String:
	return ""




func think_delay(_c, _used: bool, base: float) -> float:
	return base



func band(_c, base: Vector2) -> Vector2:
	return base




func may_fire(_c, _ready: bool, _delta: float) -> bool:
	return true




func counter(_c, _ready: bool, _delta: float) -> bool:
	return false




func steer(_c, _d: float, _dir: Vector3, _side_v: Vector3, _band: Vector2, 
		_low_hp: bool, want: Vector3, _delta: float) -> Vector3:
	return want





func water_steer(_c, _d: float, _dir: Vector3, want: Vector3, _delta: float) -> Vector3:
	return want



func evade_reason(_c, base: bool) -> bool:
	return base



func react_time(_c, base: float) -> float:
	return base



func tactic_ok(_c, base: bool) -> bool:
	return base




func flight_keep(_c, base: float) -> float:
	return base


func flight_min(_c, base: float) -> float:
	return base


func flight_idle(_c, base: float) -> float:
	return base



func land_now(_c, _airborne_s: float) -> bool:
	return false



func takeoff_ok(_c, _delta: float) -> bool:
	return true




func cast_ok(_c, _id: String) -> bool:
	return true



func evade_ok(_c) -> bool:
	return true
