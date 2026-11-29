extends "res://scripts/creature.gd"


var trainer: Node3D
const LOOK: = [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]

func _ready() -> void :
	super ()
	mode = Mode.FOLLOW
	collision_layer = 0

func _follow_logic(_delta: float) -> Vector3:
	if not is_instance_valid(trainer):
		queue_free()
		return Vector3.ZERO
	if _talking or trainer.talking or Game.cutscene or Story.running:
		return Vector3.ZERO
	var to: = trainer.global_position - global_position
	to.y = 0.0
	if to.length() <= 0.9:
		facing = LOOK[int(trainer.row)]
		return Vector3.ZERO
	return to.normalized() * minf(move_speed, (to.length() - 0.8) * 3.0)
