class_name GameState
extends RefCounted




const Cooking: = preload("res://scripts/world/cooking.gd")
const ItemsData: = preload("res://scripts/items.gd")
const Capture: = preload("res://scripts/stats/capture.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const TrainerLevel: = preload("res://scripts/stats/trainer_level.gd")
const BreederLevel: = preload("res://scripts/stats/breeder_level.gd")
const CreatureDef: = preload("res://scripts/creature.gd")
const DebugScript: = preload("res://scripts/debug.gd")

const SAVE_VERSION: = 2
const DEFAULT_PLAYER_NAME: = "RED"
const DEFAULT_RIVAL_NAME: = "BLUE"


const DEFAULT_GENDER: = "red"
const GENDERS: = ["red", "green"]
const MONTHS: = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

const NEW_GAME_MONEY: = 3000

const MAX_COINS: = 9999

const DEFAULT_CLOCK_MINUTES: = 540.0
const DEFAULT_BAG: = {"potion": 1, "rice": 2, "oran_berry": 2}
const DEFAULT_QUICK_SLOTS: = ["potion", "super_potion", "poke_ball", "antidote"]


const TRAINER_PAYOUTS: = {
	"rival": 35, "youngster": 16, "bug_catcher": 12, "lass": 16, "camper": 20, 
	"picnicker": 20, "hiker": 36, "jr_trainer": 20, "gym_leader": 99, 
	"poke_maniac": 24, 
	"sailor": 32, "fisherman": 36, "gentleman": 72, "engineer": 48, 
	"channeler": 32, 
	"psychic": 20, 
	"juggler": 40, "tamer": 40, 
	"burglar": 24, "super_nerd": 24, 
	"cooltrainer": 36, 
	"black_belt": 24, 
	"team_rocket": 32, 
}

const HOME_HEAL_POINT: = {"scene": "res://scenes/interiors/pallet_town_interiors.tscn", 
	"pos": [38.4, 0.0, 1.2], "facing": 3, "home": true}


var party: Array = []
var box: Array = []
var bag: Dictionary = {}
var selected_ball: = "poke_ball"
var quick_slots: Array = []

var registered_item: = ""
var flags: Dictionary = {}

var badges: Array = []
var player_name: = DEFAULT_PLAYER_NAME



var player_gender: = DEFAULT_GENDER:
	set(v):
		player_gender = v
		UiKit.set_version(v)


var rival_name: = DEFAULT_RIVAL_NAME

var trainer_id: = ""

var started_at: = 0
var play_time: = 0.0

var clock_minutes: = DEFAULT_CLOCK_MINUTES
var money: int = NEW_GAME_MONEY

var coins: = 0

var trainer_exp: = 0
var ev_read_order: Array = []

var breeder_exp: = 0
var iv_read_order: Array = []
var picnic_xp_at: = 0.0
var meal_day: = -1
var meals_used: = 0
var last_meal: Dictionary = {}
var dex_seen: Dictionary = {}
var dex_caught: Dictionary = {}
var last_heal_point: Dictionary = {}

var repel_steps: = 0

var daycare: Dictionary = {}

var egg_carry: = 0.0


var reward_override: = -1


var weather: Dictionary = {}


var forage: Dictionary = {}


var market: Dictionary = {}


var companions: Dictionary = {}


var friend_nodes: Array = []

var friends: Array = []
var talking: = false
var menu_open: = false
var cutscene: = false

func _init() -> void :
	reset_new_game()




func reset_new_game() -> void :
	party = []
	box = []
	bag = DEFAULT_BAG.duplicate()
	if DebugScript.enabled:
		bag["master_ball"] = 1
	selected_ball = "poke_ball"
	quick_slots = DEFAULT_QUICK_SLOTS.duplicate()
	flags = {}
	badges = []
	player_name = DEFAULT_PLAYER_NAME
	player_gender = DEFAULT_GENDER
	rival_name = DEFAULT_RIVAL_NAME
	trainer_id = new_trainer_id()
	started_at = int(Time.get_unix_time_from_system())
	play_time = 0.0
	clock_minutes = DEFAULT_CLOCK_MINUTES
	money = NEW_GAME_MONEY
	coins = 0
	trainer_exp = 0
	ev_read_order = TrainerLevel.new_order()
	breeder_exp = 0
	iv_read_order = BreederLevel.new_order()
	picnic_xp_at = 0.0
	meal_day = -1
	meals_used = 0
	last_meal = {}
	dex_seen = {}
	dex_caught = {}
	last_heal_point = {}
	repel_steps = 0
	daycare = {}
	egg_carry = 0.0
	reward_override = -1
	weather = {}
	forage = {}
	market = {}
	reset_runtime()


func reset_runtime() -> void :
	companions = {}
	friend_nodes = []
	talking = false
	menu_open = false
	cutscene = false
	reward_override = -1


func to_dict() -> Dictionary:
	var p: Array = []
	for m in party:
		p.append(m.to_dict())
	var b: Array = []
	for m in box:
		b.append(m.to_dict())
	return {"v": SAVE_VERSION, "party": p, "box": b, "bag": bag.duplicate(), "friends": friends.duplicate(true), 
		"selected_ball": selected_ball, "quick_slots": quick_slots.duplicate(), 
		"registered_item": registered_item, 
		"flags": flags.duplicate(), "badges": badges.duplicate(), 
		"player_name": player_name, "player_gender": player_gender, 
		"rival_name": rival_name, "trainer_id": trainer_id, "started_at": started_at, 
		"play_time": play_time, "clock_minutes": clock_minutes, 
		"money": money, "coins": coins, "trainer_exp": trainer_exp, "ev_read_order": ev_read_order.duplicate(), 
		"breeder_exp": breeder_exp, "iv_read_order": iv_read_order.duplicate(), "picnic_xp_at": picnic_xp_at, 
		"meal_day": meal_day, "meals_used": meals_used, "last_meal": last_meal.duplicate(true), 
		"dex_seen": _sorted_keys(dex_seen), "dex_caught": _sorted_keys(dex_caught), 
		"last_heal_point": last_heal_point.duplicate(), "repel_steps": repel_steps, 
		"daycare": daycare.duplicate(true), 
		"weather": weather.duplicate(true), "forage": forage.duplicate(true), 
		"market": market.duplicate(true)}


func from_dict(d: Dictionary) -> void :
	reset_runtime()
	party = []
	for md in d.get("party", []):
		if md is Dictionary:
			party.append(MonScript.from_dict(md))
	box = []
	for md in d.get("box", []):
		if md is Dictionary:
			box.append(MonScript.from_dict(md))
	var b = d.get("bag", DEFAULT_BAG)
	bag = b.duplicate() if b is Dictionary else DEFAULT_BAG.duplicate()
	selected_ball = str(d.get("selected_ball", "poke_ball"))
	var q = d.get("quick_slots", DEFAULT_QUICK_SLOTS)
	quick_slots = q.duplicate() if q is Array and q.size() == 4 else DEFAULT_QUICK_SLOTS.duplicate()
	registered_item = str(d.get("registered_item", ""))
	var f = d.get("flags", {})
	flags = f.duplicate() if f is Dictionary else {}



	if bag.has("tea"):
		bag.erase("tea")
		flags["tea_removed"] = true
	if not flags.get("night_prologue_started", false):
		flags["night_prologue_done"] = true
	var bd = d.get("badges", [])
	badges = bd.duplicate() if bd is Array else []
	var fr = d.get("friends", [])
	friends = fr.duplicate(true) if fr is Array else []
	var n: = str(d.get("player_name", DEFAULT_PLAYER_NAME)).strip_edges()
	player_name = n if n != "" else DEFAULT_PLAYER_NAME
	var pg: = str(d.get("player_gender", DEFAULT_GENDER))
	player_gender = pg if GENDERS.has(pg) else DEFAULT_GENDER
	var rn: = str(d.get("rival_name", DEFAULT_RIVAL_NAME)).strip_edges()
	rival_name = rn if rn != "" else DEFAULT_RIVAL_NAME
	var tid: = str(d.get("trainer_id", "")).strip_edges()
	trainer_id = tid if tid != "" else new_trainer_id()
	for mon in party + box:
		mon.ensure_ot_id(trainer_id, player_name)
	started_at = maxi(int(d.get("started_at", 0)), 0)
	var pt = d.get("play_time", 0.0)
	play_time = maxf(0.0, float(pt)) if (pt is float or pt is int) else 0.0
	var cm = d.get("clock_minutes", DEFAULT_CLOCK_MINUTES)
	clock_minutes = float(cm) if (cm is float or cm is int) else DEFAULT_CLOCK_MINUTES
	money = maxi(int(d.get("money", NEW_GAME_MONEY)), 0)
	coins = clampi(int(d.get("coins", 0)), 0, MAX_COINS)
	trainer_exp = maxi(int(d.get("trainer_exp", 0)), 0)
	var ro = d.get("ev_read_order", [])
	ev_read_order = ro.duplicate() if TrainerLevel.valid_order(ro) else TrainerLevel.new_order()
	breeder_exp = maxi(int(d.get("breeder_exp", 0)), 0)
	var iro = d.get("iv_read_order", [])
	iv_read_order = iro.duplicate() if BreederLevel.valid_order(iro) else BreederLevel.new_order()
	picnic_xp_at = float(d.get("picnic_xp_at", 0.0))
	meal_day = int(d.get("meal_day", -1))
	meals_used = clampi(int(d.get("meals_used", 0)), 0, 3)
	last_meal = Cooking.clean_buff(d.get("last_meal", {}))
	dex_seen = _set_from(d.get("dex_seen", []))
	dex_caught = _set_from(d.get("dex_caught", []))
	var hp = d.get("last_heal_point", {})
	last_heal_point = hp.duplicate() if hp is Dictionary else {}
	repel_steps = maxi(int(d.get("repel_steps", 0)), 0)
	var dcd = d.get("daycare", {})
	daycare = dcd.duplicate(true) if dcd is Dictionary else {}
	var wd = d.get("weather", {})
	weather = wd.duplicate(true) if wd is Dictionary else {}
	var fg = d.get("forage", {})
	forage = fg.duplicate(true) if fg is Dictionary else {}
	var mk = d.get("market", {})
	market = mk.duplicate(true) if mk is Dictionary else {}
	_retro_fixes()






func _retro_fixes() -> void :
	if flags.get("tm03_retro", false):
		return
	if not (badges.has("cascade") or bool(flags.get("cascade_badge", false))):
		return
	flags["tm03_retro"] = true
	if item_count("tm03") <= 0:
		add_item("tm03", 1)



static func new_trainer_id() -> String:
	return "%05d" % randi_range(0, 99999)



static func format_started(ts: int) -> String:
	if ts <= 0:
		return ""
	var d: = Time.get_datetime_dict_from_unix_time(ts)
	return "%s %d, %d" % [MONTHS[d.month - 1], d.day, d.year]



static func format_time(secs: float) -> String:
	var m: = floori(secs / 60.0)
	return "%d:%02d" % [floori(m / 60.0), m % 60]



static func _sorted_keys(set: Dictionary) -> Array:
	var out: Array = set.keys()
	out.sort()
	return out



static func _set_from(v) -> Dictionary:
	var out: = {}
	if v is Array:
		for s in v:
			if s is String and s != "":
				out[s] = true
	elif v is Dictionary:
		for s in v:
			if v[s]:
				out[s] = true
	return out




func is_green() -> bool:
	return player_gender == "green"

func is_out(i: int) -> bool:
	return companions.has(i) and is_instance_valid(companions[i])





static func out_slots(out: Array) -> Array:
	var slots: = []
	var k: = 0
	for o in out:
		slots.append(k if o else -1)
		if o:
			k += 1
	return slots





func swap_party(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= party.size() or b >= party.size():
		return false
	var tmp = party[a]
	party[a] = party[b]
	party[b] = tmp
	var ca = companions.get(a)
	var cb = companions.get(b)
	companions.erase(a)
	companions.erase(b)
	if cb != null:
		companions[a] = cb
		if "follow_slot" in cb:
			cb.follow_slot = a
	if ca != null:
		companions[b] = ca
		if "follow_slot" in ca:
			ca.follow_slot = b
	return true



func default_slot(assist: bool) -> int:
	for i in party.size():
		var m = party[i]
		if party[i].hp > 0 and (m.default_assist if assist else m.default_wild):
			return i
	return -1



func toggle_default(i: int, assist: bool) -> void :
	if i < 0 or i >= party.size():
		return
	var on: bool = not (party[i].default_assist if assist else party[i].default_wild)
	for m in party:
		if assist:
			m.default_assist = false
		else:
			m.default_wild = false
	if on:
		party[i].default_assist = assist
		party[i].default_wild = not assist



func first_healthy(prefer_out: = true) -> int:
	if prefer_out:
		for i in party.size():
			if is_out(i) and party[i].hp > 0:
				return i
	for i in party.size():
		if party[i].hp > 0:
			return i
	return -1



func best_heal_item(missing: int) -> String:
	var best: = ""
	var best_amt: = 0
	for id in bag:
		if bag[id] <= 0:
			continue
		var e: Dictionary = ItemsData.item(id).get("effect", {})
		if not e.has("hp"):
			continue
		var amt: int = 9999 if str(e.hp) == "full" else int(e.hp)
		var better: = best == "" or (amt >= missing and (best_amt < missing or amt < best_amt)) or (best_amt < missing and amt > best_amt)
		if better:
			best = id
			best_amt = amt
	return best



func add_starter(sp_name: String, lv: int, m = null) -> RefCounted:
	if flags.get("starter_chosen", false):
		return null
	if m == null:
		m = MonScript.create(sp_name, lv)
	m.owner = "player"
	if m.met_level <= 0:
		m.met_level = m.level
	if m.met_zone == "":
		m.met_zone = SaveGame.location_name()
	party.append(m)
	flags["starter_chosen"] = true
	flags["starter_" + sp_name.to_lower()] = true
	return m


func heal_all() -> void :
	for i in party.size():
		party[i].heal_full()





const BOX_SLOTS: = 30
const BOX_COUNT: = 6
const BOX_CAPACITY: = BOX_SLOTS * BOX_COUNT

const PARTY_CAPACITY: = 6



func healthy_count() -> int:
	var n: = 0
	for m in party:
		if m.hp > 0:
			n += 1
	return n




func deposit_to_box(i: int) -> Dictionary:
	if i < 0 or i >= party.size():
		return {"ok": false, "text": "There's nothing to deposit."}
	if is_out(i):
		return {"ok": false, "text": "%s is out of its ball. Recall it first." % party[i].display_name}
	if box.size() >= BOX_CAPACITY:
		return {"ok": false, "text": "The box is full!"}
	if party[i].hp > 0 and healthy_count() <= 1:
		return {"ok": false, "text": "You can't deposit your last Pokémon!"}
	var m = remove_from_party(i)
	m.heal_full()
	box.append(m)
	return {"ok": true, "text": "%s was stored in the box." % m.display_name}




func remove_from_party(i: int):
	var m = party[i]
	var rekeyed: = {}
	for k in companions:
		if k < i:
			rekeyed[k] = companions[k]
		elif k > i:
			rekeyed[k - 1] = companions[k]
	companions = rekeyed
	party.remove_at(i)
	return m



func withdraw_from_box(j: int) -> Dictionary:
	if j < 0 or j >= box.size():
		return {"ok": false, "text": "There's nothing to withdraw."}
	if party.size() >= PARTY_CAPACITY:
		return {"ok": false, "text": "Your party is full!"}
	var m = box[j]
	box.remove_at(j)
	m.heal_full()
	party.append(m)
	return {"ok": true, "text": "%s joined your party." % m.display_name}



func release_from_box(j: int) -> Dictionary:
	if j < 0 or j >= box.size():
		return {"ok": false, "text": "There's nothing to release."}
	if party.size() + box.size() <= 1:
		return {"ok": false, "text": "You can't release your last Pokémon!"}
	var m = box[j]
	box.remove_at(j)
	return {"ok": true, "text": "%s was released. Bye, %s!" % [m.display_name, m.display_name]}





func add_coins(n: int) -> int:
	var fit: = clampi(n, 0, MAX_COINS - coins)
	coins += fit
	return fit




func trainer_level() -> int:
	return TrainerLevel.level_for_exp(trainer_exp)



func set_trainer_level(level: int) -> void :
	trainer_exp = TrainerLevel.exp_for_level(clampi(level, 1, TrainerLevel.max_level()))



func add_trainer_exp(n: int) -> Array:
	var before: = trainer_level()
	trainer_exp += maxi(n, 0)
	var crossed: Array = []
	for l in range(before + 1, trainer_level() + 1):
		crossed.append(l)
	return crossed


func ev_multiplier() -> int:
	return TrainerLevel.ev_multiplier(trainer_level())




func breeder_level() -> int:
	return BreederLevel.level_for_exp(breeder_exp)



func set_breeder_level(level: int) -> void :
	breeder_exp = BreederLevel.exp_for_level(clampi(level, 1, BreederLevel.max_level()))



func add_breeder_exp(n: int) -> Array:
	var before: = breeder_level()
	breeder_exp += maxi(n, 0)
	var crossed: Array = []
	for l in range(before + 1, breeder_level() + 1):
		crossed.append(l)
	return crossed



func iv_known() -> Array:
	if not BreederLevel.valid_order(iv_read_order):
		iv_read_order = BreederLevel.new_order()
	return BreederLevel.known_stats(breeder_level(), iv_read_order)



func ev_known() -> Array:
	if not TrainerLevel.valid_order(ev_read_order):
		ev_read_order = TrainerLevel.new_order()
	return TrainerLevel.known_stats(trainer_level(), ev_read_order)



func ev_gain_parts(got: Dictionary) -> Array:
	var known: = ev_known()
	var parts: Array = []
	var hidden: = 0
	for stat in got:
		if known.has(stat):
			parts.append("+%d %s EV" % [got[stat], StatCalc.STAT_SHORT[stat]])
		else:
			hidden += int(got[stat])
	if hidden > 0:
		parts.append("+%d EV" % hidden)
	return parts



static func format_money(amount: int) -> String:
	return "₽%d" % amount



static func base_payout(trainer_class: String) -> int:
	return int(TRAINER_PAYOUTS.get(trainer_class, 16))



func trainer_payout(trainer_class: String, last_level: int) -> int:
	if reward_override >= 0:
		return reward_override
	return base_payout(trainer_class) * maxi(last_level, 1)





func mark_seen(sp_name: String) -> void :
	if sp_name == "":
		return
	var first: = not dex_seen.has(sp_name)
	dex_seen[sp_name] = true
	if first:
		Analytics.track("dex_new_species", {"species": sp_name, "kind": "seen", 
			"seen_total": dex_seen.size(), "caught_total": dex_caught.size()})



func mark_caught(sp_name: String) -> void :
	if sp_name == "":
		return
	var first: = not dex_caught.has(sp_name)
	dex_seen[sp_name] = true
	dex_caught[sp_name] = true
	if first:
		Analytics.track("dex_new_species", {"species": sp_name, "kind": "caught", 
			"seen_total": dex_seen.size(), "caught_total": dex_caught.size()})


func dex_seen_count() -> int:
	return dex_seen.size()


func dex_caught_count() -> int:
	return dex_caught.size()





func whiteout_loss() -> int:
	return floori(money / 2.0)



func whiteout() -> int:
	var loss: = whiteout_loss()
	money -= loss
	heal_all()
	return loss



func heal_point() -> Dictionary:
	return last_heal_point if not last_heal_point.is_empty() else HOME_HEAL_POINT



func is_home_heal_point() -> bool:
	return last_heal_point.is_empty() or bool(last_heal_point.get("home", false))




func ball_name(id: String) -> String:
	return Capture.ball(id).get("name", id)


func item_count(id: String) -> int:
	return int(bag.get(id, 0))


func add_item(id: String, n: = 1) -> void :
	bag[id] = item_count(id) + n
	print("[bag] +%d %s (now %d)" % [n, id, bag[id]])


func remove_item(id: String, n: = 1) -> bool:
	if item_count(id) < n:
		return false
	bag[id] = item_count(id) - n
	if bag[id] <= 0:
		bag.erase(id)
	return true



func give_held(i: int, id: String) -> Dictionary:
	if i < 0 or i >= party.size() or not ItemsData.held_assignable(id) or item_count(id) <= 0:
		return {"ok": false, "text": "That item is no longer available."}
	var m = party[i]
	var old: = String(m.held)
	remove_item(id)
	m.held = id
	if old != "":
		add_item(old)
	return {"ok": true, "assigned": id, "text": "%s is holding %s.%s" % [m.display_name, ItemsData.item_name(id), 
		" Returned %s to the Bag." % ItemsData.item_name(old) if old != "" else ""]}


func take_held(i: int) -> Dictionary:
	if i < 0 or i >= party.size() or party[i].held == "":
		return {"ok": false, "text": "No held item."}
	var id: = String(party[i].held)
	party[i].held = ""
	add_item(id)
	return {"ok": true, "text": "Returned %s to the Bag." % ItemsData.item_name(id)}



func item_targets_party(id: String) -> bool:
	var it: = ItemsData.item(id)
	var e: Dictionary = it.get("effect", {})
	return e.has("hp") or e.has("pp") or e.has("cure") or e.has("level") or e.has("teach") or e.has("stat")\
	or e.has("ev") or e.has("revive") or e.has("guard") or e.has("evolve")



func item_battle_usable(id: String) -> bool:
	if ItemsData.pocket_of(id) == "balls":
		return true
	var e: Dictionary = ItemsData.item(id).get("effect", {})
	return e.has("hp") or e.has("pp") or e.has("cure") or e.has("stat") or e.has("revive")\
	or e.has("guard") or e.has("flee")


func set_quick_slot(k: int, id: String) -> void :
	if k < 0 or k >= 4:
		return
	var old: = quick_slots.find(id)
	if old >= 0 and old != k:
		quick_slots[old] = quick_slots[k]
	quick_slots[k] = id



func meal_charges() -> int:
	return Cooking.remaining(meal_day, meals_used, clock_minutes)


func cooking_problem() -> String:
	if party.is_empty():
		return "You have no Pokémon in your party."
	if Cooking.active(last_meal, clock_minutes):
		return "Active meal: %s remaining." % Cooking.time_left(last_meal, clock_minutes)
	for m in party:
		if Cooking.active(m.meal_buff, clock_minutes):
			return "Active meal: %s remaining." % Cooking.time_left(m.meal_buff, clock_minutes)
	if meal_charges() <= 0:
		return "No meals left. Meals refill at midnight."
	return ""


func cook_meal(id: String, berries: Array, roll: = 0) -> Dictionary:
	var why: = cooking_problem()
	if why == "":
		why = Cooking.problem(id, berries, bag, breeder_level())
	if why != "":
		return {"ok": false, "reason": why}
	var r: = Cooking.recipe(id)
	var buff: = Cooking.resolve(id, berries, clock_minutes, roll)
	for item in Cooking.cost(r, berries):
		remove_item(String(item), int(Cooking.cost(r, berries)[item]))
	if meal_day != Cooking.day(clock_minutes):
		meal_day = Cooking.day(clock_minutes)
		meals_used = 0
	meals_used += 1
	last_meal = buff.duplicate(true)
	for m in party:
		m.meal_buff = buff.duplicate(true)
	var levels: = add_breeder_exp(int(r.xp))
	return {"ok": true, "buff": buff, "xp": int(r.xp), "levels": levels}
