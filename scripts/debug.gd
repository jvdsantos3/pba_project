extends Node





const CreatureDef: = preload("res://scripts/creature.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const Dex: = preload("res://scripts/dex.gd")
const Growth: = preload("res://scripts/stats/growth.gd")
const TEST_PARTY: = [["Bulbasaur", 6], ["Rattata", 5], ["Pidgey", 5]]






static var enabled: = (OS.has_feature("editor") or "--pb-debug" in OS.get_cmdline_user_args() + OS.get_cmdline_args())\
and not ("--no-debug" in OS.get_cmdline_user_args() + OS.get_cmdline_args())

var cycle: = 0.0
var battle: = false
var engage: = false
var battle_after: = 0.0
var quick_item: = -1
var slowmo_all: = false
var slowmo: = 0.0
var send_all: = false
var talk: = false
var summary: = false
var captures: = 0
var party: = false
var checkpoint: = ""


var time_arg: = ""

var trainer_level: = 0

var breeder_level: = 0


var wounded: = ""

var mon_level: = 0


var shiny: = false
var bag: = false
var auto_dialog: = false
var bag_use: = ""
var exp: = 0
var ally_slot: = -1
var auto_test_party: = true
var arena_debug: = false
var no_grass_battles: = false
var no_encounters: = false


var no_trainers: = false



var save_slot: = 0


var league_live: = false
var flat_camera: = false
var autoplay_sturdy: = true
var autoplay_force_lose: = false
var recording: = false
var fps_on: = true

var _cycle_t: = 0.0
var _f2_held: = false
var _fps_label: Label



class _Sentinel extends Node:
	var proc_t: = 0
	var phys_t: = 0
	var proc_gap: = 0
	var phys_gap: = 0
	var first: _Sentinel
	func _process(_d: float) -> void :
		proc_t = Time.get_ticks_usec()
		if first != null:
			proc_gap = proc_t - first.proc_t
	func _physics_process(_d: float) -> void :
		phys_t = Time.get_ticks_usec()
		if first != null:
			phys_gap += phys_t - first.phys_t

var _s_first: _Sentinel
var _s_last: _Sentinel
var _sp_max: = 0
var _sk_max: = 0
var _sp_show: = 0
var _sk_show: = 0


const KILL_GROUPS: = [
	["creatures (manager)", ["@creatures"]], 
	["wild nameplates", ["wild_nameplate.gd"]], 
	["spawn zones", ["spawn_zone.gd"]], 
	["npcs + trainers", ["npc.gd", "trainer.gd", "training_attendant.gd"]], 
	["creature visuals (_process)", ["creature.gd"]], 
	["tall grass", ["tall_grass.gd"]], 
	["items / ledges / buoys / signs", ["item_pickup.gd", "ledge.gd", "buoy.gd", "sign_post.gd"]], 
	["water reflections", ["water_reflections.gd"]], 
	["time of day + post fx", ["time_of_day.gd", "post_fx.gd"]], 
	["weather / wind / sky fx", ["wind.gd", "weather.gd", "rain.gd", "snowfall.gd", "cloud_shadow.gd", "falling_leaves.gd", "fireflies.gd", "pollen.gd", "night_lights.gd", "sun_shaft.gd"]], 
	["zone streamer (stops loading)", ["zone_streamer.gd"]], 
]
var _kill_idx: = -1
var _kill_saved: Array = []
var _f11_held: = false
var _f12_held: = false
var _pf_last: = 0
var _pf_max: = 0
var _pf_window: = 0.0
var _checkpoint_i: = -1
var _f10_held: = false
var _f5_held: = false
var _f6_held: = false
var _f7_held: = false
var _f4_held: = false
var _f4_at_evening: = false
var _f8_held: = false
var _f3_held: = false
var _hitboxes: Node = null
var _scene_checked: = false


func _ready() -> void :
	SpikeLog.on()
	SpikeRoute.maybe_autostart()
	if not enabled:
		set_process(false)
		_make_version_label()

		if "--perf-overlay" in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			add_child(load("res://scripts/perf/perf_overlay.gd").new())
		return
	_make_fps_label()
	_s_first = _Sentinel.new()
	_s_first.process_priority = -100000
	_s_first.process_physics_priority = -100000
	_s_last = _Sentinel.new()
	_s_last.process_priority = 100000
	_s_last.process_physics_priority = 100000
	_s_last.first = _s_first
	add_child(_s_first)
	add_child(_s_last)
	_parse_start_arg()




static func log(msg) -> void :
	if enabled:
		print(msg)




func autoplay_boost(level: int) -> void :
	if not enabled:
		return
	var story: = get_node_or_null("/root/Story")
	if story == null or not story.debug_autoplay:
		return
	for m in Game.party:
		if m.level < level:
			m.level = level
			m.moves = Dex.moves_at(String(m.species), level)
			m.xp = Growth.exp_for_level(String(m.growth), level)
			m.recalc()
		m.heal_full()
	Game.party_changed.emit()
	Debug.log("[debug] autoplay boost -> Lv%d" % level)







func _make_version_label() -> void :
	var layer: = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var l: = Label.new()
	l.theme = UiKit.theme()
	l.theme_type_variation = "HeaderLabel"
	l.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", "dev"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -18.0
	l.offset_bottom = -12.0
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(UiKit.PAPER, 0.65))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 4)
	layer.add_child(l)



func _kill_set(idx: int) -> void :
	for e in _kill_saved:
		if is_instance_valid(e[0]):
			e[0].set_process(e[1])
			e[0].set_physics_process(e[2])
	_kill_saved.clear()
	Creatures.set_physics_process(true)
	_kill_idx = idx
	if idx < 0:
		return
	var patterns: Array = KILL_GROUPS[idx][1]
	if "@creatures" in patterns:
		Creatures.set_physics_process(false)
		return
	var st: Array[Node] = [get_tree().root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		var sc: Script = n.get_script()
		if sc == null or n == self:
			continue
		var f: String = sc.resource_path.get_file()
		if f in patterns:
			_kill_saved.append([n, n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)


func _make_fps_label() -> void :
	if "--write-movie" in OS.get_cmdline_args():
		fps_on = false
	var layer: = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fps_label = Label.new()
	_fps_label.position = Vector2(12, 8)
	_fps_label.z_index = 100
	_fps_label.add_theme_font_size_override("font_size", 22)
	_fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps_label.add_theme_constant_override("outline_size", 5)


	_fps_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_fps_label.gui_input.connect( func(e: InputEvent) -> void :
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_kill_set(-1 if _kill_idx + 1 >= KILL_GROUPS.size() else _kill_idx + 1)
			_fps_label.accept_event())
	layer.add_child(_fps_label)


func _parse_start_arg() -> void :
	if not enabled:
		return
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--start="):
			checkpoint = a.substr("--start=".length())
		elif a.begins_with("--trainer-level="):
			trainer_level = int(a.substr("--trainer-level=".length()))
		elif a == "--wounded" or a.begins_with("--wounded="):
			wounded = a.substr("--wounded=".length()) if a.contains("=") else "poison"
		elif a.begins_with("--breeder-level="):
			breeder_level = int(a.substr("--breeder-level=".length()))
		elif a.begins_with("--mon-level="):
			mon_level = int(a.substr("--mon-level=".length()))
		elif a.begins_with("--time="):
			time_arg = a.substr("--time=".length())
		elif a == "--no-encounters":
			no_encounters = true
		elif a == "--shiny":
			shiny = true
		elif a == "--no-trainers":
			no_trainers = true
		elif a == "--league-live":
			league_live = true
		elif a == "--save" or a.begins_with("--save="):
			save_slot = clampi(int(a.substr(7)) if a.contains("=") else 3, 1, 3)
		elif a.begins_with("--cast-scale="):
			Battle.cast_scale_override = float(a.substr("--cast-scale=".length()))
		elif a == "--hitboxes":
			_hitboxes = preload("res://scripts/debug_hitboxes.gd").new()
			add_child.call_deferred(_hitboxes)




func _apply_time(arg: String) -> void :
	var clock: = get_node_or_null("/root/Clock")
	if clock == null:
		return
	var parts: = arg.split(",")
	if parts.size() == 2:
		var day: = Clock.day_index_of_name(parts[0])
		var hm: = parts[1].split(":")
		if day >= 0 and hm.size() == 2 and hm[0].is_valid_int() and hm[1].is_valid_int():
			clock.set_time(day, int(hm[0]), int(hm[1]))
			Debug.log("[debug] --time=%s -> %s" % [arg, Clock.format(clock.minutes)])
			return
	if clock.jump_to_period(arg):
		Debug.log("[debug] --time=%s -> %s" % [arg, Clock.format(clock.minutes)])
		return
	printerr("[debug] --time=%s: want a period (morning|midday|afternoon|sunset|night) or <day>,<HH:MM>" % arg)


func _process(delta: float) -> void :
	if not enabled:
		return
	if not _scene_checked and get_tree().current_scene:
		_scene_checked = true
		var main: String = ProjectSettings.get_setting("application/run/main_scene", "")
		if auto_test_party and Game.party.is_empty() and get_tree().current_scene.scene_file_path != main:
			party = true
			Debug.log("[debug] test scene: giving TEST_PARTY")


	var story: = get_node_or_null("/root/Story")
	if story != null and story.debug_autoplay and Battle.in_battle and is_instance_valid(Battle.partner)\
	and Battle.partner.hp > 0 and not Battle._ending and not Battle._intro:
		if autoplay_force_lose:
			Battle.partner.take_damage(999999, Vector3.ZERO)
		elif autoplay_sturdy:
			var floor_hp: = int(ceil(0.5 * Battle.partner.max_hp))
			if Battle.partner.hp < floor_hp:
				Battle.partner.heal(floor_hp - Battle.partner.hp)
	if checkpoint != "" and get_tree().current_scene and not Game.is_busy():
		var cp_id: = checkpoint
		checkpoint = ""
		Game.start_checkpoint(cp_id)
	if time_arg != "" and Game.get_player() != null and not Game.is_busy():
		var arg: = time_arg
		time_arg = ""
		_apply_time(arg)
	if Input.is_physical_key_pressed(KEY_F10):
		if not _f10_held:
			_f10_held = true
			Game.cycle_checkpoint()
	else:
		_f10_held = false

	if Input.is_physical_key_pressed(KEY_F2):
		if not _f2_held:
			_f2_held = true
			fps_on = not fps_on
	else:
		_f2_held = false
	if _fps_label and is_instance_valid(_fps_label):
		_fps_label.visible = fps_on and not recording
		if _fps_label.visible:

			var fps: = Engine.get_frames_per_second()


			var pf: = Engine.get_physics_frames()
			var steps: = pf - _pf_last if _pf_last > 0 else 1
			_pf_last = pf
			_pf_window += get_process_delta_time()
			_pf_max = maxi(_pf_max, steps)
			_sp_max = maxi(_sp_max, _s_last.proc_gap)
			_sk_max = maxi(_sk_max, _s_last.phys_gap)
			_s_last.phys_gap = 0
			var steps_max: = _pf_max
			if _pf_window > 1.0:
				_pf_window = 0.0
				_pf_max = 0
				_sp_show = _sp_max
				_sk_show = _sk_max
				_sp_max = 0
				_sk_max = 0
			_fps_label.text = "%d fps  %.2f ms\nproc %.2f  phys %.2f  steps %d (max %d)\nscripts: proc max %.1f  phys max %.1f ms\nOFF (tap / ]): %s\ndraws %d  prims %d\nobj %d  nodes %d\nvram %.0f mb" % [
				fps, 1000.0 / maxf(fps, 1.0), 
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
				steps, steps_max, _sp_show / 1000.0, _sk_show / 1000.0, 
				"nothing" if _kill_idx < 0 else String(KILL_GROUPS[_kill_idx][0]), 
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), 
				int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), 
				int(Performance.get_monitor(Performance.OBJECT_COUNT)), 
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), 
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]

			var pl: = get_tree().get_first_node_in_group("player") as Node3D
			if pl != null:
				_fps_label.text += "\nx %.1f  z %.1f" % [pl.global_position.x, pl.global_position.z]
	var f11: = Input.is_physical_key_pressed(KEY_BRACKETRIGHT)
	if f11 and not _f11_held:
		_kill_set((_kill_idx + 1) % KILL_GROUPS.size())
	_f11_held = f11
	var f12: = Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	if f12 and not _f12_held:
		_kill_set(-1)
	_f12_held = f12

	if Input.is_physical_key_pressed(KEY_F3):
		if not _f3_held:
			_f3_held = true
			if is_instance_valid(_hitboxes):
				_hitboxes.queue_free()
				_hitboxes = null
			else:
				_hitboxes = preload("res://scripts/debug_hitboxes.gd").new()
				add_child(_hitboxes)
			Dialogue.msg("Debug: hitboxes %s" % ("on" if _hitboxes else "off"), 1.5)
	else:
		_f3_held = false

	if Input.is_physical_key_pressed(KEY_F8):
		if not _f8_held:
			_f8_held = true
			var w: = get_tree().get_first_node_in_group("weather")
			if w != null:
				w.toggle_overlay()
	else:
		_f8_held = false
	if Input.is_physical_key_pressed(KEY_F9) and Game.party.is_empty():
		party = true
		Dialogue.msg("Debug: test party given.", 1.5)

	if Input.is_physical_key_pressed(KEY_F5):
		if not _f5_held:
			_f5_held = true
			Dialogue.msg("Debug: time -> %s" % Clock.next_period().to_upper(), 1.5)
	else:
		_f5_held = false
	if Input.is_physical_key_pressed(KEY_F6):
		if not _f6_held:
			_f6_held = true
			Clock.toggle_fast()
			Dialogue.msg("Debug: time x%d" % int(Clock.scale), 1.5)
	else:
		_f6_held = false
	if Input.is_physical_key_pressed(KEY_F7):
		if not _f7_held:
			_f7_held = true
			Clock.set_time(0, 9, 0)
			Dialogue.msg("Debug: time -> MON 9:00", 1.5)
	else:
		_f7_held = false

	if Input.is_physical_key_pressed(KEY_F4):
		if not _f4_held:
			_f4_held = true
			_f4_at_evening = not _f4_at_evening
			Clock.fast = false
			Clock.scale = 60.0
			Clock.set_time(Clock.day_index(), 17 if _f4_at_evening else 5, 25)
			Dialogue.msg("Debug: swap window -> %s" % ("17:25" if _f4_at_evening else "05:25"), 1.5)
	else:
		_f4_held = false
	if exp > 0 and not Game.party.is_empty():
		Progression._report_exp(Game.party[0], Game.party[0].add_exp(exp), exp)
		exp = 0
	if party:
		party = false
		if Game.party.is_empty():
			for e in TEST_PARTY:
				var tm = MonScript.create(e[0], e[1])
				tm.owner = "player"
				Game.party.append(tm)
			Game.flags["starter_chosen"] = true
			Game.party_changed.emit()
	if slowmo > 0.0:
		Engine.time_scale = slowmo if (Battle._intro or (slowmo_all and Battle.in_battle)) else 1.0
	if quick_item >= 0 and Battle.in_battle and not Battle._intro and is_instance_valid(Battle.partner)\
	and Battle.partner.hp < Battle.partner.max_hp and Progression.item_cd <= 0.0:
		Progression.use_quick_item(quick_item)
		quick_item = -1
	if Battle.in_battle and not Battle._intro and not Battle._ending:
		if cycle > 0.0:
			_cycle_t += delta
			if _cycle_t >= cycle:
				_cycle_t = 0.0
				Battle.swap_control()
				Battle.cycle_ally_mode()
		if ally_slot >= 0 and not Battle._switching:
			var k: = ally_slot
			ally_slot = -1
			Battle._ally_slot(k)
	if captures > 0 and Battle.in_battle and is_instance_valid(Battle.partner) and not Progression._capturing and not Battle._ending:
		captures -= 1
		Progression.throw_capture()
	if talk and not Game.is_busy() and Dialogue.player() and Dialogue.player()._focus_npc:
		talk = false
		Dialogue.start(Dialogue.player()._focus_npc)
	if send_all and Dialogue.player():
		send_all = false
		for i in Game.party.size():
			Game.send_out(i, Dialogue.player().global_position + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 2.0)
	if battle_after > 0.0:
		battle_after -= delta
		if battle_after <= 0.0:
			battle = true
	if engage and not Game.is_busy() and Game._sending.is_empty():
		var pe: = Dialogue.player()
		var near: CreatureDef = null
		for n in get_tree().get_nodes_in_group("wild"):
			if pe and n.visible and n.alive() and (near == null or n.global_position.distance_to(pe.global_position) < near.global_position.distance_to(pe.global_position)):
				near = n
		if near:
			engage = false
			Debug.log("[debug] engage %s at %s" % [near.species, near.global_position])
			Battle.engage(near)
	if battle and not Game.is_busy() and Game._sending.is_empty():
		var p: = Dialogue.player()
		var best: CreatureDef = null
		for n in get_tree().get_nodes_in_group("wild"):
			if p and (best == null or n.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
				best = n
		if best:
			battle = false
			Debug.log("[debug] battle with %s at %s" % [best.species, best.global_position])
			Battle.start_battle(best)








static var ai_log: Array = []
var _ai_hooked: = false

func ai_hook() -> void :
	if _ai_hooked:
		return
	var moves: = get_node_or_null("/root/Moves")
	if moves == null:
		return
	_ai_hooked = true
	moves.move_used.connect(_on_ai_move_used)

func _on_ai_move_used(user, mv: Dictionary) -> void :
	if not enabled or user == null or not is_instance_valid(user) or not (user is Node):
		return
	var opp = user.get("opponent")
	var hp_frac: = -1.0
	var exp_dmg: = 0.0
	if is_instance_valid(opp) and opp is Node:
		hp_frac = float(opp.hp) / maxf(float(opp.max_hp), 1.0)
		if user.has_method("_moves"):
			exp_dmg = user._moves().expected_damage(user, opp, mv)
	var trainer: = false
	if user.get("combat") != null:
		trainer = bool(user.combat.is_trainer_mon)
	var dist: = -1.0
	if is_instance_valid(opp) and opp is Node:
		dist = user.global_position.distance_to(opp.global_position)
	var cds: Dictionary = {}
	if user.get("move_cd") is Dictionary:
		cds = (user.move_cd as Dictionary).duplicate()


	var dmg_all: Dictionary = {}
	if is_instance_valid(opp) and opp is Node and user.get("moves") != null and user.has_method("_moves"):
		for id in user.moves:
			dmg_all[String(id)] = user._moves().expected_damage(user, opp, Dex.move(String(id)))
	ai_log.append({
		"species": String(user.species), "move": String(mv.get("id", "")), 
		"mode": int(user.mode), "wild": bool(user.is_wild), "trainer": trainer, 
		"target": String(opp.species) if is_instance_valid(opp) else "", 
		"hp_frac": hp_frac, "exp_dmg": exp_dmg, "dist": dist, "cd": cds, 
		"stamina": float(user.stamina), "pp": float(user.pp_max), "dmg_all": dmg_all, 
	})
	Debug.log("[ai] %s(%s) used %s -> %s (hp %.2f, dmg %.1f)" % [
		String(user.species), "wild" if bool(user.is_wild) else "ally", String(mv.get("id", "")), 
		String(opp.species) if is_instance_valid(opp) else "-", hp_frac, exp_dmg])
