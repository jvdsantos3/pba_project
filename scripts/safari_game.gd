extends RefCounted








const Safari: = preload("res://scripts/stats/safari.gd")

const FEE: = 500
const STEPS: = 500
const BALLS: = 30
const STEP_M: = 2.0
const ZONE: = "safari_zone"
const ZONE_SCENE: = "res://scenes/world/overworld.tscn"
const HALL: = "res://scenes/interiors/fuchsia_interiors.tscn"
const HALL_SPAWN: = "fc_safari_back_in"

static var _last: = Vector3.INF
static var _acc: = 0.0
static var _ending: = false


static func active() -> bool:
	return bool(Game.flags.get("safari_active", false))


static func steps_left() -> int:
	return int(Game.flags.get("safari_steps", STEPS))


static func balls_left() -> int:
	return int(Game.flags.get("safari_balls", BALLS))



static func hud_text() -> String:
	if not active():
		return ""
	return "STEPS %d   BALLS ×%d" % [steps_left(), balls_left()]



static func start() -> void :
	Game.flags["safari_active"] = true
	Game.flags["safari_steps"] = STEPS
	Game.flags["safari_balls"] = BALLS
	Game.flags["safari_in_zone"] = false
	_acc = 0.0
	_last = Vector3.INF
	_ending = false



static func clear() -> void :
	Game.flags["safari_active"] = false
	Game.flags.erase("safari_steps")
	Game.flags.erase("safari_balls")
	Game.flags["safari_in_zone"] = false
	_last = Vector3.INF
	_acc = 0.0



static func tick(_delta: float) -> void :
	if not active() or _ending:
		_last = Vector3.INF
		return
	var p: = Dialogue.player()
	if p == null or Game.event_zone(p) != ZONE:
		_last = Vector3.INF
		return
	Game.flags["safari_in_zone"] = true
	if Game.is_busy():
		_last = Vector3.INF
		return
	var here: = Vector3(p.global_position.x, 0.0, p.global_position.z)
	if _last != Vector3.INF:
		var d: = here.distance_to(_last)
		if d < 4.0:
			_acc += d / STEP_M
	_last = here
	var whole: = int(_acc)
	if whole > 0:
		_acc -= whole
		Game.flags["safari_steps"] = maxi(steps_left() - whole, 0)
		if steps_left() <= 0:
			end("steps")



static func end(reason: String) -> void :
	if _ending or not active():
		return
	_ending = true
	var lines: Array = ["PA: Ding-dong!\nTime's up!", "Your SAFARI GAME is over!"] if reason == "steps"\
	else ["PA: Ding-dong!\nYou are out of SAFARI BALLS!", "Your SAFARI GAME is over!"]
	clear()

	var p: = Dialogue.player()
	if p != null:
		p.controls_enabled = false
		p.velocity = Vector3.ZERO
	Game.cutscene = true
	var h: = Game.get_hud()
	if h != null:
		h.open_dialog("", lines)
		await h.dialog_closed
	Game.cutscene = false
	await Transitions.go_to(HALL, HALL_SPAWN)
	_ending = false
