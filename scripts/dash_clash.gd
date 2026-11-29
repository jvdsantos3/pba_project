extends Node












signal dash_clashed(a, b, result)

const ProjectileClash: = preload("res://scripts/projectile_clash.gd")
const Dex: = preload("res://scripts/dex.gd")
const BodySize: = preload("res://scripts/combat/body_size.gd")
const CLASH_SLACK: = 0.02
const KB_BASE: = 0.3
const KB_PER: = 0.025
const KB_CAP: = 1.2
const LOCK_DRAW: = 0.32
const LOCK_WIN: = 0.2
const WINNER_KEEPS: = 0.5
const COMBO_GAP: = 0.13




static func draw_move(mv: Dictionary) -> Dictionary:
	var out: = mv.duplicate()
	out["_clash_draw"] = true
	return out


static func knock_for(dmg: float) -> float:
	return 0.0 if dmg <= 0.0 else clampf(KB_BASE + KB_PER * dmg, 0.0, KB_CAP)




static func head_on(a: Node, b: Node) -> bool:
	if a.side == b.side or not (ProjectileClash.dasher_ok(a) and ProjectileClash.dasher_ok(b)):
		return false
	var to_b: Vector3 = b.global_position - a.global_position
	to_b.y = 0.0
	if to_b.length() < 0.01 or a.combat.dash_dir.dot(to_b) <= 0.0 or b.combat.dash_dir.dot( - to_b) <= 0.0:
		return false
	return not (a.combat.passes_under(b) or b.combat.passes_under(a))


func _physics_process(_delta: float) -> void :
	var dashers: Array = []
	for n in get_tree().get_nodes_in_group("combatant"):
		if is_instance_valid(n) and n.alive() and n.combat != null and ProjectileClash.dasher_ok(n):
			dashers.append(n)
	if dashers.size() < 2:
		return
	for i in dashers.size():
		for j in range(i + 1, dashers.size()):
			var a: Node = dashers[i]
			var b: Node = dashers[j]


			var to_b: Vector3 = b.global_position - a.global_position
			to_b.y = 0.0
			if to_b.length() > maxf(a.combat.reach_to(b), b.combat.reach_to(a)) + CLASH_SLACK or not head_on(a, b):
				continue
			_resolve(a, b)
			return


func _stop(body: Node) -> void :
	var c = body.combat
	c._dash_hit = true
	c.dash_t = 0.0
	c.root_t = 0.0
	c._dash_coasting = false
	c._dash_settle = false


func _resolve(a: Node, b: Node) -> void :
	var a_gen: int = a.combat.cooldown_gen
	var b_gen: int = b.combat.cooldown_gen
	a.combat.cooldown_clash = true
	b.combat.cooldown_clash = true
	await _resolve_contacts(a, b)
	for entry in [[a, a_gen], [b, b_gen]]:
		if is_instance_valid(entry[0]) and entry[0].combat.cooldown_gen == entry[1]:
			entry[0].combat.cooldown_clash = false


func _resolve_contacts(a: Node, b: Node) -> void :
	var moves: = get_node("/root/Moves")
	var vfx: = get_node("/root/Vfx")
	var battle: = get_node("/root/Battle")
	var mva: Dictionary = a.combat.dash_move
	var mvb: Dictionary = b.combat.dash_move
	var d_a: float = moves.expected_damage(a, b, mva)
	var d_b: float = moves.expected_damage(b, a, mvb)
	var result: = ProjectileClash.verdict(d_a, d_b)
	var dir: Vector3 = b.global_position - a.global_position
	dir.y = 0.0
	dir = dir.normalized()
	_stop(a)
	_stop(b)
	var h: float = maxf(a.look_height(), b.look_height())
	var mid: Vector3 = (a.global_position + b.global_position) * 0.5 + Vector3(0, 0.5 * h, 0)
	var fx: Control = vfx.style_a_clash(mid, h, Dex.type_color(String(mva.get("type", "normal"))), 
		Dex.type_color(String(mvb.get("type", "normal"))), a.ground_y())
	var lock: = LOCK_DRAW if result == ProjectileClash.DRAW else LOCK_WIN
	for body in [a, b]:
		body.combat.stun_t = maxf(body.combat.stun_t, lock + 0.05)
	if fx != null:
		fx.lock()
	if result != ProjectileClash.DRAW:
		vfx.popup(mid + Vector3(0, 0.6 * h, 0), "OVERPOWERED!", Color(0.75, 0.9, 1.0), 1.4, "clash")
	emit_signal("dash_clashed", a, b, result)
	var t: = 0.0
	var n: = 0
	while t < lock:
		await get_tree().physics_frame
		if not _both_here(a, b):
			_abort_lock(a, b, fx)
			return
		t += get_physics_process_delta_time() * battle.fight_speed()
		n += 1
		if n % 6 == 0:
			vfx.shake((0.008 + 0.012 * t / lock) * h)
	for body in [a, b]:
		if is_instance_valid(body):
			body.combat.stun_t = 0.0
	var hits_a: = maxi(int(mva.get("hits", 1)), 1)
	var hits_b: = maxi(int(mvb.get("hits", 1)), 1)
	if result == ProjectileClash.DRAW:
		ProjectileClash._blow(fx, vfx, mid, h, 1.0, 3.0, 0.28, "CLASH!", Color(1.0, 0.91, 0.63))

		var took_a: float = d_b / float(hits_b) * 0.5
		var took_b: float = d_a / float(hits_a) * 0.5
		moves.hit(a, b, draw_move(mva), dir, 0.5 / float(hits_a), true)
		moves.hit(b, a, draw_move(mvb), - dir, 0.5 / float(hits_b), true)
		a.combat.queue_knock( - dir * knock_for(took_a))
		b.combat.queue_knock(dir * knock_for(took_b))
	else:
		var win_a: bool = result == ProjectileClash.A_WINS
		ProjectileClash._blow(fx, vfx, mid, h, 0.9, 2.6, 0.2, "", Color.WHITE)
		if win_a:
			await _combo(a, b, mva, dir, hits_a)
		else:
			await _combo(b, a, mvb, - dir, hits_b)


func _both_here(a, b) -> bool:
	return is_instance_valid(a) and is_instance_valid(b) and a.alive() and b.alive()



func _abort_lock(a, b, fx) -> void :
	for body in [a, b]:
		if is_instance_valid(body):
			body.combat.stun_t = 0.0
	if is_instance_valid(fx):
		fx.queue_free()




func _combo(winner: Node, loser: Node, mv: Dictionary, dir: Vector3, hits: int) -> void :
	var moves: = get_node("/root/Moves")
	var battle: = get_node("/root/Battle")
	if hits <= 1:
		moves.hit(winner, loser, mv, dir, WINNER_KEEPS, true)
		return
	for i in hits:
		if not is_instance_valid(winner) or not is_instance_valid(loser) or not loser.alive():
			return
		var last: = i == hits - 1
		moves.hit(winner, loser, mv, dir, WINNER_KEEPS / float(hits), last)
		if not last:
			loser.combat.cancel_knock()
			loser.combat._knock = Vector3.ZERO
			await battle.fight_wait(COMBO_GAP)
