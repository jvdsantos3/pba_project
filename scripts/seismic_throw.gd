extends Control


var user: Node3D
var foe: Node3D
var move: Dictionary
var dir: Vector3
var anchor: Vector3
var age: = 0.0
var _bases: Array[Vector3] = []
var _positions: Array[Vector3] = []
var _finished: = false

func setup(a: Node3D, b: Node3D, mv: Dictionary, direction: Vector3, eff: float) -> void :
	user = a
	foe = b
	move = mv.duplicate(true)
	move["_seismic_slam"] = true
	move["_seismic_eff"] = eff
	dir = direction
	anchor = b.global_position
	move["_seismic_anchor"] = anchor
	for actor in [user, foe]:
		_bases.append(actor.sprite.position)
		_positions.append(actor.global_position)
		actor.combat.cancel_prepare()
		actor.combat.dash_t = 0.0
		actor.combat._lunge_t = 0.0
		actor.combat.cancel_knock()
		actor.velocity = Vector3.ZERO
		actor._sa_role = ""
		actor.squash = 0.0
		actor.sprite.scale = Vector3.ONE
		actor.combat.seismic_throw = self
	user._pmd_play("Strike", true)
	user._pmd_frame(2)

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("seismic_throw")

func _process(delta: float) -> void :
	for i in 2:
		var actor = [user, foe][i]
		if not is_instance_valid(actor) or not actor.alive() or actor.evolving\
		or actor.global_position.distance_to(_positions[i]) > 0.05\
		or actor.combat.stun_t > 0.0 or actor.combat.status in ["sleep", "freeze"]:
			cancel()
			return
	age += delta
	queue_redraw()
	var lift: = _ease(age / 0.42) * (1.0 - _ease((age - 0.62) / 0.12))
	var h: float = user.look_height()
	user.sprite.position = _bases[0] + Vector3.UP * (h * 0.62 * lift)




	var overhead: = user.global_position - foe.global_position + _bases[0] - _bases[1]
	overhead.y = h * 1.67 + _bases[0].y - _bases[1].y
	foe.sprite.position = _bases[1] + overhead * lift
	foe.sprite.rotation.z = sin(age * 20.0) * 0.06 if age < 0.62 else 0.0
	if age >= 0.74:
		_release()
		user._moves().hit(user, foe, move, dir)
		queue_free()

func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)

func _release() -> void :
	if _finished:
		return
	_finished = true
	for i in 2:
		var actor = [user, foe][i]
		if is_instance_valid(actor):
			if actor.combat.seismic_throw == self:
				actor.combat.seismic_throw = null
			actor.sprite.position = _bases[i]
			actor.sprite.scale = Vector3.ONE
			actor.sprite.rotation.z = 0.0
			actor.squash = 0.0
			actor.velocity = Vector3.ZERO

func cancel() -> void :
	_release()
	queue_free()

func _exit_tree() -> void :
	_release()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(foe) or not is_instance_valid(user):
		return


	if age < 0.74:
		var at: = cam.unproject_position(user.sprite.global_position + Vector3.UP * user.look_height() * 0.6)
		var hpx: = absf(cam.unproject_position(anchor + Vector3.UP * foe.look_height()).y - cam.unproject_position(anchor).y)
		var side: = signf(cam.unproject_position(anchor + dir).x - cam.unproject_position(anchor).x)
		draw_rect(Rect2(at + Vector2(side * hpx * 0.5, 0), Vector2(maxf(3, hpx / 16), hpx * 0.3)), Color("#ffe6c0"))
	if age >= 0.62:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor + Vector3.UP * foe.look_height()).y - p.y)
	for i in 3:
		var rr: = fposmod(age * 2.0 + i * 0.33, 1.0)
		var pts: = PackedVector2Array()
		for j in 49:
			var a: = TAU * j / 48.0
			pts.append(p + Vector2(cos(a) * h * (0.3 + 0.6 * rr), - h * 0.2 + sin(a) * h * (0.08 + 0.18 * rr)))
		draw_polyline(pts, Color(0.72, 0.77, 1, 0.6 * (1 - rr)), maxf(1.5, h / 30), true)
