extends Node3D




















const Kit: = preload("res://scripts/tests/test_kit.gd")
const Dex: = preload("res://scripts/dex.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const SHOT_CAM_DIST: = 7.2
const DUEL_CENTER: = Vector3(0, 0, 0.1)
const DUEL_ARENA: = Vector2(18, 12)

var _gap: = 3.4
var _gap_explicit: = false


var _battle_distance: = false
var _axis: = "side"


var _dig_cancel: = ""
var _dig_exit: = false
const GROUND_BOX: = Rect2(60, 600, 180, 90)
const IMPACT_MS: = [0, 20, 40, 60, 80, 100, 120, 160, 180, 220, 300, 360, 420, 460, 500, 660, 700, 1000]
const SELF_SPECIES: = {"focus_energy": "Rattata", "charge": "Voltorb", "growth": "Bellsprout", "agility": "Hitmonchan", "meditate": "Hitmonlee", "curse": "Slowpoke", "helping_hand": "Nidoran F", "rain_dance": "Poliwag", "sweet_scent": "Oddish", "water_sport": "Psyduck", "mud_sport": "Geodude", "splash": "Magikarp"}
const DEFENSE_SPECIES: = {"harden": "Metapod", "defense_curl": "Geodude", "withdraw": "Squirtle", "reflect": "Kadabra"}
const STREAM_MOVES: = ["gust", "sand_attack", "flamethrower"]
const STATUS_MOVES: = ["growl", "tail_whip", "leer", "scary_face", "screech", "metal_sound"]

@onready var cam: Node = $CameraRig
@onready var hud: CanvasLayer = $HUD
@onready var foe_npc: Node3D = $Foe

var _shots_dir: = ""
var _hint: Label
var _impact: = false
var _last_dmg: = 0
var _foe_refill: = true

var _duel_dist: = 0.0
var _strip_only: = false
var _clip: = false
var _attacker: = "Rattata"
var _attacker_forced: = false
var _hp_frac: = 1.0

const N35D: = ["iron_tail", "aqua_tail", "poison_jab", "flail", "rage"]


const N35F: = ["heat_wave", "fire_blast", "dragon_rage", "dragon_breath", "twister"]
var _n35f: = false
const N35E: = ["cross_chop", "seismic_toss", "brick_break", "revenge", "rolling_kick", "mega_kick", "comet_punch", "close_combat"]

const IN_REACH_18: = ["bullet_seed", "icicle_spear", "bind", "wrap", "slash", "crush_claw", "dragon_claw", "fire_fang", "crunch", "super_fang", "vice_grip", "aqua_tail", "poison_jab", "flail", "rage", "iron_tail", "cross_chop", "seismic_toss", "brick_break", "revenge", "rolling_kick", "mega_kick", "comet_punch", "close_combat"]
var _n35d: = false
var _n35e: = false

const MOVES: = ["bind", "wrap", "tackle", "scratch", "hyper_beam", "solar_beam", "flamethrower", "metal_claw", "slash", "crush_claw", "dragon_claw", "fire_fang", "crunch", "super_fang", "vice_grip", "fury_swipes", "iron_tail", "aqua_tail", "poison_jab", "flail", "rage", "cross_chop", "seismic_toss", "brick_break", "revenge", "rolling_kick", "mega_kick", "comet_punch", "close_combat", "quick_attack", "pursuit", "thief", "body_slam", "skull_bash", "sucker_punch", "mach_punch", "mega_punch", "submission", "jump_kick", "slam", "wing_attack", "aerial_ace", "aqua_jet", "volt_tackle", "drill_peck", "drill_run", "dig", "megahorn", "peck", "horn_attack", "ember", "bubble", "water_gun", "razor_leaf", "poison_sting", "string_shot", "thunder_shock", "shock_wave", "rock_throw", "rapid_spin", "swift", "rock_tomb", "water_pulse", "leech_life", "astonish", "supersonic", "confusion", "stun_spore", "poison_powder", "sleep_powder", "absorb", "mega_drain", "leech_seed"]
const PROJECTILE_MOVES: = ["ember", "bubble", "water_gun", "razor_leaf", "poison_sting", "string_shot", "thunder_shock", "shock_wave", "rock_throw"]
const ATTACK_SPECIES: = {"teleport": "Alakazam", "hyper_beam": "Gyarados", "psybeam": "Butterfree", "tri_attack": "Dugtrio", "hurricane": "Pidgeot", "air_slash": "Fearow", "sonic_boom": "Pikachu", "acid": "Bulbasaur", "sludge": "Nidoking", "smog": "Nidorino", "poison_gas": "Nidoqueen", "pin_missile": "Beedrill", "bug_buzz": "Butterfree", "mud_slap": "Diglett", "mud_shot": "Sandslash", "earthquake": "Dugtrio", "earth_power": "Dugtrio", "sand_tomb": "Sandslash", "thrash": "Nidoking", "rock_slide": "Golem", "stone_edge": "Onix", "twister": "Gyarados", "dragon_breath": "Gyarados", "dragon_rage": "Gyarados", "fire_blast": "Charizard", "heat_wave": "Charizard", "close_combat": "Primeape", "comet_punch": "Mankey", "mega_kick": "Charmander", "rolling_kick": "Mankey", "revenge": "Mankey", "bind": "Onix", "wrap": "Ekans", "brick_break": "Mankey", "rage": "Primeape", "cross_chop": "Primeape", "seismic_toss": "Primeape", "slash": "Sandslash", "crush_claw": "Nidoqueen", "dragon_claw": "Charmander", "fire_fang": "Charmeleon", "crunch": "Raticate", "super_fang": "Raticate", "vice_grip": "Nidoqueen", "metal_claw": "Sandshrew", "dig": "Diglett", "peck": "Spearow", "drill_peck": "Spearow", "drill_run": "Sandshrew", "megahorn": "Nidorino", "aerial_ace": "Spearow", "aqua_jet": "Squirtle", "volt_tackle": "Pikachu", "body_slam": "Nidoqueen", "skull_bash": "Squirtle", "sucker_punch": "Primeape", "mach_punch": "Hitmonchan", "mega_punch": "Primeape", "submission": "Poliwrath", "jump_kick": "Hitmonlee", "horn_attack": "Nidoran M", "slam": "Pikachu", "iron_tail": "Pikachu", "aqua_tail": "Goldeen", "poison_jab": "Beedrill", "flail": "Goldeen", "wing_attack": "Pidgeotto", "string_shot": "Caterpie", "thunder_shock": "Pikachu", "shock_wave": "Pikachu", "rock_throw": "Geodude", "swift": "Staryu", "rock_tomb": "Geodude", "water_pulse": "Starmie", "leech_life": "Zubat", "astonish": "Zubat", "supersonic": "Zubat", "confusion": "Butterfree", "stun_spore": "Paras", "poison_powder": "Paras", "sleep_powder": "Butterfree", "absorb": "Bulbasaur", "mega_drain": "Bulbasaur", "leech_seed": "Bulbasaur"}
var _move: = "tackle"
var _chev_audit: = false
var _proj_audit: = false
var _proj_shots: = false
var _revenge_incoming: = false
var _force_miss: = false
var _target_override: = ""
var _seq: PackedFloat32Array = PackedFloat32Array()
var _status_shots: = false
var _stream_shots: = false
var _buff_shots: = false
var _moon_shots: = false
var _self_shots: = false
var _released: = false

var _light_shots: = false
var _light_scene: = "daylight"
var _env: Environment
var _sun: DirectionalLight3D
var _bg_mode: = Environment.BG_SKY
var _bg_color: = Color.BLACK
var _env_ambient: = 0.55
var _env_ambient_col: = Color(0.9, 0.85, 0.8)
var _amb_source: = Environment.AMBIENT_SOURCE_SKY


func _ready() -> void :
	_hide_touch()
	_setup_light_scene()

	get_node("/root/Settings").battle_speed = 1
	get_node("/root/Moves").hit_landed.connect(_on_hit)
	get_node("/root/Moves").move_released.connect( func(user, _mv):
		if user == Battle.partner:
			_released = true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
		elif a == "--n35d":
			_n35d = true
			_move = "iron_tail"
		elif a == "--n35f":
			_n35f = true
			_move = "heat_wave"
		elif a == "--n35e":
			_n35e = true
			_move = "cross_chop"
		elif a == "--revenge-hit":
			_revenge_incoming = true
		elif a == "--clip":
			_clip = true
		elif a == "--strip":
			_strip_only = true
		elif a.begins_with("--attacker="):
			_attacker = a.substr(11)
			_attacker_forced = true
		elif a.begins_with("--move=") and not Dex.move(a.substr(7)).is_empty():
			_move = a.substr(7)
		elif a.begins_with("--target="):
			_target_override = a.substr(9)
		elif a.begins_with("--gap="):
			_gap = maxf(float(a.substr(6)), 1.0)
			_gap_explicit = true
		elif a.begins_with("--hp="):
			_hp_frac = clampf(float(a.substr(5)) / 100.0, 0.01, 1.0)
		elif a == "--battle-distance":
			_battle_distance = true
		elif a.begins_with("--axis="):
			_axis = a.substr(7)
		elif a.begins_with("--dig-cancel="):
			_dig_cancel = a.substr(13)
		elif a == "--dig-exit":
			_dig_exit = true
		elif a == "--moon-shots":
			_moon_shots = true
		elif a == "--self-buff-shots":
			_self_shots = true
		elif a == "--buff-shots":
			_buff_shots = true
		elif a == "--stream-shots":
			_stream_shots = true
		elif a == "--status-shots":
			_status_shots = true
		elif a == "--proj-shots":
			_proj_shots = true
		elif a == "--miss":
			_force_miss = true
		elif a.begins_with("--seq="):
			for part in a.substr(6).split(","):
				_seq.append(float(part))
		elif a == "--chev-audit":
			_chev_audit = true
		elif a == "--proj-audit":
			_proj_audit = true
		elif a == "--light-shots":
			_light_shots = true
		elif a == "--night":
			_light_scene = "night"
		elif a == "--dark-room":
			_light_scene = "dark_room"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--move=") and not Dex.move(argument.substr(7)).is_empty():
			_move = argument.substr(7)
	if _move in ["fire_blast", "dragon_rage", "dragon_breath", "twister"] and not _gap_explicit:
		_gap = 6.0
	if _move in IN_REACH_18 and not _gap_explicit:
		_gap = 1.8
	if _move in STREAM_MOVES or _stream_shots:
		_attacker = "Pidgey"
	if _attacker == "Rattata" and ATTACK_SPECIES.has(_move) and not _attacker_forced:
		_attacker = ATTACK_SPECIES[_move]
	if _move in SELF_SPECIES:
		_attacker = SELF_SPECIES[_move]
	elif _move in DEFENSE_SPECIES:
		_attacker = DEFENSE_SPECIES[_move]
	elif _buff_shots:
		_move = "harden"
		_attacker = "Metapod"
	_build_hint()
	await get_tree().process_frame
	if _clip:
		await _run_clip()
	elif _shots_dir != "":
		await _run_shots()
	else:
		await _start_fight()
		await _wait(0.3)
		_place_and_frame(_battle_distance)
		_refill_foe()


func _exit_tree() -> void :
	Engine.time_scale = 1.0




func _hide_touch() -> void :
	var touch: = get_node_or_null("/root/Touch")
	if touch != null:
		touch._disable_mouse_touch()
		touch.forced = false
		touch.mode = 0
		touch._seen = false
		touch.visible = false
		touch.set_process(false)
		touch.set_process_input(false)
	Controls.emulate_touch = false
	Controls._device = "keyboard"
	if hud != null:

		if hud.battle_log != null:
			hud.battle_log.visible = false
			hud.battle_log.set_process(false)
	if hud != null and hud.battle_hud != null:
		var bh = hud.battle_hud
		for b in bh._moves:
			b.modulate.a = 0.0
		for key in ["_items_btn", "_jump_btn", "_sprint_btn", "_swap_btn", "_party_btn"]:
			var n = bh.get(key)
			if n != null:
				n.modulate.a = 0.0


func _hint_text() -> String:
	var hp: = " · H HP %d%%" % int(round(_hp_frac * 100.0)) if _move == "flail" else ""
	var rage: = ""
	match _move:
		"revenge": rage = " · B incoming hit: %s" % ("ON" if _revenge_incoming else "OFF")
		"rage": rage = " · B foe attacks (build Rage)"
		"brick_break": rage = " · B foe casts Reflect / Light Screen"
		"bind", "wrap": rage = " · B foe fights back (normal Tackle cooldown)"
	return "SPACE %s%s%s · Q or [ / ] next/prev move · arrows move · R reset" % [Dex.move(_move).name, hp, rage]


func _build_hint() -> void :
	var cl: = CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	_hint = Label.new()
	_hint.text = _hint_text()
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 2)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -46
	_hint.offset_bottom = -20
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_child(_hint)




func _unhandled_input(e: InputEvent) -> void :
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_SPACE:
			_fire()
		KEY_Q:
			await _step_move(1)
		KEY_R:
			_reset_positions()
		KEY_B:
			if _move == "revenge":
				_revenge_incoming = not _revenge_incoming
				_hint.text = _hint_text()
			if _move == "brick_break" and is_instance_valid(Battle.wild):
				var foe: Node = Battle.wild
				var screen: = "light_screen" if foe.combat.screens.has("reflect") else "reflect"
				foe.clear_cooldowns()
				foe.restore_pp()
				get_node("/root/Moves").use(foe, screen)
			if _move in ["bind", "wrap"] and is_instance_valid(Battle.wild):
				get_node("/root/Moves").use(Battle.wild, "tackle", true)
			elif _move == "rage":
				_rage_foe_attack()
		KEY_H:
			if _move == "flail":
				_hp_frac = {1.0: 0.45, 0.45: 0.08, 0.08: 1.0}.get(_hp_frac, 1.0)
				_apply_hp()
				_hint.text = _hint_text()
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			await _step_move(-1 if e.physical_keycode == KEY_BRACKETLEFT else 1)
		KEY_N:
			_apply_light_scene("night" if _light_scene != "night" else "daylight")
		KEY_M:
			_apply_light_scene("dark_room" if _light_scene != "dark_room" else "daylight")
		_:
			return
	get_viewport().set_input_as_handled()




func _step_move(dir: int) -> void :
	var all: Array = N35F if _n35f else (N35E if _n35e else (N35D if _n35d else MOVES + STATUS_MOVES + STREAM_MOVES + DEFENSE_SPECIES.keys() + SELF_SPECIES.keys()))
	_move = all[posmod(all.find(_move) + dir, all.size())]
	if not _gap_explicit:
		_gap = 6.0 if _move in ["fire_blast", "dragon_rage", "dragon_breath", "twister"] else (1.8 if _move in IN_REACH_18 else 3.4)
	_hint.text = _hint_text()
	var species: String = SELF_SPECIES.get(_move, DEFENSE_SPECIES.get(_move, ""))
	if species != "" and is_instance_valid(Battle.partner) and Battle.partner.species != species:
		_attacker = species
		await _restart_fight()
	elif not _attacker_forced and ATTACK_SPECIES.has(_move) and is_instance_valid(Battle.partner)\
	and Battle.partner.species != ATTACK_SPECIES[_move]:
		_attacker = ATTACK_SPECIES[_move]
		await _restart_fight()
	if not _move in MOVES or _move in ["slash", "crush_claw", "dragon_claw", "crunch", "super_fang", "cross_chop", "seismic_toss", "brick_break", "revenge", "rolling_kick", "mega_kick", "comet_punch", "close_combat"]:
		_reset_positions()

func _fire() -> void :
	if Battle.in_battle and is_instance_valid(Battle.partner):
		var p = Battle.partner
		if is_instance_valid(p.combat.binding):
			return
		if _move not in ["bind", "wrap"]:
			p.clear_cooldowns()
			p.restore_pp()
		if get_node("/root/Moves").use(p, _move) and _move == "revenge" and _revenge_incoming:
			_revenge_foe_hit(p, p.combat.prepare_gen)


func _reset_positions() -> void :
	for shot in get_tree().get_nodes_in_group("style_a_projectile"):
		if is_instance_valid(shot) and String(shot.mv.get("id", "")) == "dragon_rage":
			shot.queue_free()
	for group in ["fire_blast_fx", "dragon_rage_fx", "dragon_breath_fx", "twister_fx"]:
		for fx in get_tree().get_nodes_in_group(group):
			fx.queue_free()
	if Battle.in_battle and is_instance_valid(Battle.partner) and is_instance_valid(Battle.wild):
		_place_and_frame(_battle_distance)
		_refill_foe()



func _apply_hp() -> void :
	if not is_instance_valid(Battle.partner):
		return
	var p = Battle.partner
	p.hp = maxi(1, int(round(float(p.max_hp) * _hp_frac)))
	if p.mon:
		p.mon.hp = p.hp
	p.refresh_label()


func _refill_foe() -> void :
	var f = Battle.wild
	if not is_instance_valid(f):
		return
	if _move == "close_combat":
		f.max_hp = maxi(f.max_hp, 500)
	f.hp = f.max_hp
	if f.mon:
		f.mon.hp = f.hp
	f.refresh_label()


func _on_hit(_u, target, info) -> void :
	if is_instance_valid(Battle.wild) and target == Battle.wild:
		_last_dmg = int(info.get("damage", 0))
		print("[move_feel] hit %s damage=%d" % [str(info.get("move", "")), _last_dmg])
		_impact = true
		if _foe_refill:
			_refill_foe()






func _start_fight() -> void :
	if Battle.in_battle:
		Battle.end_battle("fled")
	await _wait_until( func(): return not Battle.in_battle)
	var you = MonScript.create(_attacker, 5)
	you.moves = MOVES.duplicate()
	Kit.reset_party([you])
	var foe_species: = "Sandshrew" if _moon_shots or _move in ["leech_life", "astonish", "supersonic", "confusion", "stun_spore", "poison_powder", "sleep_powder", "absorb", "mega_drain", "leech_seed", "drill_run", "dig", "mud_slap", "mud_shot", "earthquake", "earth_power", "sand_tomb"] else "Pidgey"
	var foe = MonScript.create(_target_override if _target_override != "" else foe_species, 5)
	foe.moves = []
	foe.owner = "Foe"
	Battle.start_trainer_battle(foe_npc, "FOE", [foe], {
		"ai_think_scale": 1.0, "center": DUEL_CENTER, "arena": DUEL_ARENA, 
		"scripted": true, "intro_text": "Duel!"})
	await _await_fight()
	if is_instance_valid(Battle.partner):


		Battle.partner.combat.fish = false
		var c = Battle.partner.combat
		var sa: = StyleA.params(get_node("/root/Moves").Dex.move(_move))
		print("[move_feel] move=%s style_a=%s" % [_move, str(sa)])
		var apex_m: float = (float(sa.hop_h) * Battle.partner.look_height()) if float(sa.hop_h) > 0.0\
		else float(sa.hop) * c.jump_height
		print("[move_feel] attacker %s: jump_height=%.2f m, hop apex=%.3f m" % [
			Battle.partner.species, c.jump_height, apex_m])




func _capture_chevron_audit() -> void :
	await _wait(0.3)
	_place_and_frame( not OS.get_cmdline_user_args().has("--close"))
	await _wait(1.2)
	Engine.time_scale = 0.25
	_impact = false
	_fire()
	for i in 60:
		await _shot("audit_%02d" % i)
	Engine.time_scale = 1.0
	print("[move_feel] chevron audit done")




func _run_clip() -> void :
	get_node("/root/Moves").accuracy_scale = 1000.0
	_foe_refill = true
	await _start_fight()
	await _wait(0.3)
	_place_and_frame(_battle_distance)
	_refill_foe()
	await _wait(0.8)
	print("[move_feel] clip_start_frame=%d" % Engine.get_frames_drawn())
	for slow in [1.0, 1.0, 0.35]:
		_hint.text = "%s  -  %s" % [_move.replace("_", " ").to_upper(), "1x" if slow == 1.0 else "slow motion"]
		Engine.time_scale = slow
		_fire()
		if _move in ["bind", "wrap"]:
			await _wait(5.0)
			if is_instance_valid(Battle.partner.combat.binding):
				Battle.partner.combat.binding.release()
			await _wait(0.95)
		else:
			await _wait(2.2 if _move == "heat_wave" else 3.9 if _move == "seismic_toss" else 1.9 * slow)
		Engine.time_scale = 1.0
		_reset_positions()
		await _wait(0.5)
	get_tree().quit()



func _capture_proj_audit() -> void :
	await _wait(0.3)
	_place_and_frame( not OS.get_cmdline_user_args().has("--close"))
	await _wait(1.2)
	Engine.time_scale = 0.15
	_impact = false
	_fire()
	for i in 60:
		await _shot("audit_%02d" % i)
	Engine.time_scale = 1.0
	print("[move_feel] projectile audit done")


func _restart_fight() -> void :
	if Battle.in_battle:
		Battle.end_battle("fled")
	await _wait_until( func(): return not Battle.in_battle)
	await _wait(0.3)
	await _start_fight()


func _await_fight() -> void :
	await _wait_until( func(): return Battle.in_battle and not Battle._intro\
	and is_instance_valid(Battle.partner) and is_instance_valid(Battle.wild))



func _place_and_frame(natural_camera: = false, above: = false) -> void :
	var p = Battle.partner
	var f = Battle.wild
	if not is_instance_valid(p) or not is_instance_valid(f):
		return
	if _duel_dist <= 0.0:
		_duel_dist = cam._dist
	var half: = _gap * 0.5
	if _move in IN_REACH_18 and not _gap_explicit:
		half *= Dex.dist_scale
	if _move in STREAM_MOVES:
		half = 1.3
		p.combat.flight = Combatant.Flight.GROUNDED
		p.combat.alt_override_t = 0.0
		p.combat.air_h = 0.0
		p.combat.air_t = 0.0
	var diag: = half * 0.7071
	var player_spot: = Vector3(half, 0.1, 0.0)
	var foe_spot: = Vector3( - half, 0.1, 0.0)
	if _axis == "away":
		player_spot = Vector3(0, 0.1, half)
		foe_spot = Vector3(0, 0.1, - half)
	elif _axis == "toward":
		player_spot = Vector3(0, 0.1, - half)
		foe_spot = Vector3(0, 0.1, half)
	elif _axis == "diagonal":
		player_spot = Vector3(diag, 0.1, diag)
		foe_spot = Vector3( - diag, 0.1, - diag)
	elif _axis == "diagonal_near":
		player_spot = Vector3( - diag, 0.1, - diag)
		foe_spot = Vector3(diag, 0.1, diag)
	if above:
		player_spot = Vector3(0, 0.1, - half)
		foe_spot = Vector3(0, 0.1, half)
	p.global_position = player_spot
	f.global_position = foe_spot
	p.velocity = Vector3.ZERO
	f.velocity = Vector3.ZERO
	p.facing = (foe_spot - player_spot).normalized()
	f.facing = - p.facing
	f.mode = Creature.Mode.DUMMY
	f.immortal = true
	f.ai_uses_moves = false
	f.dummy_style = 0


	f.combat.flight = Combatant.Flight.GROUNDED
	f.combat.alt_override_t = 0.0
	f.combat.air_t = 0.0
	f.combat.air_h = 0.0
	f.global_position.y = f.ground_y()
	p.clear_cooldowns()
	p.restore_pp()
	p.clear_status()
	f.clear_status()
	if _move in ["absorb", "mega_drain", "leech_life", "leech_seed"]:
		p.hp = maxi(1, p.max_hp - 14)
		if p.mon:
			p.mon.hp = p.hp
		p.refresh_label()
	p.combat.clear_rage()
	p.stages.clear()
	f.stages.clear()
	p.combat.screens.clear()
	f.combat.screens.clear()
	if _move == "flail":
		_apply_hp()
	if natural_camera:
		cam.focus_fixed(DUEL_CENTER, _duel_dist)
	else:
		var framing: = (player_spot + foe_spot) * 0.5
		if _move == "seismic_toss":
			framing.y += p.look_height() * 0.65
			framing += p.facing * 2.5
		if _move == "mega_kick":
			framing += p.facing * 2.0
		if _move in ["bind", "wrap"]:
			framing.y += maxf(p.look_height(), f.look_height()) * 0.35
		var shot_dist: = 12.0 if _move == "seismic_toss" or _move in ["bind", "wrap"] else SHOT_CAM_DIST
		cam.focus_fixed(framing, shot_dist + maxf(_gap - 3.4, 0.0) * 0.9)
	_hide_touch()
	_clear_callouts()



func _clear_callouts() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null or not is_instance_valid(vfx._fx):
		return
	for p in vfx._fx._root.get_children():
		if String(p.get("style")) in ["callout", "move"]:
			p.queue_free()




func _run_shots() -> void :
	Engine.time_scale = 1.0
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	get_node("/root/Moves").accuracy_scale = 1000.0
	get_node("/root/Moves").debug_force_miss = _force_miss
	_foe_refill = true
	await _start_fight()
	if _move == "seismic_toss":
		await _capture_seismic_throw()
		get_tree().quit()
		return
	if _light_shots:
		await _capture_light_pack()
		get_tree().quit()
		return
	if _moon_shots:
		await _capture_moon_pack()
		get_tree().quit()
		return
	if _proj_audit:
		await _capture_proj_audit()
		get_tree().quit()
		return
	if _chev_audit:
		await _capture_chevron_audit()
		get_tree().quit()
		return
	if _proj_shots:
		await _capture_projectile_pack()
		get_tree().quit()
		return
	if _dig_cancel != "" or _dig_exit:
		await _capture_dig_life()
		get_tree().quit()
		return
	if not _seq.is_empty():
		await _capture_seq_shots()
		get_tree().quit()
		return
	if _self_shots:
		await _capture_self_pack()
		get_tree().quit()
		return
	if _buff_shots:
		await _capture_buff_pack()
		get_tree().quit()
		return
	if _stream_shots:
		await _capture_stream_pack()
		get_tree().quit()
		return
	if _status_shots:
		await _capture_status_pack()
		get_tree().quit()
		return
	if _strip_only:
		await _capture_strip(160)
		await _capture_dash_strip()
		print("[move_feel] strip-only done")
		get_tree().quit()
		return
	await _capture_sequence()
	await _capture_strip(1000 if _move in ["mega_kick", "close_combat"] else 500 if _move in ["revenge", "rolling_kick", "comet_punch"] else 300)
	if _move in ["revenge", "rolling_kick", "mega_kick", "comet_punch", "close_combat"]:
		print("[move_feel] N35e contact review done")
		get_tree().quit()
		return
	if _move in PROJECTILE_MOVES:
		await _capture_duel_frame()
		await _measure_projectile_time()
		await _measure_hitstop()
		print("[move_feel] shots done")
		get_tree().quit()
		return
	await _capture_dash_strip()
	await _capture_duel_frame()
	await _measure_timings()
	await _measure_hitstop()
	print("[move_feel] shots done")
	get_tree().quit()





func _capture_light_pack() -> void :
	var base: = _shots_dir
	DirAccess.make_dir_recursive_absolute(base)
	var vfx: = get_node_or_null("/root/Vfx")
	for scene in ["night", "dark_room", "daylight"]:
		_apply_light_scene(String(scene))
		for id in ["thunder_shock", "shock_wave", "charge"]:
			_move = id
			_attacker = {"thunder_shock": "Pikachu", "shock_wave": "Pikachu", "charge": "Voltorb"}[id]
			_hint.text = _hint_text()
			await _restart_fight()
			_frame_light()
			await _wait(0.8)
			var grab_at: float = float({"thunder_shock": 0.36, "shock_wave": 0.47, "charge": 0.52}[id])
			_shots_dir = base.path_join("%s/%s" % [scene, id])
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			var seen: = {}
			for on in [false, true]:
				if vfx != null:
					vfx.light_fx().enabled = on
				await _restart_fight()
				_frame_light()
				_refill_foe()
				await _wait(1.2)
				_fire()
				await _wait(grab_at)
				var img: = await _grab_light_frame("light_%s" % ("on" if on else "off"))
				var mark = Battle.partner if id == "charge" else Battle.wild
				if is_instance_valid(mark):
					var fb: = _floor_near_foe(mark)
					var sb: = _sprite_box(mark)
					var fs: = _box_stats(img, fb)
					var ss: = _box_stats(img, sb)
					seen["on" if on else "off"] = {"floor": fs.mean, "foe": ss.mean}
					_print_frame_heights("light_%s" % id)
			if vfx != null:
				vfx.light_fx().enabled = true
			var a: Dictionary = seen.get("off", {})
			var b: Dictionary = seen.get("on", {})
			if not a.is_empty() and not b.is_empty():
				print("[electric_light] %s/%s mark=%s floor mean %.3f -> %.3f (%+.3f) | sprite %.3f -> %.3f (%+.3f)" % [
					scene, id, ("user" if id == "charge" else "foe"), 
					a.floor.r, b.floor.r, b.floor.r - a.floor.r, 
					a.foe.r, b.foe.r, b.foe.r - a.foe.r])
	_shots_dir = base
	_apply_light_scene("daylight")


func _grab_light_frame(name: String) -> Image:
	_clear_callouts()
	await RenderingServer.frame_post_draw
	var img: = get_viewport().get_texture().get_image()
	_save_img(img, _shots_dir.path_join(name + ".png"))
	return img



func _frame_light() -> void :
	_place_and_frame(true)
	if _duel_dist > 0.0:
		cam.focus_fixed(DUEL_CENTER, _duel_dist * 0.86)



func _floor_near_foe(body) -> Rect2:
	var feet: Vector2 = _cam().unproject_position(body.global_position)
	return Rect2(feet.x - 70.0, feet.y + 8.0, 140.0, 62.0)



func _setup_light_scene() -> void :
	var we: = get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun: = get_node_or_null("Sun") as DirectionalLight3D
	if we == null or we.environment == null or sun == null:
		return
	_env = we.environment.duplicate(true)
	we.environment = _env
	_sun = sun
	_bg_mode = _env.background_mode
	_bg_color = _env.background_color
	_env_ambient = _env.ambient_light_energy
	_env_ambient_col = _env.ambient_light_color
	_amb_source = _env.ambient_light_source
	_apply_light_scene(_light_scene)


func _apply_light_scene(kind: String) -> void :
	if _env == null or _sun == null:
		return
	_light_scene = kind
	_env.background_mode = _bg_mode
	_env.background_color = _bg_color
	_sun.visible = true
	_sun.light_energy = 1.5
	_env.ambient_light_energy = _env_ambient
	_env.ambient_light_color = _env_ambient_col
	_env.ambient_light_source = _amb_source
	match kind:
		"night":
			_sun.visible = false
			_env.background_mode = Environment.BG_COLOR
			_env.background_color = Color(0.02, 0.03, 0.07)
			_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			_env.ambient_light_energy = 0.12
			_env.ambient_light_color = Color(0.2, 0.26, 0.5)
		"dark_room":
			_sun.visible = false
			_env.background_mode = Environment.BG_COLOR
			_env.background_color = Color(0.0, 0.0, 0.0)
			_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			_env.ambient_light_energy = 0.0
			_env.ambient_light_color = Color(0.05, 0.06, 0.1)
	if _hint != null:
		_hint.text = _hint_text()




func _capture_status_pack() -> void :
	var base: = _shots_dir
	var ids: Array = [_move] if _move != "tackle" else STATUS_MOVES
	var layouts: = ["close", "duel", "above_close", "above_duel"] if ids.size() == 1 else ["close", "duel"]
	for layout in layouts:
		for id in ids:
			_move = id
			_hint.text = "SPACE %s · [ / ] move · arrows move · R reset" % Dex.move(_move).name
			_shots_dir = base.path_join(layout + "/" + id)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			_place_and_frame(String(layout).ends_with("duel"), String(layout).begins_with("above"))
			await _wait(1.0)
			await _shot("pre_move", true)
			var pre: = _box_stats(Image.load_from_file(_shots_dir.path_join("pre_move.png")), GROUND_BOX)
			_released = false
			_fire()
			await _wait_until( func(): return Battle.partner.combat.prepare_t <= Battle.partner.combat.prepare_total * 0.55)
			await _shot("windup", true)
			await _wait_until( func(): return _released)
			await _shot("release", true)
			await _wait(0.1)
			await _shot("plus010", true)
			await _wait(0.2)
			await _shot("plus030", true)
			await _wait(0.25)
			await _shot("plus055", true)
			await _wait(0.15)
			await _shot("settled", true)
			var mv: = Dex.move(id)
			var actual: int = Battle.wild.stages.get(String(mv.stat), 0)
			print("[status_moves] %s %s: stage=%d expected=%d scale=%s" % [
				layout, id, actual, int(mv.stages), Battle.partner.sprite.scale])
			assert (actual == int(mv.stages), "status move did not apply its stage change")
			for file in ["windup.png", "release.png", "plus010.png", "plus030.png"]:
				_save_ground_delta(pre, file)
	_shots_dir = base



func _capture_sequence() -> void :
	await _wait(0.3)
	_place_and_frame(_battle_distance)
	await _wait(1.0)
	await RenderingServer.frame_post_draw
	var pre: = get_viewport().get_texture().get_image()
	_save_img(pre, _shots_dir.path_join("pre_move.png"))
	var ground_pre: = _box_stats(pre, GROUND_BOX)
	print("[move_feel] pre-move ground mean=(%.3f, %.3f, %.3f)" % [
		ground_pre.mean.r, ground_pre.mean.g, ground_pre.mean.b])
	_impact = false
	_last_dmg = 0
	_fire()
	var wind: = false
	var formed: = false
	var mid: = false
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
		var c = Battle.partner.combat
		if not wind and c.prepare_t > 0.0 and c.prepare_t <= c.prepare_total * 0.55:
			wind = true
			await _shot("windup")
		elif not formed and c.prepare_t > 0.0 and c.prepare_t <= c.prepare_total * 0.2:

			formed = true
			await _shot("formed")
		elif not mid and ((c.dash_t > 0.0 and c.dash_progress() >= 0.45) or _proj_progress() >= 0.45):
			mid = true
			await _shot("middash")
		if _impact:
			print("[move_feel] hit landed dmg=%d" % _last_dmg)
			await _shot("impact", true)
			break
	await _wait(0.1)
	await _shot("plus010")
	await _wait(0.2)
	await _shot("plus030")
	_save_ground_delta(ground_pre, "impact.png")



func _capture_strip(max_ms: = 300) -> void :
	await _restart_fight()
	await _wait(0.3)
	_place_and_frame(_battle_distance)
	await _wait(1.0)
	await RenderingServer.frame_post_draw
	var ground_pre: = _box_stats(get_viewport().get_texture().get_image(), GROUND_BOX)


	Engine.time_scale = 0.25
	_impact = false
	_last_dmg = 0
	_fire()
	var t0: = -1
	var next: = 0
	var guard: = Time.get_ticks_msec()
	while next < IMPACT_MS.size() and int(IMPACT_MS[next]) <= max_ms and Time.get_ticks_msec() - guard < 20000:
		await get_tree().process_frame
		if t0 < 0:
			if _impact:
				t0 = Time.get_ticks_msec()
			continue
		var ms: = int((Time.get_ticks_msec() - t0) * 0.25)
		while next < IMPACT_MS.size() and ms >= int(IMPACT_MS[next]):
			await _shot("impact_%03dms" % int(IMPACT_MS[next]), next == 0)
			print("[move_feel] strip target %d ms (animation t=%d ms)" % [
				int(IMPACT_MS[next]), int((Time.get_ticks_msec() - t0) * 0.25)])
			next += 1
	Engine.time_scale = 1.0
	_save_ground_delta(ground_pre, "impact_000ms.png")



func _capture_dash_strip() -> void :
	await _restart_fight()
	await _wait(0.3)
	_place_and_frame()
	await _wait(1.0)
	_impact = false
	_fire()

	var guard: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - guard < 8000:
		await get_tree().process_frame
		var c = Battle.partner.combat
		if c.dash_t > 0.0:
			break



	Engine.time_scale = 0.25
	for i in 5:
		var target: = 0.4 + 0.15 * float(i)
		var guard2: = Time.get_ticks_msec()
		while Battle.partner.combat.dash_t > 0.0 and Battle.partner.combat.dash_progress() < target\
		and Time.get_ticks_msec() - guard2 < 4000:
			await get_tree().process_frame
		await _shot("dash_%d" % (i + 1))
		_print_ghosts("dash_%d" % (i + 1))
	Engine.time_scale = 1.0



func _capture_duel_frame() -> void :
	await _restart_fight()
	await _wait(0.3)
	_place_and_frame(true)
	await _wait(1.2)
	_impact = false
	_fire()

	var guard_t: = Time.get_ticks_msec()
	while not _impact and _proj_progress() < 0.45 and Time.get_ticks_msec() - guard_t < 8000:
		await get_tree().process_frame
	if not _impact:
		_freeze_projectiles(true)
		await _shot("duel_travel")
		_freeze_projectiles(false)
	var guard: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - guard < 8000:
		await get_tree().process_frame
		if _impact:
			break
	await _wait(0.04)
	_clear_callouts()
	await RenderingServer.frame_post_draw
	_print_frame_heights("duel_impact")
	var camera: = _cam()
	var h_px: = 0.0
	var foe: = Battle.wild
	if is_instance_valid(foe):
		h_px = _sprite_box(foe).size.y
	var spark_px: = 0.0
	for n in get_tree().get_nodes_in_group("style_a_spark"):
		if is_instance_valid(n) and h_px > 0.0:


			spark_px = 1.24 * float(n.k) * float(n.body_h) * (h_px / maxf(foe.look_height(), 0.001))
	var img: = get_viewport().get_texture().get_image()
	_save_img(img, _shots_dir.path_join("duel_impact.png"))
	var white: int = int(_box_stats(img, _sprite_box(foe)).white)
	print("[move_feel] duel impact: foe H=%.1f px  spark width=%.1f px (measured white px=%d)" % [
		h_px, spark_px, white])


func _save_ground_delta(pre: Dictionary, file: String) -> void :
	var img: = Image.load_from_file(_shots_dir.path_join(file))
	if img == null:
		return
	var g: = _box_stats(img, GROUND_BOX)
	print("[move_feel] far ground dR=%+.3f dG=%+.3f dB=%+.3f (limit ±0.05)" % [
		g.mean.r - pre.mean.r, g.mean.g - pre.mean.g, g.mean.b - pre.mean.b])


func _shot(name: String, measure: = false) -> void :
	_clear_callouts()
	await RenderingServer.frame_post_draw
	_print_frame_heights(name)
	var img: = get_viewport().get_texture().get_image()
	_save_img(img, _shots_dir.path_join(name + ".png"))
	if name == "windup":
		var c = Battle.partner.combat
		print("[move_feel] windup prepare_ring=%s (dash wind-ups have no ring) squash=%s lean=%.3f m" % [
			str(c._prepare_fx != null), str(Battle.partner.sprite.scale), Battle.partner.sprite.position.x])

	if measure and is_instance_valid(Battle.wild):
		var st: = _box_stats(img, _sprite_box(Battle.wild))
		print("[move_feel] %s foe near-white px=%d in %d px box" % [name, st.white, st.n])
	if name == "impact_040ms" and is_instance_valid(Battle.wild):
		_spark_stats(img, _sprite_box(Battle.wild))




func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()



func _sprite_box(body) -> Rect2:
	var cam: = _cam()
	var spr: Sprite3D = body.sprite
	var feet: Vector3 = body.global_position
	var head: Vector3 = feet + Vector3(0, body.look_height(), 0)
	var fs: = cam.unproject_position(feet)
	var hs: = cam.unproject_position(head)
	var h_px: = absf(fs.y - hs.y)
	var aspect: = 1.0
	if spr != null and spr.texture != null and spr.hframes > 0 and spr.vframes > 0:
		var fw: = float(spr.texture.get_width()) / float(spr.hframes)
		var fh: = float(spr.texture.get_height()) / float(spr.vframes)
		aspect = (fw / fh) * (spr.scale.x / spr.scale.y)
	var w_px: = h_px * aspect
	var mid: = (fs + hs) * 0.5
	return Rect2(mid - Vector2(w_px, h_px) * 0.5, Vector2(w_px, h_px))


func _print_frame_heights(label: String) -> void :
	var vp: Vector2 = get_viewport().get_visible_rect().size
	for body in [Battle.partner, Battle.wild]:
		if not is_instance_valid(body):
			print("[move_feel] %s  missing fighter" % label)
			continue
		var box: = _sprite_box(body)
		var on: = box.position.x >= 0.0 and box.position.y >= 0.0\
		and box.end.x <= vp.x and box.end.y <= vp.y
		print("[move_feel] %s  %-7s H=%5.1f px  x=[%.0f,%.0f] y=[%.0f,%.0f]  %s" % [label, 
			"partner" if body == Battle.partner else "foe", box.size.y, 
			box.position.x, box.end.x, box.position.y, box.end.y, "ON" if on else "OFF-SCREEN"])



func _print_ghosts(label: String) -> void :
	if not is_instance_valid(Battle.partner):
		return
	var cam: = _cam()
	var body: = cam.unproject_position(Battle.partner.global_position)
	var lift: float = Battle.partner.sprite.position.y
	var pts: Array = []
	for n in get_tree().get_nodes_in_group("style_a_ghost"):
		if n is Node3D and is_instance_valid(n):
			pts.append(cam.unproject_position(n.global_position))
	pts.sort_custom( func(a, b): return a.x < b.x)
	var gaps: = ""
	for i in range(1, pts.size()):
		gaps += "%.0f " % (pts[i].x - pts[i - 1].x)
	var spread: float = (pts[-1].x - pts[0].x) if pts.size() > 1 else 0.0
	var xy: = ""
	for q in pts:
		xy += "(%.0f,%.0f) " % [q.x, q.y]

	var lifted: = cam.unproject_position(Battle.partner.global_position + Vector3(0, lift, 0))

	var apex: = Battle.partner.combat._dash_hop_h
	var apex_pt: = cam.unproject_position(Battle.partner.global_position + Vector3(0, apex, 0))
	print("[move_feel] %s ghosts=%d body=(%.0f,%.0f) ghost_xy=%s gaps=[%s] spread=%.0f px  hop=%.3f m (%.0f px)  apex=%.3f m (%.0f px)" % [
		label, pts.size(), body.x, body.y, xy, gaps, spread, lift, absf(lifted.y - body.y), 
		apex, absf(apex_pt.y - body.y)])


func _box_stats(img: Image, rect: Rect2) -> Dictionary:
	if img == null:
		return {"mean": Color.BLACK, "white": 0, "n": 0}
	var x0: = maxi(int(rect.position.x), 0)
	var y0: = maxi(int(rect.position.y), 0)
	var x1: = mini(int(rect.end.x), img.get_width() - 1)
	var y1: = mini(int(rect.end.y), img.get_height() - 1)
	var r: = 0.0
	var g: = 0.0
	var b: = 0.0
	var n: = 0
	var white: = 0
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px: = img.get_pixel(x, y)
			r += px.r
			g += px.g
			b += px.b
			n += 1
			if px.r > 0.85 and px.g > 0.85 and px.b > 0.85:
				white += 1
	return {"mean": Color(r / maxi(n, 1), g / maxi(n, 1), b / maxi(n, 1)), "white": white, "n": n}


func _save_img(img: Image, path: String) -> void :
	if img == null:
		return
	if img.get_width() != 1280 or img.get_height() != 720:
		img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	img.save_png(path)




func _spark_stats(img: Image, foe_box: Rect2) -> void :


	var pad_x: = foe_box.size.y * 0.7
	var pad_y: = foe_box.size.y * 0.15
	var r: = Rect2(foe_box.position - Vector2(pad_x, pad_y), 
		foe_box.size + Vector2(pad_x * 2.0, pad_y * 2.4))
	var x0: = maxi(int(r.position.x), 0)
	var y0: = maxi(int(r.position.y), 0)
	var x1: = mini(int(r.end.x), img.get_width() - 1)
	var y1: = mini(int(r.end.y), img.get_height() - 1)
	var n: = 0
	var lo: = 99999
	var hi: = -1
	var top: = 99999
	var bot: = -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p: = img.get_pixel(x, y)
			if p.r > 0.72 and p.g > 0.63 and p.b < 0.86 and p.r - p.b > 0.09:
				n += 1
				lo = mini(lo, x)
				hi = maxi(hi, x)
				top = mini(top, y)
				bot = maxi(bot, y)
	var w: = (hi - lo + 1) if n > 0 else 0

	var star_x: = -1.0
	var star_y: = -1.0
	for c in get_tree().get_nodes_in_group("style_a_spark"):
		if is_instance_valid(c):
			var sp: = _cam().unproject_position(c.anchor)
			star_x = sp.x
			star_y = sp.y
	var foe_x: = foe_box.get_center().x
	var facing: = 1.0
	if is_instance_valid(Battle.partner):
		facing = signf(_cam().unproject_position(Battle.partner.global_position).x - foe_x)
	var side: = (star_x - foe_x) * facing

	var tol: = 12.0 / 255.0
	var target: = Color(1.0, 0.965, 0.784)
	var outside: = 0
	var inside: = 0
	var bright: = 0
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p2: = img.get_pixel(x, y)
			if p2.r > 0.85 and p2.g > 0.75:
				bright += 1
			if absf(p2.r - target.r) <= tol and absf(p2.g - target.g) <= tol and absf(p2.b - target.b) <= tol:
				if foe_box.has_point(Vector2(x, y)):
					inside += 1
				else:
					outside += 1
	print("[move_feel] impact_040ms spark: cream px=%d width=%d px height=%d px | foe H=%.0f px (width/H=%.2f)" % [
		n, w, (bot - top + 1) if n > 0 else 0, foe_box.size.y, float(w) / maxf(foe_box.size.y, 1.0)])
	print("[move_feel] impact_040ms contact: star_centre=(%.0f,%.0f) foe_box=%s facing=%+.0f offset_from_foe_centre=%.0f px (want >0, ~0.5H=%.0f)" % [
		star_x, star_y, str(foe_box), facing, side, 0.5 * foe_box.size.y])
	print("[move_feel] impact_040ms #fff6c8 +/-12 px: outside=%d inside=%d total=%d | bright(star+core+flash) px=%d (want outside >= 800)" % [
		outside, inside, outside + inside, bright])



func _proj_progress() -> float:
	var best: = 0.0
	for n in get_tree().get_nodes_in_group("style_a_projectile") + get_tree().get_nodes_in_group("live_wire_shot"):
		if is_instance_valid(n) and n.has_method("art_progress"):
			best = maxf(best, float(n.art_progress()))
	return best



func _measure_projectile_time() -> void :
	var times: Array = []
	for rep in 3:
		_reset_positions()
		await _wait(0.35)
		var p = Battle.partner
		p.clear_cooldowns()
		p.restore_pp()
		_impact = false
		_last_dmg = 0
		_released = false
		_fire()
		var guard: = Time.get_ticks_msec()
		while not _released and Time.get_ticks_msec() - guard < 5000:
			await get_tree().process_frame
		var t0: = Time.get_ticks_msec()
		guard = Time.get_ticks_msec()
		while not _impact and Time.get_ticks_msec() - guard < 5000:
			await get_tree().process_frame
		times.append(Time.get_ticks_msec() - t0)
		await _wait(0.2)
	var sum: = 0
	for v in times:
		sum += int(v)
	print("[proj_timing] %s gap=%.1f m time_to_impact=%d ms (runs %s)" % [
		_move, _gap, int(sum / maxi(times.size(), 1)), str(times)])


func _freeze_projectiles(on: bool) -> void :
	for n in get_tree().get_nodes_in_group("style_a_projectile") + get_tree().get_nodes_in_group("live_wire_shot"):
		if is_instance_valid(n):
			n.set_physics_process( not on)




func _capture_projectile_pack() -> void :
	var base: = _shots_dir
	var species: = {"ember": "Charmander", "bubble": "Squirtle", "water_gun": "Squirtle", 
		"razor_leaf": "Bulbasaur", "poison_sting": "Beedrill"}
	var rows: Array = []
	for id in PROJECTILE_MOVES:
		_move = id
		_attacker = String(species.get(id, "Rattata"))
		_shots_dir = base.path_join(id)
		DirAccess.make_dir_recursive_absolute(_shots_dir)
		await _restart_fight()
		await _place_and_frame()
		await _wait(0.9)
		await RenderingServer.frame_post_draw
		var pre: = get_viewport().get_texture().get_image()
		_save_img(pre, _shots_dir.path_join("pre_move.png"))
		var ground_pre: = _box_stats(pre, GROUND_BOX)
		_impact = false
		_last_dmg = 0
		_released = false



		Engine.time_scale = 1.0
		_fire()
		await _wait_until( func(): return Battle.partner.combat.prepare_t > 0.0\
		and Battle.partner.combat.prepare_t <= Battle.partner.combat.prepare_total * 0.55)
		await _shot("windup")
		await _wait_until( func(): return _proj_progress() >= 0.45)
		_freeze_projectiles(true)
		await _shot("midtravel")
		_freeze_projectiles(false)
		await _wait_until( func(): return _impact)
		await _shot("impact", true)
		print("[projectiles] %s damage=%d" % [id, _last_dmg])
		await _wait(0.1)
		await _shot("plus010", true)
		await _wait(0.2)
		await _shot("plus030", true)
		_save_ground_delta(ground_pre, "impact.png")
		await _measure_projectile_time()
		await _capture_duel_frame()
	print("[projectiles] order by time_to_impact (fastest first): see [proj_timing] lines above")
	_shots_dir = base





func _capture_dig_life() -> void :
	_reset_positions()
	await _wait(0.9)
	_fire()
	var c = Battle.partner.combat
	if _dig_cancel == "sink":
		for i in 600:
			if c._dig_sink > 0.0 and not c.underground:
				break
			await get_tree().process_frame
	else:
		for i in 600:
			if c.underground:
				break
			await get_tree().process_frame
		await _wait(0.2)
	await _shot("before")
	if _dig_exit:
		Battle.end_battle("aborted")
		await _wait_until( func(): return not Battle.in_battle)
		await _shot("after_exit")
		return
	c.entomb(2.0)
	for i in 8:
		await _wait(0.08)
		await _shot("cancel_%02d" % i)


func _capture_seq_shots() -> void :
	_reset_positions()
	await _wait(0.9)
	_fire()
	var t0: = Time.get_ticks_msec()
	for sec in _seq:
		while float(Time.get_ticks_msec() - t0) / 1000.0 < sec:
			await get_tree().process_frame
		await _shot("seq_%04d" % int(sec * 1000.0))



func _measure_hitstop() -> void :
	await _restart_fight()
	await _wait(0.3)
	_place_and_frame()
	await _wait(0.8)
	_impact = false
	_fire()
	var foe = Battle.wild
	var guard: = Time.get_ticks_msec()
	while not foe.combat.in_impact() and not _impact and Time.get_ticks_msec() - guard < 8000:
		await get_tree().process_frame
	if _impact and not foe.combat.in_impact():
		print("[move_feel] hitstop: none (chip hit, move %s)" % _move)
		return
	var t0: = Time.get_ticks_msec()
	while foe.combat.in_impact() and Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
	print("[move_feel] hitstop measured %d ms wall (move %s; Tackle 70, Quick Attack 55)" % [
		Time.get_ticks_msec() - t0, _move])




func _measure_timings() -> void :
	for stage in [0, 2, -2]:
		await _restart_fight()
		await _wait(0.3)
		_place_and_frame()
		await _wait(0.8)
		var p = Battle.partner
		for k in p.stages.keys():
			p.stages[k] = 0
		p.stages["spe"] = stage
		p.clear_cooldowns()
		p.restore_pp()
		var sf: float = p.speed_factor()
		_impact = false
		_fire()
		var t0: = Time.get_ticks_msec()
		var guard: = Time.get_ticks_msec()
		while p.combat.prepare_t <= 0.0 and Time.get_ticks_msec() - guard < 3000:
			await get_tree().process_frame
		var prep: float = p.combat.prepare_total
		while p.combat.prepare_t > 0.0 and Time.get_ticks_msec() - guard < 6000:
			await get_tree().process_frame
		var t_release: = Time.get_ticks_msec()
		while p.combat.dash_t <= 0.0 and not _impact and Time.get_ticks_msec() - guard < 6000:
			await get_tree().process_frame
		var t_dash: = Time.get_ticks_msec()
		while p.combat.dash_t > 0.0 and not _impact and Time.get_ticks_msec() - guard < 8000:
			await get_tree().process_frame
		var t_end: = Time.get_ticks_msec()
		var bsp: = Battle.fight_speed()


		var guard2: = Time.get_ticks_msec()
		while not _impact and Time.get_ticks_msec() - guard2 < 150:
			await get_tree().process_frame
		var t_hit: = Time.get_ticks_msec()
		print("[move_feel] timings spe_stage=%+d sf=%.2f bsp=%.2f  prepare=%.0f ms wall (data %.0f)  dash=%.0f ms wall = %.0f ms fight-time (plan %.0f)  contact +%.0f ms  gap=%.2f plan=%.2f m contact_p=%.2f contact_speed=%.1f m/s  end_gap=%.2f m" % [
			stage, sf, bsp, float(t_release - t0), prep * 1000.0, float(t_end - t_dash), 
			float(t_end - t_dash) * bsp, p.combat.dash_total * 1000.0, float(t_hit - t_end), 
			_gap, p.combat.dash_plan, p.combat.dash_contact_p, 
			Combatant.SA_TRAVEL_EXP * p.combat.dash_speed, 
			p.global_position.distance_to(Battle.wild.global_position)])
		await _wait(0.2)




func _wait(t: float) -> void :
	await get_tree().create_timer(t).timeout


func _wait_until(cond: Callable, timeout: = 25.0) -> void :
	var t: = 0.0
	while not bool(cond.call()) and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()



func _capture_stream_pack() -> void :
	var base: = _shots_dir
	for layout in ["close", "duel", "above_close", "above_duel"]:
		for id in STREAM_MOVES:
			_move = id
			_hint.text = "SPACE %s · [ / ] move · arrows move · R reset" % Dex.move(_move).name
			_shots_dir = base.path_join(layout + "/" + id)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			_place_and_frame(String(layout).ends_with("duel"), String(layout).begins_with("above"))
			await _wait(0.5)
			await _shot("pre_move", true)
			var ground: = _box_stats(Image.load_from_file(_shots_dir.path_join("pre_move.png")), GROUND_BOX)
			_released = false
			_last_dmg = 0
			_fire()
			await _wait(0.1)
			await _shot("windup", true)
			await _wait_until( func(): return _released)
			await _shot("release", true)
			await _wait(0.05)
			await _shot("travel", true)
			await _wait(0.05)
			await _shot("plus010", true)
			await _wait(0.2)
			await _shot("plus030", true)
			await _wait(0.3)
			await _shot("plus060", true)
			await _wait(0.4)
			await _shot("plus100", true)
			await _wait(0.5)
			await _shot("plus150", true)
			await _wait(0.4)
			await _shot("settled", true)
			print("[streams] %s %s damage=%d accuracy=%d" % [layout, id, _last_dmg, Battle.wild.stages.get("acc", 0)])
			for file in ["windup.png", "release.png", "travel.png", "plus010.png", "plus030.png"]:
				_save_ground_delta(ground, file)
	_shots_dir = base



func _capture_buff_pack() -> void :
	var base: = _shots_dir
	for id in DEFENSE_SPECIES:
		_move = id
		_attacker = DEFENSE_SPECIES[id]
		if Battle.partner.species != _attacker:
			await _restart_fight()
		_hint.text = _hint_text()
		for layout in ["close", "duel"]:
			_shots_dir = base.path_join(layout + "/" + id)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			_place_and_frame(layout == "duel")
			await _wait(1.0)
			await _shot("pre_move", true)
			var ground: = _box_stats(Image.load_from_file(_shots_dir.path_join("pre_move.png")), GROUND_BOX)
			_released = false
			_fire()
			await _wait(0.1)
			await _shot("windup", true)
			await _wait_until( func(): return _released)
			await _shot("release", true)
			await _wait(0.1)
			await _shot("plus010", true)
			await _wait(0.2)
			await _shot("plus030", true)
			await _wait(0.7)
			await _shot("settled", true)
			print("[defense_buffs] %s %s DEF=%d foe_DEF=%d" % [layout, id, 
				Battle.partner.stages.get("def", 0), Battle.wild.stages.get("def", 0)])
			assert (int(Battle.partner.stages.get("def", 0)) == 1)
			assert (int(Battle.wild.stages.get("def", 0)) == 0)
			for file in ["windup.png", "release.png", "plus010.png", "plus030.png"]:
				_save_ground_delta(ground, file)
	_shots_dir = base


func _capture_self_pack() -> void :
	var base: = _shots_dir
	var ids: Array = [_move] if _move in SELF_SPECIES else SELF_SPECIES.keys()
	for id in ids:
		_move = id
		_attacker = SELF_SPECIES[id]
		if Battle.partner.species != _attacker:
			await _restart_fight()
		_hint.text = _hint_text()
		for layout in ["close", "duel"]:
			if Battle.has_method("clear_move_fields"):
				Battle.clear_move_fields()
			var weather: = get_tree().get_first_node_in_group("weather")
			if weather != null:
				weather.clear()
			_shots_dir = base.path_join(layout + "/" + id)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			_place_and_frame(layout == "duel")
			Battle.partner.crit_stage = 0
			await _wait(0.5)
			await _shot("pre_move", true)
			var ground: = _box_stats(Image.load_from_file(_shots_dir.path_join("pre_move.png")), GROUND_BOX)
			_released = false
			_fire()
			await _wait(0.1)
			await _shot("windup", true)
			if id == "rain_dance":
				await _wait(0.5)
				await _shot("dance", true)
			await _wait_until( func(): return _released)
			await _shot("release", true)
			await _wait(0.1)
			await _shot("plus010", true)
			await _wait(0.2)
			await _shot("plus030", true)
			if id == "water_sport":
				await _wait(0.3)
				await _shot("plus060", true)
				await _wait(0.3)
				await _shot("plus090", true)
				await _wait(0.4)
			else:
				await _wait(1.0)
			await _shot("plus130", true)
			await _wait(0.7)
			await _shot("settled", true)
			print("[self_buffs] %s %s caster=%s crit=%d foe=%s" % [layout, id, 
				str(Battle.partner.stages), Battle.partner.crit_stage, str(Battle.wild.stages)])
			for file in ["windup.png", "release.png", "plus010.png", "plus030.png"]:
				_save_ground_delta(ground, file)
	_shots_dir = base



func _capture_moon_pack() -> void :
	var base: = _shots_dir
	var mons: = {"leech_life": "Zubat", "astonish": "Zubat", "supersonic": "Zubat", 
		"confusion": "Butterfree", "stun_spore": "Paras", "poison_powder": "Paras", "sleep_powder": "Butterfree", "absorb": "Bulbasaur", "mega_drain": "Bulbasaur", "leech_seed": "Bulbasaur"}
	var ids: Array = [_move] if _move in mons else mons.keys()
	for id in ids:
		_move = id
		_hint.text = _hint_text()
		_attacker = mons[id]
		await _restart_fight()
		for layout in ["close", "duel"]:
			_gap = 1.4 if id == "astonish" else 5.0
			_shots_dir = base.path_join(id + "/" + layout)
			DirAccess.make_dir_recursive_absolute(_shots_dir)
			_place_and_frame(layout == "duel")
			await _wait(0.6)
			_clear_callouts()
			await _shot("pre_move", true)
			var ground: = _box_stats(Image.load_from_file(_shots_dir.path_join("pre_move.png")), GROUND_BOX)
			_released = false
			_impact = false
			_last_dmg = 0
			_fire()
			await _wait(0.07)
			await _shot("windup", true)
			await _wait_until( func(): return _released)
			if id in ["leech_life", "supersonic"]:
				await _wait_until( func(): return _proj_progress() >= 0.45 or _impact, 2.0)
			await _shot("midtravel", true)
			await _wait_until( func(): return _impact, 2.0)
			await _shot("impact", true)
			await _wait(0.1)
			await _shot("plus010", true)
			await _wait(0.2)
			await _shot("plus030", true)
			await _wait(0.6)
			await _shot("plus090", true)
			await _wait(0.7)
			await _shot("settled", true)
			print("[moon] %s %s hit=%s damage=%d" % [id, layout, _impact, _last_dmg])
			for file in ["windup.png", "midtravel.png", "impact.png", "plus010.png", "plus030.png"]:
				_save_ground_delta(ground, file)
			await _wait(2.0)
	_shots_dir = base



func _rage_foe_attack() -> void :
	if not is_instance_valid(Battle.wild) or not is_instance_valid(Battle.partner):
		return
	var f = Battle.wild
	var p = Battle.partner
	p.immortal = true
	f.global_position = p.global_position + Vector3(1.4, 0, 0)
	f.velocity = Vector3.ZERO
	f.opponent = p
	f.clear_cooldowns()
	f.restore_pp()
	get_node("/root/Moves").use(f, "tackle")



func _capture_seismic_throw() -> void :
	await _wait(0.3)
	_place_and_frame(_battle_distance)
	await _wait(1.0)
	await _shot("pre_move")
	Engine.time_scale = 0.25
	_fire()
	var ages: = [0, 180, 420, 600, 680, 740, 780, 840, 1040, 2540, 3240]
	var next: = 0
	var t0: = -1
	var guard: = Time.get_ticks_msec()
	while next < ages.size() and Time.get_ticks_msec() - guard < 25000:
		await get_tree().process_frame
		var throw_fx = Battle.partner.combat.seismic_throw
		if t0 < 0 and is_instance_valid(throw_fx):
			t0 = Time.get_ticks_msec() - int(throw_fx.age * 4000.0)
			var camera: = get_viewport().get_camera_3d()
			var contact: = camera.unproject_position(throw_fx.anchor)
			var hpx: = absf(contact.y - camera.unproject_position(throw_fx.anchor + Vector3.UP * Battle.wild.look_height()).y)
			print("[seismic] captured ground=(%.1f,%.1f) H=%.1f px" % [contact.x, contact.y, hpx])
		if t0 < 0:
			continue
		var age_ms: = int((Time.get_ticks_msec() - t0) * 0.25)
		if age_ms >= ages[next]:
			await _shot("grab_%04dms" % ages[next])
			print("[seismic] grab age=%d target=%d damage=%d" % [age_ms, ages[next], _last_dmg])
			next += 1
	Engine.time_scale = 1.0



func _revenge_foe_hit(p: Node, generation: int) -> void :
	await Battle.fight_wait(0.12)
	if not is_instance_valid(p) or p != Battle.partner or p.combat.prepare_gen != generation or p.combat.prepare_id != "revenge" or not is_instance_valid(Battle.wild):
		return
	var incoming: Dictionary = Dex.move("tackle").duplicate(true)
	incoming["power"] = 1
	incoming["knockback"] = 0
	incoming["crit"] = -100

	seed(812)
	get_node("/root/Moves").hit(Battle.wild, p, incoming, (p.global_position - Battle.wild.global_position).normalized())
