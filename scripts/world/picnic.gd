class_name Picnic
extends Node3D









const CookingScene: = preload("res://scripts/world/picnic_cooking.gd")
const AsyncAssets: = preload("res://scripts/async_assets.gd")
const Actions: = preload("res://scripts/companion_actions.gd")
const WildFriendScript: = preload("res://scripts/wild_friend.gd")
const RestMenu: = preload("res://scripts/ui/rest_menu.gd")

const TICK: = 0.25
const HP_RATE: = 0.02
const HP_WINDOW: = 3.0
const PP_MULT: = 4.0
const FRIEND_BONUS: = 10
const FRIEND_STAY_S: = 20.0

const CLOTH: = Vector2(3.2, 2.4)
const CLOTH_TEX: = "res://assets/textures/picnic_cloth_woven.png"
const CLOTH_Y: = 0.02


const INVITE_RANGE: = 12.0
const INVITE_SCAN_S: = 2.0
const INVITE_ARRIVE_M: = 3.3
const RING_RADIUS: = 0.95

const SIT_RADIUS: = 0.7
const RING_COME: = 1.0
const IN_S: = 0.2
const OUT_S: = 0.2
const SETTLE_S: = 1.0
const SEND_WAIT_S: = 3.0
const APPLY_S: = 0.5
const CHASE_LOOP_A: = 1.7
const CHASE_LOOP_B: = 1.3
const CHASE_ANG_RATE: = 1.5
const EAT_DIST: = 0.6
const EAT_WAIT_S: = 5.0
const CHATTER_GAP: = 4.5

const CHASE_CRY_GAP: = 3.0

const EMOTE_CHANCE: = 0.25
const CHATTER_LIFT: = 0.35

const BASKET_M: = 0.5
const BERRY_M: = 0.3
const POST_VIGNETTE: = 0.06
const POST_TONING: = 0.05
const POST_WARM: = 0.4
const WARM_TINT: = Color(1.0, 0.84, 0.58)

const BERRY_SPRITES: = [
	"res://assets/sprites/picnic/berry_oran.png", 
	"res://assets/sprites/picnic/berry_sitrus.png", 
	"res://assets/sprites/picnic/berry_leppa.png", 
	"res://assets/sprites/picnic/berry_lum.png", 
]


const BERRY_ITEMS: = ["oran_berry", "sitrus_berry", "leppa_berry", "lum_berry"]



const MUSHROOM_TINY_SPRITES: = [
	"res://assets/sprites/prop_mushroom_tiny_tan.png", 
	"res://assets/sprites/prop_mushroom_tiny_blue.png", 
	"res://assets/sprites/prop_mushroom_tiny_cluster.png", 
	"res://assets/sprites/prop_mushroom_tiny_pair.png", 
]
const MUSHROOM_BIG_SPRITES: = [
	"res://assets/sprites/prop_mushroom_big_red.png", 
	"res://assets/sprites/prop_mushroom_big_violet.png", 
	"res://assets/sprites/prop_mushroom_big_orange.png", 
]

static var _assets: = {}
var _started: = false
var cooking: Node3D



static func prepare_assets() -> void :
	var paths: Array = [CLOTH_TEX, "res://assets/sprites/picnic/cooking/basket_cooking.png"] + BERRY_SPRITES
	var tree: = Engine.get_main_loop() as SceneTree
	var audio: = tree.root.get_node_or_null("Audio") if tree != null else null
	if audio != null:
		for slot in ["music/pelago", "sfx/world/step_grass"]:
			for ext in audio.EXTS:
				var path: String = audio.ROOT + slot + "." + ext
				if ResourceLoader.exists(path):
					paths.append(path)
					break
	for path: String in paths:
		if not _assets.has(path):
			_assets[path] = await AsyncAssets.resource(path)

var _player: Node3D
var _prop: Node3D
var _t: = 0.0
var _settle_t: = SETTLE_S
var _eat_t: = 0.0
var _ended: = false
var _stay: = {}
var _awake: = {}
var _chatter_since: = 0.0

var _cry_since: = 0.0
var _ring_ready: = false
var _expected: = 0
var _berries: = {}
var _fed: = {}
var _act_of: = {}
var _apply_t: = 0.0
var _chase_angle_of: = {}
var _chase_chasers: Array = []
var _post_prev: = {}
var _invite_t: = 0.0
var _inviting: = false
var _asked: = {}
var _coming: Node3D = null
var _seated_friends: Array = []



var _bench: Node3D = null
signal ended

var bench_menu: CanvasLayer = null

var waiting: = false
const WAIT_FADE_S: = 0.45





static func hp_gain(max_hp: int) -> float:
	return float(max_hp) * HP_RATE * (TICK / HP_WINDOW)



static func pp_gain(pp_base: float, world_regen: float) -> float:
	return pp_base * world_regen * PP_MULT * TICK




static func hp_step(hp: int, max_hp: int, frac: float) -> Array:
	var f: = frac + hp_gain(max_hp)
	var whole: = int(floor(f))
	if whole > 0:
		f -= float(whole)
		hp = mini(max_hp, hp + whole)
	return [hp, f]



static func pp_step(pp: float, pp_base: float, world_regen: float) -> float:
	return minf(pp_base, pp + pp_gain(pp_base, world_regen))



static func friend_bonus(stayed_s: float) -> int:
	return FRIEND_BONUS if stayed_s >= FRIEND_STAY_S else 0



static func berry_for_slot(slot: int) -> String:
	return BERRY_SPRITES[posmod(slot, BERRY_SPRITES.size())]



static func berry_item_for_slot(slot: int) -> String:
	return BERRY_ITEMS[posmod(slot, BERRY_ITEMS.size())]




static func berry_sprite(item_id: String) -> String:
	var name: = item_id.replace("_berry", "")
	var path: = "res://assets/sprites/picnic/berry_%s.png" % name
	if not ResourceLoader.exists(path):
		return BERRY_SPRITES[0]
	return path



static func mushroom_for_slot(slot: int, big: bool) -> String:
	var arr: = MUSHROOM_BIG_SPRITES if big else MUSHROOM_TINY_SPRITES
	return arr[posmod(slot, arr.size())]



static func berry_offset(slot: int, count: int) -> Vector3:
	var n: = maxi(count, 1)
	var ang: = TAU * float(slot) / float(n)
	return Vector3(cos(ang), 0.0, sin(ang)) * RING_RADIUS





func begin(player: Node3D, bench: Node3D = null) -> void :
	_player = player
	_bench = bench
	add_to_group("picnic")
	player.controls_enabled = false
	await prepare_assets()
	if _ended or not is_instance_valid(player):
		return
	global_position = player.global_position if bench == null else bench.ring_center()
	_build_prop()
	if bench == null:
		cooking = CookingScene.new()
		add_child(cooking)
	else:
		bench_menu = RestMenu.new("BENCH", [wait_label(), "EXIT"])
		add_child(bench_menu)
		bench_menu.buttons[0].pressed.connect(wait)
		bench_menu.buttons[1].pressed.connect(end)
	_started = true
	_theme_on()
	var a: Node = _audio()
	if a != null and bench == null:
		a.play_at("sfx/world/step_grass", global_position, -10.0)
	_prop.scale = Vector3.ONE * 0.05
	var tw: = create_tween()
	tw.tween_property(_prop, "scale", Vector3.ONE, IN_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_send_all()




func _send_all() -> void :
	var g: Node = _game()
	_expected = 0
	for i in g.party.size():
		if g.party[i].hp > 0:
			_expected += 1
	for i in g.party.size():
		if g.is_out(i) or g.party[i].hp <= 0:
			continue
		g.send_out(i)


func _process(delta: float) -> void :
	if _ended or not _started or waiting:
		return
	_t += delta

	if get_node("/root/Battle").in_battle or get_node("/root/Transitions").busy() or ( not _inviting and _external_busy()):
		end()
		return
	if _player.global_position.distance_to(global_position) > 8.0:
		_game()._msg("You moved away: picnic ended.", 2.0)
		end()
		return
	if is_instance_valid(bench_menu):
		bench_menu.buttons[0].text = wait_label()
		bench_menu.buttons[0].disabled = not can_wait()
		bench_menu.set_shown( not _game().is_busy())
	_track(delta)
	if not _ring_ready:

		if _out_indices(_game()).size() >= _expected or _t >= SEND_WAIT_S:
			_setup_ring()
			_ring_ready = true
	elif _settle_t > 0.0:
		_settle_t -= delta
	else:
		if not is_instance_valid(cooking) or ( not cooking.animating and not cooking.serving):
			_chatter_tick(delta)
			_assign_tick(delta)
			_chase_tick(delta)
			_chase_cry_tick(delta)
			_invite_tick(delta)



func end() -> void :
	if _ended:
		return
	_ended = true
	ended.emit()
	if _inviting:
		var hud = _game().get_hud()
		if hud != null and hud._dlg != null:
			hud._dlg.skip()
	if is_instance_valid(cooking):
		remove_child(cooking)
		cooking.queue_free()
	if is_instance_valid(bench_menu):
		bench_menu.queue_free()
	remove_from_group("picnic")
	_theme_off()
	var g: Node = _game()
	for i in _stay.keys():
		if friend_bonus(float(_stay[i])) > 0 and g.is_out(i) and is_instance_valid(g.companions.get(i)):
			var m = g.party[i]
			m.set_friend(m.friend + FRIEND_BONUS)
	_clear_acts()
	for w in _seated_friends:
		if is_instance_valid(w):
			w.seated = false
	_seated_friends.clear()
	for b in _berries.values():
		if is_instance_valid(b):
			b.queue_free()
	_berries.clear()
	_awake.clear()
	if _player != null and is_instance_valid(_player):
		if not g.is_busy():
			_player.controls_enabled = true
	if _prop == null:
		queue_free()
		return
	var tw: = create_tween()
	tw.tween_property(_prop, "scale", Vector3.ONE * 0.05, OUT_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)





func toolbar_open() -> bool:
	if is_instance_valid(bench_menu):
		return bench_menu.toolbar_open()
	return is_instance_valid(cooking) and cooking.toolbar_open()


func wait_label() -> String:
	return "WAIT FOR DAYLIGHT" if get_node("/root/Clock").period() == "night" else "WAIT FOR NIGHT"



func can_wait() -> bool:
	return not _game().night_prologue_active()




func wait() -> void :
	if waiting or _ended or not _started or not can_wait():
		return
	waiting = true

	if is_instance_valid(bench_menu):
		bench_menu.set_shown(false)
	if is_instance_valid(cooking):
		cooking.menu.set_shown(false)
	var clock: Node = get_node("/root/Clock")
	var fader: Node = get_node("/root/Transitions")
	var to: float = clock.rest_target(clock.minutes)
	await fader.fade(1.0, WAIT_FADE_S)
	clock.minutes = to


	var tod: = get_tree().get_first_node_in_group("time_of_day")
	if tod != null:
		tod.apply_period(clock.period(), 0.0)
	_restore_pp()
	await get_tree().create_timer(0.3).timeout
	await fader.fade(0.0, WAIT_FADE_S)
	waiting = false
	var hud = _game().get_hud()
	if hud != null and hud.level_card != null:
		var night: bool = clock.period() == "night"
		hud.level_card.show_card("REST", "You rested until %s." % clock.format(to), "Your Pokémon's PP were restored.", 
			Color("6366f1") if night else UiKit.AMBER, "clock")







func _invite_tick(delta: float) -> void :
	var g: Node = _game()
	if _inviting or g.is_busy() or (is_instance_valid(cooking) and (cooking.owns_menu() or cooking.serving)) or not WildFriendScript.may_invite(g.live_friends().size()):
		_invite_t = 0.0
		return
	if _coming != null and is_instance_valid(_coming):


		if _player == null:
			return
		var gap: Vector3 = _player.global_position - _coming.global_position
		gap.y = 0.0
		if gap.length() <= INVITE_ARRIVE_M:
			_ask_invite(_coming)
		return
	_invite_t -= delta
	if _invite_t > 0.0:
		return
	_invite_t = INVITE_SCAN_S
	var who: = _find_wild()
	if who != null:
		_coming = who
		who._amb_set("curious", 14.0)




func _find_wild() -> Node3D:
	if _player == null:
		return null
	var best: Node3D = null
	var best_d: = INF
	for w in get_tree().get_nodes_in_group("wild"):
		if _asked.has(w.get_instance_id()) or w.get("_asleep") == true or w.get("leaving") == true:
			continue
		if w.has_method("alive") and not w.alive():
			continue
		if not _is_sociable(w):
			continue
		var d: float = w.global_position.distance_to(_player.global_position)
		if d <= INVITE_RANGE and d < best_d:
			best = w
			best_d = d
	return best




func _is_sociable(w: Node) -> bool:
	return int(w.get("behaviour")) == 0




func _ask_invite(w: Node3D) -> void :
	_inviting = true
	var g: Node = _game()
	g.talking = true
	_player.controls_enabled = false
	_asked[w.get_instance_id()] = true
	_coming = null


	var hud: Node = g.get_hud()
	var species: = str(w.get("species"))
	var yes: = false
	if hud != null and hud.has_method("ask_yes_no"):
		yes = await hud.ask_yes_no("", "A %s approached you. Do you want to feed the Pokémon?" % species)
	_inviting = false
	g.talking = false
	if _ended and is_instance_valid(_player) and not g.is_busy():
		_player.controls_enabled = true
	if _ended or not is_instance_valid(w):
		return
	if not yes:

		w.leaving = true
		w._leave_to = w.global_position + (w.global_position - _player.global_position).normalized() * 14.0
		w._leave_t = 6.0
		return
	w.make_friend(WildFriendScript.START_PICNIC)
	_seat_friend(w)
	_game().set_friend_value(w, w.friend + WildFriendScript.PICNIC_GAIN)




func _seat_friend(w: Node3D) -> void :
	w.seated = true
	w.ring_slot = _seated_friends.size() + 10
	w.ring_count = _seated_friends.size() + 11
	w.ring_radius = RING_RADIUS
	_seated_friends.append(w)


func _setup_ring() -> void :
	var g: Node = _game()
	var outs: = _out_indices(g)
	for k in outs.size():
		var i: int = outs[k]
		var c = g.companions.get(i)
		if not is_instance_valid(c):
			continue
		c.clear_act()
		c.ring_slot = k
		c.ring_count = outs.size()
		c.ring_radius = RING_RADIUS
		c.come_radius = RING_COME
		_stay[i] = 0.0
		_fed[i] = true
		_awake[i] = false
		_act_of[i] = ""
		c.set_act(load("res://scripts/creature.gd").Act.SIT)
		c.sit_target = global_position + berry_offset(k, outs.size())
	_settle_t = SETTLE_S




func _assign_act(i: int, a: String) -> void :
	var g: Node = _game()
	var c = g.companions.get(i)
	if not is_instance_valid(c) or String(_act_of.get(i, "")) == a:
		return
	_act_of[i] = a
	var CreatureDef: = load("res://scripts/creature.gd")
	if a != Actions.PICNIC_CHASE:
		c.chase_goal = Vector3.INF
		c.chase_lead = false
		_chase_angle_of.erase(i)
	match a:
		Actions.PICNIC_CHASE:
			c.set_act(CreatureDef.Act.PLAY)
		Actions.PICNIC_NAP:
			c.set_act(CreatureDef.Act.NAP)
		Actions.PICNIC_SIT:
			c.set_act(CreatureDef.Act.SIT)
			c.sit_target = _sit_target(c)
		_:
			c.set_act(CreatureDef.Act.CHAT)
	_awake[i] = a == Actions.PICNIC_CHAT




func _assign_tick(delta: float) -> void :
	_apply_t += delta
	if _apply_t < APPLY_S:
		return
	_apply_t = 0.0
	var acts: = _activities()
	_chase_chasers = []
	for i in _out_indices(_game()):
		_assign_act(i, String(acts.get(i, Actions.PICNIC_SIT)))
		if String(acts.get(i, "")) == Actions.PICNIC_CHASE:
			_chase_chasers.append(i)




func _activities() -> Dictionary:
	var g: Node = _game()
	var outs: = _out_indices(g)
	var mons: Array = []
	for i in outs:
		var m = g.party[i]
		mons.append({
			"hp": _frac(float(m.hp), float(m.max_hp)), 
			"pp": _frac(float(m.pp), float(m.pp_base)), 
			"mood": Actions.tier_of(m.friend), 
		})
	var acts: Array = Actions.picnic_assign(mons, _t)
	var out: = {}
	for k in outs.size():
		out[outs[k]] = acts[k]
	return out



static func _frac(value: float, base: float) -> float:
	return 1.0 if base <= 0.0 else value / base






func _chase_tick(delta: float) -> void :
	if _chase_chasers.size() < 2:
		return
	var g: Node = _game()
	var cdef: = load("res://scripts/creature.gd")
	for slot in _chase_chasers.size():
		var i: int = _chase_chasers[slot]
		var c = g.companions.get(i)
		if not is_instance_valid(c):
			continue
		if c.act != cdef.Act.PLAY:
			c.set_act(cdef.Act.PLAY)



		var ang: float = float(_chase_angle_of.get(i, _loop_angle(c.global_position)))
		ang = fposmod(ang + CHASE_ANG_RATE * delta, TAU)
		_chase_angle_of[i] = ang
		var goal: Vector3 = global_position\
		+ Vector3(cos(ang) * CHASE_LOOP_A, 0.0, sin(ang) * CHASE_LOOP_B)
		goal.y = global_position.y
		c.chase_goal = goal
		c.chase_lead = slot == 0




func _loop_angle(pos: Vector3) -> float:
	var d: = pos - global_position
	return atan2(d.z / CHASE_LOOP_B, d.x / CHASE_LOOP_A)





func _chase_cry_tick(delta: float) -> void :
	_cry_since += delta
	if _chase_chasers.size() < 2 or not chase_cry_gap_ok(_cry_since):
		return
	var i: int = _chase_chasers[randi() % _chase_chasers.size()]
	var c = _game().companions.get(i)
	if not is_instance_valid(c):
		return
	_cry_since = 0.0
	var a: Node = _audio()
	if a != null:
		a.cry(c.species, c.global_position)




static func chase_cry_gap_ok(since_last: float) -> bool:
	return since_last >= CHASE_CRY_GAP




func _sit_target(c) -> Vector3:
	var n: = maxi(c.ring_count, 1)
	var ang: = TAU * float(c.ring_slot) / float(n)
	var t: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * SIT_RADIUS
	t.y = global_position.y
	return t




func _eat_tick(delta: float) -> void :
	var g: Node = _game()
	_eat_t += delta
	for i in _berries.keys():
		if _fed.get(i, false):
			continue
		var c = g.companions.get(i)
		var berry = _berries[i]
		var arrived: bool = is_instance_valid(c) and berry != null\
		and c.global_position.distance_to(berry.global_position) < EAT_DIST
		if arrived:
			c.react_feed()
			berry.queue_free()
			_berries[i] = null
			_fed[i] = true
			_assign_act(i, String(_activities().get(i, Actions.PICNIC_SIT)))
		elif _eat_t >= EAT_WAIT_S:
			if berry != null:
				berry.queue_free()
				_berries[i] = null
			_fed[i] = true
			_assign_act(i, String(_activities().get(i, Actions.PICNIC_SIT)))







func _chatter_tick(delta: float) -> void :
	_chatter_since += delta
	if not chatter_gap_ok(_chatter_since):
		return
	var g: Node = _game()
	var awake: Array = []
	for i in _awake.keys():
		var c = g.companions.get(i)
		if bool(_awake[i]) and is_instance_valid(c):
			awake.append(i)
	if awake.is_empty():
		return
	var i: int = awake[randi() % awake.size()]
	var c = g.companions[i]
	_chatter_since = 0.0
	var at: Vector3 = c.head_pos(CHATTER_LIFT)
	var emote: = chatter_emote(randf(), randf())
	if emote == "":
		_vfx().chatter_lines(at)
	else:
		_vfx().emote(emote, at)
	var a: Node = _audio()
	if a != null:
		a.cry(c.species, c.global_position)





static func chatter_emote(roll: float, pick: float) -> String:
	if roll >= EMOTE_CHANCE:
		return ""
	return "question" if pick < 0.5 else "bang"




static func chatter_gap_ok(since_last: float) -> bool:
	return since_last >= CHATTER_GAP




func _track(delta: float) -> void :
	var g: Node = _game()
	for i in _stay.keys():
		var c = g.companions.get(i)
		if not g.is_out(i) or not is_instance_valid(c):
			_stay.erase(i)
			continue
		_stay[i] = float(_stay[i]) + delta


func _clear_acts() -> void :
	var g: Node = _game()
	for i in _stay.keys():
		var c = g.companions.get(i)
		if is_instance_valid(c):
			c.clear_act()





func _restore_pp() -> void :
	var g: Node = _game()
	for i in g.party.size():
		var m = g.party[i]
		m.pp = m.pp_base
		var c = g.companions.get(i)
		if is_instance_valid(c) and c.mon == m:
			c.combat.pp_max = c.combat.pp_base


func _out_indices(g) -> Array:
	var outs: Array = []
	for i in g.party.size():
		if g.is_out(i) and is_instance_valid(g.companions.get(i)):
			outs.append(i)
	return outs






func _build_prop() -> void :
	_prop = Node3D.new()
	_prop.name = "PicnicProp"
	add_child(_prop)
	if _bench != null:
		return
	var vfx: Node = _vfx()
	var shadow: MeshInstance3D = vfx.disc(CLOTH.x * 0.5, Color(0, 0, 0, 0.1))
	shadow.scale = Vector3(1.0, 1.0, CLOTH.y / CLOTH.x)
	shadow.position.y = 0.004
	_prop.add_child(shadow)
	_prop.add_child(_cloth())
	_prop.add_child(_basket())




func _cloth() -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = CLOTH
	var mat: = StandardMaterial3D.new()
	mat.albedo_texture = _assets[CLOTH_TEX]
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.3
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = mat
	mi.mesh = pm
	mi.position.y = CLOTH_Y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi




func _basket() -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = _assets["res://assets/sprites/picnic/cooking/basket_cooking.png"]
	s.pixel_size = 0.85 / 128.0
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.offset = Vector2(0, 58)
	s.position = Vector3(CLOTH.x * 0.5 - 0.35, CLOTH_Y, - (CLOTH.y * 0.5 - 0.35))
	return s



func _make_berry(slot: int, count: int) -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = _assets[berry_for_slot(slot)]
	s.pixel_size = BERRY_M / 16.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	s.position = berry_offset(slot, count) + Vector3(0.0, CLOTH_Y + 0.02, 0.0)
	return s





func _theme_on() -> void :
	var a: Node = _audio()
	if a != null:
		a.push_music("picnic", "music/pelago")
	var post: Node = _post_fx()
	if post == null:
		return
	_post_prev = {"vignette": post.vignette, "toning": post.toning, "highlight_tint": post.highlight_tint}
	post.vignette = minf(1.0, float(post.vignette) + POST_VIGNETTE)
	post.toning = minf(1.0, float(post.toning) + POST_TONING)
	post.highlight_tint = (post.highlight_tint as Color).lerp(WARM_TINT, POST_WARM)



func _theme_off() -> void :
	var a: Node = _audio()
	if a != null:
		a.pop_music("picnic")
	var post: Node = _post_fx()
	if post == null or _post_prev.is_empty():
		return
	post.vignette = _post_prev["vignette"]
	post.toning = _post_prev["toning"]
	post.highlight_tint = _post_prev["highlight_tint"]




func _game():
	return get_node("/root/Game")


func _vfx():
	return get_node("/root/Vfx")


func _audio():
	return get_node_or_null("/root/Audio")



func _post_fx():
	var n: Node = self
	while n != null:
		var p: Node = n.get_node_or_null("PostFX")
		if p != null:
			return p
		n = n.get_parent()
	return null



func _external_busy() -> bool:
	var g = _game()
	var battle: Node = get_node("/root/Battle")
	var transitions: Node = get_node("/root/Transitions")
	return battle.in_battle or battle._ambush or g.cutscene or g.talking or transitions.busy()\
	or (g.menu_open and _bench == null and not (is_instance_valid(cooking) and cooking.owns_menu()))
