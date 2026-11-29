extends RefCounted






const SerumAura: = preload("res://scripts/world/serum_aura.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const CaptureFX: = preload("res://scripts/capture_fx.gd")
const SERUM_NAME: = "SerumAura"



static func serum_on(c: Node3D, tint: = Color(0.78, 0.2, 0.95, 1.0)) -> void :
	if c == null or c.get_node_or_null(SERUM_NAME) != null:
		return
	var a: = SerumAura.new()
	a.name = SERUM_NAME
	a.body = c
	a.tint = tint
	c.add_child(a)


static func _aura(c: Node3D) -> Node:
	return c.get_node_or_null(SERUM_NAME) if is_instance_valid(c) else null



static func serum_drain(c: Node3D) -> void :
	var a: = _aura(c)
	if a != null:
		a.drain(1.6)
	await Engine.get_main_loop().create_timer(1.8).timeout





static func misty_catch(misty: Node3D, gy: Node3D) -> void :
	if not is_instance_valid(misty) or not is_instance_valid(gy):
		return
	if misty.has_method("face"):
		misty.face(gy.global_position - misty.global_position)
	Battle.trainer_callout(misty, "Go, POKé BALL!")
	var ball = await CaptureFX.throw_and_wobble(Game, gy.get_parent(), misty.global_position + Vector3(0, 1.2, 0), 
		gy, "poke_ball", 3)
	if ball != null:
		await CaptureFX.success(Game, ball)
	if is_instance_valid(gy):
		gy.queue_free()



static func serum_into_ball(c: Node3D, ball_pos: Vector3) -> void :
	var a: = _aura(c)
	if a != null:
		a.into_ball(ball_pos)



static func eruption(gy: Node3D) -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	var at: = gy.global_position
	gy.visible = false
	var rig = Game.get_camera_rig()
	for k in 2:
		Vfx.shockwave(at, 2.2 + k, Color(0.85, 0.95, 1.0), 0.05)
		await tree.create_timer(0.28).timeout

	var col: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 1.2
	cm.height = 4.0
	var mat: = Vfx.glow_mat(Color(0.88, 0.96, 1.0, 0.85))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.material = mat
	col.mesh = cm
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Vfx.root().add_child(col)
	col.global_position = at + Vector3(0, 0.0, 0)
	col.scale = Vector3(0.4, 0.05, 0.4)
	var tw: = col.create_tween().set_parallel(true)
	tw.tween_property(col, "scale", Vector3(1.0, 1.0, 1.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(col, "global_position:y", at.y + 2.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(col.queue_free)
	Vfx.shockwave(at, 5.0, Color(1, 1, 1), 0.1)
	Vfx.burst(at + Vector3(0, 0.4, 0), Color(0.9, 0.97, 1.0), 26, 0.9, 5.0, 0.14, 70.0, Vector3.UP, Vector3(0, -9, 0), 0.6)
	if rig:
		rig.shake(0.35, 0.7)
	await tree.create_timer(0.12).timeout
	gy.visible = true
	Audio.cry("Gyarados", gy.global_position)
	await tree.create_timer(0.4).timeout
	for k in 3:
		Vfx.shockwave(at, 3.0 + 1.4 * k, Color(1.0, 0.3, 0.25) if k % 2 == 0 else Color(1.0, 0.6, 0.25), 1.3)
		await tree.create_timer(0.26).timeout
	await tree.create_timer(0.3).timeout





static func spawn_starmie(misty: Node3D, offset: = Vector3(3.2, 0, 0.0)) -> Node3D:
	var m = MonScript.create("Starmie", 21)
	m.owner = "Misty"
	var pos: = misty.global_position + offset
	var s = Encounters.spawn_mon(m, misty.get_parent(), pos, false)
	s.mode = Creature.Mode.IDLE
	s.facing = Vector3.RIGHT
	return s



static func tide_slam(gy: Node3D, target: Node3D) -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	var from: = gy.global_position
	var to: = target.global_position
	var dir: = (to - from).normalized()
	Vfx.shockwave(from + dir * 1.2, 2.6, Color(1, 1, 1), 0.1)
	Vfx.burst(from + dir * 1.4 + Vector3(0, 0.6, 0), Color(0.9, 0.97, 1.0), 18, 0.7, 4.0, 0.13, 60.0, Vector3.UP, Vector3(0, -9, 0))
	var rig = Game.get_camera_rig()
	if rig:
		rig.punch(0.06)
		rig.shake(0.3, 0.4)
	for k in 3:
		var tw: = Vfx.root().create_tween()
		var wave: = Vfx.disc(0.9 - 0.15 * k, Color(1, 1, 1, 0.55 - 0.1 * k))
		Vfx.root().add_child(wave)
		wave.global_position = from + dir * 1.5 + Vector3(0, 0.12 + 0.04 * k, 0)
		wave.scale = Vector3(1, 1, 0.5)
		tw.tween_interval(0.07 * k)
		tw.tween_property(wave, "global_position", to + Vector3(0, 0.12, 0), 0.75).set_ease(Tween.EASE_IN)
		tw.tween_callback(wave.queue_free)
	await tree.create_timer(0.85).timeout
	if is_instance_valid(target):
		_hit_reaction(target, dir, 0.7)
	await tree.create_timer(0.5).timeout



static func _hit_reaction(target: Node3D, dir: Vector3, k: float) -> void :
	var h: float = target.look_height() if target.has_method("look_height") else 1.0
	Vfx.flash_white(target, 0.1)
	Vfx.style_a_impact(target.global_position, h, dir, k)
	var rig = Game.get_camera_rig()
	if rig:
		rig.punch(0.09 * k)
		rig.shake(0.4 * k, 0.3)
	var tw: = target.create_tween()
	tw.tween_property(target, "global_position", target.global_position + dir * 0.7 * k, 0.25).set_ease(Tween.EASE_OUT)




static func hyper_beam(gy: Node3D, target: Node3D) -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	var dir: = (target.global_position - gy.global_position)
	dir.y = 0.0
	gy.facing = dir.normalized()
	gy.pp_max = maxf(gy.pp_max, 100.0)
	gy.move_cd.clear()
	gy.gcd_t = 0.0
	if not Moves.use(gy, "hyper_beam"):
		push_warning("[cape_fx] Moves.use refused hyper_beam; the scene goes on without it")
		await tree.create_timer(1.0).timeout
		return
	await tree.create_timer(1.15).timeout
	if is_instance_valid(target):
		await ko_blast(target, dir.normalized())
	await tree.create_timer(0.9).timeout




static func ko_blast(target: Node3D, dir: Vector3) -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	_hit_reaction(target, dir, 1.8)
	Vfx.shockwave(target.global_position, 3.4, Color(1.0, 0.69, 0.31), 0.3)
	var from: = target.global_position
	var to: = from + dir * 4.5
	var tw: = target.create_tween().set_parallel(true)
	tw.tween_method( func(t: float):
		if is_instance_valid(target):
			target.global_position = from.lerp(to, t) + Vector3(0, 2.2 * sin(PI * t), 0), 0.0, 1.0, 0.8).set_delay(0.15)
	var spr = target.get("sprite")
	if spr is Sprite3D:
		tw.tween_property(spr, "modulate:a", 0.0, 0.35).set_delay(0.55)
	await tree.create_timer(1.0).timeout
