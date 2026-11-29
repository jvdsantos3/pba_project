extends RefCounted













const Capture: = preload("res://scripts/stats/capture.gd")

const START: = 50.0
const MAX: = 100.0
const BAIT_STEP: = 18.0
const ROCK_STEP: = -6.0
const BAIT_TIME: = 8.0
const ROCK_TIME: = 6.0
const BAIT_CATCH: = 0.5
const ROCK_CATCH: = 3.0
const BAIT_FLEE: = 0.5
const ROCK_FLEE: = 1.5
const SAFARI_BALL: = 1.5

const CD_BAIT: = 1.0
const CD_ROCK: = 0.8
const CD_BALL: = 0.6
const CD_SWITCH: = 3.0
const PROFILES: = "res://data/safari.json"
const BALLS: = 30

const LEAVE_BASE: = 2.0
const LEAVE_PER_SPEED: = 1.0 / 25.0

var closeness: = START
var bait_t: = 0.0
var rock_t: = 0.0
var catch_rate: = 45
var level: = 20
var base_speed: = 50
var flee_below: = 0.0
var leave_mult: = 1.0
var balls: = BALLS

var over: = ""
var rng: = RandomNumberGenerator.new()


static var _profiles: = {}



static func profile(species: String, base_speed_: int) -> Dictionary:
	if _profiles.is_empty():
		var f: = FileAccess.open(PROFILES, FileAccess.READ)
		if f != null:
			_profiles = JSON.parse_string(f.get_as_text()).get("species", {})
		if _profiles.is_empty():
			_profiles = {"_": {}}
	if _profiles.has(species):
		return _profiles[species]
	return {"flee_below": clampf((float(base_speed_) - 40.0) / 3.0, 0.0, 30.0), "leave": 1.0, "start": START}


static func create(catch_rate_: int, level_: int, base_speed_: int, prof: = {}) -> RefCounted:
	var s = load("res://scripts/stats/safari.gd").new()
	s.catch_rate = catch_rate_
	s.level = level_
	s.base_speed = base_speed_
	s.flee_below = float(prof.get("flee_below", 0.0))
	s.leave_mult = float(prof.get("leave", 1.0))
	s.closeness = float(prof.get("start", START))
	s.rng.randomize()
	return s



static func cooldowns_after(action: String) -> Array:
	match action:
		"bait":
			return [CD_BAIT, CD_SWITCH, 0.0]
		"rock":
			return [CD_SWITCH, CD_ROCK, 0.0]
	return [0.0, 0.0, CD_BALL]


func state() -> String:
	if bait_t > 0.0:
		return "eating"
	if rock_t > 0.0:
		return "angry"
	return "watching"


func leave_rate() -> float:
	var r: = (LEAVE_BASE + float(base_speed) * LEAVE_PER_SPEED) * leave_mult
	if bait_t > 0.0:
		r *= BAIT_FLEE
	if rock_t > 0.0:
		r *= ROCK_FLEE
	return r


func catch_mult() -> float:
	if bait_t > 0.0:
		return BAIT_CATCH
	if rock_t > 0.0:
		return ROCK_CATCH
	return 1.0



func proximity() -> float:
	return 0.4 + 0.6 * clampf(closeness / MAX, 0.0, 1.0)



func ball_a() -> float:
	var a: = Capture.modified_rate(100, 100, catch_rate, SAFARI_BALL, "", level) * catch_mult() * proximity()
	return maxf(a, 1.0)


func ball_chance() -> float:
	return Capture.catch_chance(ball_a())


func tick(dt: float) -> void :
	if over != "":
		return
	bait_t = maxf(bait_t - dt, 0.0)
	rock_t = maxf(rock_t - dt, 0.0)
	closeness = minf(closeness - leave_rate() * dt, MAX)
	_check_fled()


func bait() -> void :
	if over != "":
		return
	closeness = minf(closeness + BAIT_STEP, MAX)
	bait_t = BAIT_TIME
	rock_t = 0.0


func rock() -> void :
	if over != "":
		return
	closeness += ROCK_STEP
	rock_t = ROCK_TIME
	bait_t = 0.0
	_check_fled()


func _check_fled() -> void :
	if closeness <= maxf(flee_below, 0.0):
		closeness = maxf(closeness, 0.0)
		over = "fled"



func throw_ball() -> Dictionary:
	if over != "" or balls <= 0:
		return {"a": 0.0, "shakes": 0, "caught": false}
	balls -= 1
	var a: = ball_a()
	var s: = Capture.roll(a, rng)
	var caught: bool = s >= Capture.CHECKS
	if caught:
		over = "caught"
	elif balls <= 0:
		over = "out_of_balls"
	return {"a": a, "shakes": s, "caught": caught}




static func simulate(catch_rate_: int, level_: int, speed_: int, policy: Callable, dt: = 0.25, prof: = {}) -> Dictionary:
	var e = create(catch_rate_, level_, speed_, prof)
	var t: = 0.0
	var cds: = [0.0, 0.0, 0.0]
	while e.over == "" and t < 300.0:
		e.tick(dt)
		t += dt
		for i in 3:
			cds[i] = maxf(cds[i] - dt, 0.0)
		if e.over != "":
			continue
		var act: = String(policy.call(e))
		var idx: int = ["bait", "rock", "ball"].find(act)
		if idx < 0 or cds[idx] > 0.0:
			continue
		match act:
			"bait":
				e.bait()
			"rock":
				e.rock()
			"ball":
				e.throw_ball()
		var after: = cooldowns_after(act)
		for i in 3:
			cds[i] = maxf(cds[i], float(after[i]))
	return {"caught": e.over == "caught", "fled": e.over == "fled", "balls_used": BALLS - e.balls, "time": t}
