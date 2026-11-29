extends Node









const Safari: = preload("res://scripts/stats/safari.gd")
const SafariGame: = preload("res://scripts/safari_game.gd")
const Capture: = preload("res://scripts/stats/capture.gd")
const CaptureFX: = preload("res://scripts/capture_fx.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const DexData: = preload("res://scripts/dex.gd")
const UiKit: = preload("res://scripts/ui/kit/ui_kit.gd")
const CreatureDef: = preload("res://scripts/creature.gd")

signal finished

const ZONE: = "safari_zone"
const FAR: = 9.0
const NEAR: = 2.2
const WALK: = 3.0

static var active: = false

var _enc: RefCounted
var _w: Node3D
var _p: Node3D
var _dir: = Vector3(0, 0, -1)
var _dist: = 3.0
var _busy: = false
var _ended: = false
var _slot_cd: = [0.0, 0.0, 0.0]
var _slot_total: = [Safari.CD_SWITCH, Safari.CD_SWITCH, Safari.CD_BALL]



static func applies(w: Node3D) -> bool:
	if active or not is_instance_valid(w):
		return false
	var p: = Dialogue.player()
	if p == null or Game.event_zone(p) != ZONE:
		return false
	return String(w.get("static_uid")) == ""


static func balls() -> int:
	return SafariGame.balls_left()



func run(w: Node3D) -> void :
	active = true
	_w = w
	_p = Dialogue.player()
	Game.cutscene = true
	_p.controls_enabled = false
	_p.face_toward(w.global_position)
	Battle.in_battle = true
	Battle._intro = false
	Battle.wild = w
	Battle.partner = null
	Battle.safari = self
	Audio.push_music("battle", "music/battle_wild", 0.2)
	w.mode = CreatureDef.Mode.IDLE
	w.velocity = Vector3.ZERO
	w.opponent = null
	for n in w.find_children("*", "Label3D", true, false):
		n.visible = false
	Game.state.mark_seen(w.species)
	var base_spe: int = int(DexData.species(String(w.species)).get("base", {}).get("spe", 50))
	_enc = Safari.create(w.mon.catch_rate(), int(w.level), base_spe, Safari.profile(String(w.species), base_spe))

	var d: = w.global_position - _p.global_position
	d.y = 0.0
	if d.length() < 0.2:
		d = Vector3(_p.facing.x, 0, _p.facing.z) if "facing" in _p else Vector3(0, 0, -1)
	_dir = (Vector3(signf(d.x), 0, 0) if absf(d.x) > absf(d.z) else Vector3(0, 0, signf(d.z))) if d.length() > 0.001 else Vector3(0, 0, -1)
	_dist = clampf(d.length(), NEAR, FAR)
	var cam: = Dialogue.camera_rig()
	if cam:
		cam.focus_battle(_p, w)
	_say("A wild %s appeared!" % w.species)
	set_process(true)
	await finished



func _say(t: String) -> void :
	Battle.announce(t, _w)


func _say_you(t: String) -> void :
	Battle.trainer_callout(_p, t, "safari_ball")



func closeness_ratio() -> float:
	return clampf(_enc.closeness / Safari.MAX, 0.0, 1.0) if _enc != null else 0.0


func state_text() -> String:
	return {"eating": "EATING", "angry": "ANGRY", "watching": ""}[_enc.state()] if _enc != null else ""



func slot(i: int) -> Dictionary:
	match i:
		0:
			return {"name": "BAIT", "type": "grass", "category": "status"}
		1:
			return {"name": "ROCK", "type": "ground", "category": "physical"}
		_:
			return {"name": "SAFARI BALL", "type": "normal", "category": "status", "chip": "×%d" % balls(), "empty": balls() <= 0}



func cooldown_state(i: int) -> Array:
	var cd: float = _slot_cd[i] if i < 3 else 0.0
	if cd <= 0.0:
		return [0.0, -1.0]
	return [cd, clampf(cd / maxf(_slot_total[i], 0.01), 0.0, 1.0)]


func _process(delta: float) -> void :
	if _ended or not is_instance_valid(_w):
		return
	for i in 3:
		_slot_cd[i] = maxf(_slot_cd[i] - delta, 0.0)
	for k in ["bait", "rock", "ball"].size():
		if Input.is_action_just_pressed("move_%d" % (k + 1)):
			_act(["bait", "rock", "ball"][k])
	if not _busy:
		_enc.tick(delta)
		_check_end()
		var target: = lerpf(FAR, NEAR, _enc.closeness / Safari.MAX)
		_dist = move_toward(_dist, target, WALK * delta)
		var gp: = _p.global_position + _dir * _dist
		_w.global_position = Vector3(gp.x, _w.global_position.y, gp.z)
		_w.facing = - _dir
		var moving: = not is_equal_approx(_dist, target)
		_w.get_node("Sprite3D").position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * 0.12 if moving else 0.0


func _act(what: String) -> void :
	var idx: int = ["bait", "rock", "ball"].find(what)
	if idx < 0 or _slot_cd[idx] > 0.0:
		return
	if _busy or _ended or _enc.over != "" or not is_instance_valid(_w):
		return
	match what:
		"bait":
			_start_cd("bait")
			_busy = true
			_say_you("BAIT!")
			await _toss(Color(0.85, 0.55, 0.3), 0.13)
			if not is_instance_valid(_w):
				return
			_enc.bait()
			_say("%s is eating!" % _w.species)
			_pulse(Color(1.0, 0.95, 0.7), 3)
			_busy = false
		"rock":
			_start_cd("rock")
			_busy = true
			_say_you("ROCK!")
			await _toss(Color(0.5, 0.5, 0.52), 0.16)
			if not is_instance_valid(_w):
				return
			_enc.rock()
			_say("%s is angry!" % _w.species)
			_pulse(Color(1.0, 0.55, 0.5), 2)
			_busy = false
		"ball":
			await _throw_ball()
	_check_end()



func _start_cd(what: String) -> void :
	var after: = Safari.cooldowns_after(what)
	for i in 3:
		if float(after[i]) > float(_slot_cd[i]):
			_slot_cd[i] = float(after[i])
			_slot_total[i] = float(after[i])


func _toss(col: Color, r: float) -> void :
	var m: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = col
	s.material = mat
	m.mesh = s
	_p.get_parent().add_child(m)
	var from: = _p.global_position + Vector3(0, 1.2, 0)
	var to: Vector3 = _w.global_position + Vector3(0, 0.8, 0)
	m.global_position = from
	Audio.play_at("sfx/pokemon/ball_throw", from)
	var tw: = create_tween()
	tw.tween_method( func(t: float) -> void :
		m.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 1.4, 0), 0.0, 1.0, 0.45)
	await tw.finished
	m.queue_free()


func _pulse(col: Color, times: int) -> void :
	if not is_instance_valid(_w):
		return
	var spr: Node3D = _w.get_node("Sprite3D")
	var tw: = create_tween()
	for i in times:
		tw.tween_property(spr, "scale", Vector3.ONE * 1.12, 0.1)
		tw.tween_property(spr, "scale", Vector3.ONE, 0.1)
	var tint: = create_tween()
	tint.tween_property(spr, "modulate", col, 0.08)
	tint.tween_property(spr, "modulate", Color.WHITE, 0.4)


func _throw_ball() -> void :
	if balls() <= 0:
		_say_you("Out of SAFARI BALLS!")
		return
	_busy = true
	_start_cd("ball")
	var w: = _w
	Game.flags["safari_balls"] = balls() - 1
	_enc.balls = balls()
	var res: Dictionary = _enc.throw_ball()
	_enc.balls = balls()
	var spr_pos: Vector3 = w.get_node("Sprite3D").position
	_say_you("SAFARI BALL!")
	var ball = await CaptureFX.throw_and_wobble(Game, _p.get_parent(), _p.global_position + Vector3(0, 1.2, 0), w, "safari_ball", res.shakes)
	if ball == null:
		_busy = false
		return
	if res.caught:
		var m = w.mon
		m.owner = "player"
		m.ball = "safari_ball"
		m.met_level = m.level
		m.met_zone = SaveGame.location_name()
		m.set_friend(MonScript.FRIEND_START)
		Game.state.mark_caught(m.species)
		var where: = ""
		if Game.state.party.size() < Game.MAX_PARTY:
			Game.state.party.append(m)
		else:
			Game.state.box.append(m)
			where = "\n%s was sent to the PC box." % m.species
		Game._msg("Gotcha! %s was caught!%s" % [m.species, where], 3.0, "catch")
		Vfx.popup(ball.global_position + Vector3(0, 0.9, 0), "Gotcha! %s was caught!" % m.species, Battle.CALLOUT_COL, 1.0, "callout", 1, "safari_caught")
		Audio.clear_jingles()
		Audio.jingle("music/caught")
		w.queue_free()
		await CaptureFX.success(Game, ball)
		Game.party_changed.emit()
	else:
		_say(Capture.fail_line(res.shakes))
		await CaptureFX.release(Game, ball, w, spr_pos)
	_busy = false


func _check_end() -> void :
	if _ended or _enc == null or _enc.over == "":
		return
	_ended = true
	set_process(false)
	var over: String = _enc.over
	if over == "fled" and is_instance_valid(_w):
		_say("%s ran away!" % _w.species)
		var w: = _w
		var spr: Node3D = w.get_node("Sprite3D")
		var tw: = create_tween().set_parallel(true)
		tw.tween_property(w, "global_position", w.global_position + _dir * 7.0, 0.9).set_ease(Tween.EASE_IN)
		tw.tween_property(spr, "modulate:a", 0.0, 0.9)
		await tw.finished
		if is_instance_valid(w):
			w.queue_free()
	elif over == "out_of_balls":
		_say_you("Out of SAFARI BALLS!")
		if is_instance_valid(_w):
			_w.mode = CreatureDef.Mode.WANDER
			_w.peace_timer = 6.0
	await get_tree().create_timer(1.4).timeout
	_finish()





func player_ran() -> void :
	if _ended:
		return
	_ended = true
	set_process(false)
	_say_you("Got away safely!")
	if is_instance_valid(_w):
		_w.mode = CreatureDef.Mode.WANDER
		_w.peace_timer = 6.0
	await get_tree().create_timer(0.8).timeout
	_finish()


func _finish() -> void :
	if is_instance_valid(_w):
		for n in _w.find_children("*", "Label3D", true, false):
			n.visible = true
		_w.get_node("Sprite3D").position.y = 0.0
		if _w.mode == CreatureDef.Mode.IDLE:
			_w.mode = CreatureDef.Mode.WANDER
		_w.peace_timer = maxf(_w.peace_timer, 6.0)
	if is_instance_valid(_p):
		var cam: = Dialogue.camera_rig()
		if cam:
			cam.focus_follow(_p)
		_p.controls_enabled = true
	Game.cutscene = false
	active = false
	Battle.safari = null
	Battle.wild = null
	Battle.in_battle = false
	Audio.pop_music("battle", 0.6)
	finished.emit()
	if SafariGame.active() and SafariGame.balls_left() <= 0:
		SafariGame.end("balls")
	queue_free()
