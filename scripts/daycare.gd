extends RefCounted










const MonScript: = preload("res://scripts/stats/mon.gd")
const Dex: = preload("res://scripts/dex.gd")
const Breeder: = preload("res://scripts/stats/breeder_level.gd")

const XP_PER_MINUTE: = 1.0
const PRICE_BASE: = 100
const PRICE_PER_LEVEL: = 100

const EGG_MIN_DAYS: = 1.0
const EGG_MAX_DAYS: = 3.0

const EGG_STEPS: = 1280
const STEP_M: = 0.8
const HATCH_LEVEL: = 5


static func has_mon(dc: Dictionary) -> bool:
	return not dc.is_empty() and dc.get("mon") is Dictionary and not (dc["mon"] as Dictionary).is_empty()



static func base_form(species: String) -> String:
	var cur: = species
	for _i in 4:
		var parent: = ""
		for sp in Dex.all_species():
			for evo in Dex.evolutions(String(sp)):
				if String(evo.get("into", "")) == cur:
					parent = String(sp)
					break
			if parent != "":
				break
		if parent == "":
			return cur
		cur = parent
	return cur


static func deposit(mon: RefCounted, now: float, rng: RandomNumberGenerator) -> Dictionary:
	return {"mon": mon.to_dict(), "since": now, "egg_due": roll_due(now, rng)}


static func roll_due(now: float, rng: RandomNumberGenerator) -> float:
	return now + rng.randf_range(EGG_MIN_DAYS, EGG_MAX_DAYS) * 1440.0


static func xp_earned(dc: Dictionary, now: float) -> int:
	if not has_mon(dc):
		return 0
	return int(maxf(now - float(dc.get("since", now)), 0.0) * XP_PER_MINUTE)




static func grown(dc: Dictionary, now: float) -> RefCounted:
	var m = MonScript.from_dict(dc["mon"])
	m.add_exp(xp_earned(dc, now))
	return m


static func levels_gained(dc: Dictionary, now: float) -> int:
	if not has_mon(dc):
		return 0
	return int(grown(dc, now).level) - int((dc["mon"] as Dictionary).get("level", 1))


static func price(levels: int) -> int:
	return PRICE_BASE + PRICE_PER_LEVEL * maxi(levels, 0)


static func egg_ready(dc: Dictionary, now: float) -> bool:
	return has_mon(dc) and float(dc.get("egg_due", -1.0)) >= 0.0 and now >= float(dc["egg_due"])



static func collect_egg(dc: Dictionary, now: float, rng: RandomNumberGenerator, breeder_level: = 1) -> RefCounted:
	var parent: Dictionary = dc["mon"]
	var sp: = base_form(String(parent.get("species", "")))
	dc["egg_due"] = roll_due(now, rng)
	var egg = MonScript.create_egg(sp, EGG_STEPS, rng)
	egg.ivs = Breeder.egg_ivs(parent.get("ivs", {}), breeder_level, rng)
	egg.recalc()
	return egg



static func steps_for(metres: float, carry: float) -> Vector2:
	var total: = carry + metres
	var n: = floorf(total / STEP_M)
	return Vector2(n, total - n * STEP_M)





static func leave(state, idx: int, rng: RandomNumberGenerator) -> RefCounted:
	var mon = state.remove_from_party(idx)
	state.daycare = deposit(mon, state.clock_minutes, rng)
	return mon



static func take_egg(state, rng: RandomNumberGenerator) -> RefCounted:
	if not egg_ready(state.daycare, state.clock_minutes) or state.party.size() >= state.PARTY_CAPACITY:
		return null
	var egg = collect_egg(state.daycare, state.clock_minutes, rng, state.breeder_level())
	egg.owner = "player"
	state.party.append(egg)
	return egg



static func take_back(state) -> Dictionary:
	var now: float = state.clock_minutes
	var cost: = price(levels_gained(state.daycare, now))
	if state.money < cost:
		return {"ok": false, "text": "You don't have enough money!"}
	if state.party.size() >= state.PARTY_CAPACITY:
		return {"ok": false, "text": "Your party is full!"}
	var m = grown(state.daycare, now)
	m.owner = "player"
	state.money -= cost
	state.party.append(m)
	state.daycare = {}
	return {"ok": true, "text": "", "mon": m, "cost": cost}
