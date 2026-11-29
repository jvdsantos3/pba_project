extends Node

var body: Node3D
var age: = 0.0
var ghosts: Array[Sprite3D] = []

func _ready() -> void :
	for i in range(2):
		var g: = Sprite3D.new()
		g.texture = body.sprite.texture
		g.hframes = body.sprite.hframes
		g.vframes = body.sprite.vframes
		g.pixel_size = body.sprite.pixel_size
		g.offset = body.sprite.offset
		g.billboard = body.sprite.billboard
		g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		g.no_depth_test = false
		g.shaded = body.sprite.shaded
		body.add_child(g)
		ghosts.append(g)

func _process(delta: float) -> void :
	if not is_instance_valid(body) or not body.alive():
		queue_free()
		return
	age += delta * body.combat.battle_speed()
	if age >= 0.26 or body.combat.stagger_t > 0:
		queue_free()
		return
	for i in range(ghosts.size()):
		var t: = maxf(0, age - (i + 1) * 0.03)
		var g: = ghosts[i]
		g.position = body.sprite.position
		g.position.x = body.look_height() * sin(t / 0.055) * 0.16 * (1.0 - t / 0.26)
		g.position.z += 0.002 * (i + 1)

		for property in ["texture", "hframes", "vframes", "pixel_size", "offset", "flip_h", "flip_v", "frame"]:
			g.set(property, body.sprite.get(property))
		g.modulate = Color(1, 1, 1, (0.28 if i == 0 else 0.16) * (1.0 - age / 0.26))

func _exit_tree() -> void :
	for g in ghosts:
		if is_instance_valid(g):
			g.queue_free()
