extends Node3D


var verb: = "Lift"

func prompt_verb() -> String:
	return verb

func prompt_anchor() -> Vector3:
	return global_position + Vector3.UP * 1.9
