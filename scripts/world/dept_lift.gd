extends Area3D





const SCENE: = "res://scenes/interiors/celadon_dept_interiors.tscn"


static var origin: = "1f"

@export_enum("enter", "exit") var kind: = "enter"
@export var floor_id: = "1f"


func _ready() -> void :
	var cs: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(1.4, 2.0, 0.6)
	cs.shape = box
	cs.position = Vector3(0, 1.0, 0)
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void :
	if not body.is_in_group("player"):
		return
	Audio.play("sfx/world/door")
	if kind == "enter":
		origin = floor_id
		Transitions.go_to(SCENE, "cd_elev_in")
	else:
		Transitions.go_to(SCENE, "cd_%s_lift" % origin)
