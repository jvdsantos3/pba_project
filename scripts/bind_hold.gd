extends Control



const CAPTURE: = 0.5
const RELEASE: = 0.8

const RETRACT: = 0.4
const TICK: = 2.0


const WRAP_POWER: = 35.0
const CLASH_WIN: = 1.5

const MAX_SQUEEZES: = 5
enum Grip{FREE, SLOWED, BLOCKED}





static func verdict(binder_dmg: float, foe_dmg: float) -> int:
	if binder_dmg <= 0.0:
		return Grip.FREE if foe_dmg > 0.0 else Grip.SLOWED
	if binder_dmg > foe_dmg * CLASH_WIN:
		return Grip.BLOCKED
	if foe_dmg > binder_dmg * CLASH_WIN:
		return Grip.FREE
	return Grip.SLOWED





const REACH_TELL: = 0.45
const REACH_TRAVEL: = 0.45
const REACH_STAGGER: = 0.08

const ONIX_CHAIN: = [Vector2(2, 32), Vector2(5, 38), Vector2(10, 44), Vector2(16, 47), 
	Vector2(22, 47), Vector2(28, 44), Vector2(32, 39), Vector2(29, 35), Vector2(24, 32), 
	Vector2(19, 27), Vector2(19, 22), Vector2(25, 17), Vector2(32, 15)]
const ROCK: = preload("res://assets/vfx/bind/onix_body.png")
const HEADS: = {
	"Onix": preload("res://assets/vfx/bind/onix_head.png"), 
	"Ekans": preload("res://assets/vfx/bind/ekans_head.png"), 
	"Arbok": preload("res://assets/vfx/bind/arbok_head.png"), 
}
const HURT_ONIX: = preload("res://assets/vfx/bind/onix_hurt.png")

const SHELL: = preload("res://assets/pokemon/shellder/pmd/Withdraw-Anim.png")
const SHELL_FRAME: = Vector2(25, 24)
const SHELL_SHUT: = 5

const VINES_PER_GRAB: = 2


const STRAND_STYLE: = {"Tentacool": "tentacle", "Tentacruel": "tentacle", "Omanyte": "tentacle", "Omastar": "tentacle", 
	"Lickitung": "tongue"}

const STRANDS: = {"Omanyte": 2, "Omastar": 4, "Lickitung": 1}
const STRAND_COL: = {"Tentacool": "#59a8c5", "Tentacruel": "#c65f6c", "Omanyte": "#e2cf93", "Omastar": "#e2cf93", 
	"Lickitung": "#ee8fb0"}

const SNAKE_COL: = {"Ekans": ["#8b5cb4", "#ad7dd0", "#d9bb65"], "Arbok": ["#7855a0", "#a27bc5", "#a18ab5"], 
	"Dratini": ["#6f93e8", "#a9c4f7", "#f3efe4"], "Dragonair": ["#5f86e0", "#9fbcf5", "#f3efe4"]}

const TONGUE_W: = 3.2


func strand_style() -> String:
	return String(STRAND_STYLE.get(user.species, "vine")) if is_instance_valid(user) else "vine"


func strand_count() -> int:
	return int(STRANDS.get(user.species, VINES_PER_GRAB)) if is_instance_valid(user) else VINES_PER_GRAB


const COIL_SHARE: = 0.6
var user: Node3D
var foe: Node3D
var move: Dictionary
var dir: Vector3
var age: = 0.0
var hold_time: = 0.0
var squeezes: = 0

var grip: int = Grip.BLOCKED

var _foe_cast_n: = 0

var _reach_d0: = 0.0


var _shot_settled: = false
var _cut: = false
var _frozen_t: = 0.0

var _anchor: = Vector3.ZERO
var _anchor_h: = 0.6
var released: = false
var release_time: = 0.0
var ranged: = false
var reaching: = false



var lead: Control = null
var followers: Array = []
var secondary: = false
var missed: = false

var _solo: = false
var _done: = false
var _positions: Array[Vector3] = []
var _modes: Array[int] = []
var _visible: Array[bool] = []
var _battle_started: = false
var _foe_tex: Texture2D
var _foe_size: = Vector2.ZERO
var _held_tex: Texture2D
var _held_size: = Vector2.ZERO
var _held_angle: = 0.0

var _upright: = 1.0

var _foe_frame: Array = []
var _foe_center: = Vector3.ZERO
var _user_size: = Vector2.ZERO
var _user_center: = Vector3.ZERO
var _pixel_m: = 0.05
var _head_tex: Texture2D
var _pincer_body: Texture2D
var _cropped_head: = false
var _rock_tex: Texture2D = ROCK
var _appearance_sampled: = false
var _appearance_sampling: = false
var _vertical_ppm: = 1.0

func setup(a: Node3D, b: Node3D, mv: Dictionary, direction: Vector3) -> void :
	user = a
	foe = b
	_appearance_sampled = DisplayServer.get_name() == "headless" or user.species != "Onix"
	move = mv.duplicate(true)
	move["_bind_tick"] = true
	dir = direction
	ranged = String(mv.kind) == "whip"
	_battle_started = user._battle().in_battle


	var joins_cast: bool = ranged and is_instance_valid(user.combat.binding) and user.combat.binding != self
	for actor in [user, foe]:
		_positions.append(actor.global_position)
		_modes.append(actor.mode)
		_visible.append(actor.sprite.visible)
		if not (actor == user and joins_cast):
			actor.combat.cancel_prepare()
		actor.combat.dash_t = 0.0
		actor.combat._lunge_t = 0.0
		actor.combat.cancel_knock()
		actor.velocity = Vector3.ZERO
		if actor == user and joins_cast:
			secondary = true
			user.combat.extra_bindings.append(self)
		else:
			actor.combat.binding = self
		actor.tree_exiting.connect(cancel, CONNECT_ONE_SHOT)
	_snapshot()

func setup_reach(a: Node3D, b: Node3D, mv: Dictionary, direction: Vector3, miss: Node, lead_hold: Control = null) -> void :
	user = a
	foe = b
	move = mv.duplicate(true)
	dir = direction
	ranged = true
	reaching = true
	missed = miss != null
	_foe_cast_n = b.combat.cast_n
	_reach_d0 = a.global_position.distance_to(b.global_position)
	if lead_hold != null:
		lead = lead_hold
		lead_hold.followers.append(self)
		return
	_positions.append(a.global_position)
	_modes.append(a.mode)
	_visible.append(a.sprite.visible)
	a.combat.binding = self
	a.tree_exiting.connect(cancel, CONNECT_ONE_SHOT)
	_battle_started = a._battle().in_battle


func _vines_3d() -> bool:
	return ranged and strand_style() == "vine"


func _ready() -> void :
	if _vines_3d():
		var v3: = preload("res://scripts/vfx_wrap_vines.gd").new()
		v3.hold = self
		get_node("/root/Vfx").root().add_child(v3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("bind_hold")

func _snapshot() -> void :
	_foe_image()
	_upright = 0.0 if grip == Grip.SLOWED else 1.0
	var snap: Dictionary

	_held_angle = 0.0
	if _held_size.x > _held_size.y * 1.15:
		var cam: = foe.get_viewport().get_camera_3d()
		var right: = cam.global_basis.x if cam != null else Vector3.RIGHT
		_held_angle = - PI * 0.5 if foe.facing.dot(right) >= 0.0 else PI * 0.5
	snap = _sprite_image(user)
	_user_size = snap.size
	_user_center = snap.center
	if user.species == "Pinsir":
		_pincer_body = _front_frame(user.sprite)
	elif not ranged and not HEADS.has(user.species):
		_head_tex = _crop(_front_frame(user.sprite), HEAD_CROP.get(user.species, HEAD_CROP.Dratini))
		_cropped_head = true

	var cast: float = float(user.get("cast_scale")) if user.get("cast_scale") != null else 1.0
	_pixel_m = float({"Onix": 0.059574468, "Ekans": 0.030769231, "Arbok": 0.05}.get(user.species, user.sprite.pixel_size / cast)) * cast




const HEAD_CROP: = {"Dratini": Rect2(0.16, 0.0, 0.7, 0.58), "Dragonair": Rect2(0.04, 0.0, 0.7, 0.48)}
static func _front_frame(spr: Sprite3D) -> Texture2D:
	var cell: = Vector2i(spr.texture.get_size()) / Vector2i(spr.hframes, spr.vframes)
	var image: = spr.texture.get_image().get_region(Rect2i(Vector2i.ZERO, cell))
	var used: = image.get_used_rect()
	return ImageTexture.create_from_image(image.get_region(used) if used.has_area() else image)

static func _crop(tex: Texture2D, share: Rect2) -> Texture2D:
	var image: = tex.get_image()
	var whole: = Vector2(image.get_size())
	var cut: = image.get_region(Rect2i(Vector2i(share.position * whole), Vector2i((share.size * whole).max(Vector2.ONE))))
	var used: = cut.get_used_rect()
	return ImageTexture.create_from_image(cut.get_region(used) if used.has_area() else cut)



func _foe_image() -> void :
	var snap: = _sprite_image(foe)
	_foe_tex = snap.tex
	_foe_size = snap.size
	_foe_center = snap.center
	_held_tex = _foe_tex
	_held_size = _foe_size
	_foe_frame = [foe.sprite.frame, foe.sprite.flip_h, foe.sprite.texture]
	if foe.species == "Onix":
		_held_tex = HURT_ONIX
		_held_size = Vector2(HURT_ONIX.get_size()) * foe.sprite.pixel_size

func _sprite_image(actor: Node3D) -> Dictionary:
	var spr: Sprite3D = actor.sprite
	var tex: Texture2D = spr.texture
	var cell: = Vector2i(tex.get_size()) / Vector2i(spr.hframes, spr.vframes)
	var source: = Rect2i(Vector2i(spr.frame % spr.hframes, spr.frame / spr.hframes) * cell, cell)
	var image: = tex.get_image().get_region(source)
	var used: = image.get_used_rect()
	var center_px: = Vector2(used.position) + Vector2(used.size) * 0.5 - Vector2(cell) * 0.5
	if spr.flip_h:
		image.flip_x()
		used = image.get_used_rect()
		center_px.x *= -1.0
	var cam: = actor.get_viewport().get_camera_3d()
	var right: = cam.global_basis.x if cam != null else Vector3.RIGHT
	var up: = cam.global_basis.y if cam != null and spr.billboard != BaseMaterial3D.BILLBOARD_FIXED_Y else Vector3.UP
	return {"tex": ImageTexture.create_from_image(image.get_region(used)), 
		"size": Vector2(used.size) * spr.pixel_size, 
		"center": spr.position + (right * (center_px.x + spr.offset.x) + up * ( - center_px.y + spr.offset.y)) * spr.pixel_size}

func _process(delta: float) -> void :
	if _done:
		return
	if lead != null:
		if not is_instance_valid(lead) or lead._done:
			_done = true
			queue_free()
		else:
			age = lead.age
		return
	_follow()
	if is_instance_valid(foe) and not released:
		_anchor = foe.global_position
		_anchor_h = foe.look_height()
	if not _valid():
		cancel()
		return
	if user._battle().pause_for_evolution:
		return
	var d: float = delta * user.combat.battle_speed()
	_jolt_t = maxf(_jolt_t - d, 0.0)
	if reaching:
		for h in [self] + followers:
			if is_instance_valid(h):
				h._meet_shots()
		if _frozen_t > 0.0:
			_frozen_t -= d
			queue_redraw()
			return
		age += d
		queue_redraw()
		if age >= REACH_TELL + REACH_TRAVEL + REACH_STAGGER * float(maxi(strand_count() - 1, 0)) or _meets_charge() or _cut:
			user.combat.binding = null
			for h in [self] + followers:
				if is_instance_valid(h):
					h._finish_reach()

			for h in [self] + followers:
				if not is_instance_valid(h):
					continue
				if is_instance_valid(h.foe) and is_instance_valid(h.foe.combat.binding) and h.foe.combat.binding.user == user:
					h._done = true
					h.queue_free()
				else:
					h._start_retract()
		return

	if ranged and not released and is_instance_valid(foe) and user.global_position.distance_to(foe.global_position) > float(move.range):
		release(false, true)
	if released:
		release_time += d
		if release_time >= (RETRACT if ranged else RELEASE):
			cancel()
			return
	elif not user.combat.in_impact() and not foe.combat.in_impact():
		age += d
		if age >= CAPTURE:
			hold_time += minf(d, age - CAPTURE)
			while not released and squeezes < MAX_SQUEEZES and hold_time + 1e-05 >= float(squeezes + 1) * TICK:
				squeezes += 1
				if grip == Grip.BLOCKED and ranged and _lift_t < 0.0:
					_start_lift(SLAM_UP, SLAM_DOWN, SLAM_H, _squeeze)
				else:
					_squeeze()
				if _done:
					return
	if _lift_t >= 0.0 and not _done:
		_advance_lift(d)
		if _done:
			return
	if age > 0.0 and not _appearance_sampled and not _appearance_sampling:
		_sample_appearance()

	_upright = move_toward(_upright, 0.0 if grip == Grip.SLOWED else 1.0, d / 0.25)
	if grip == Grip.SLOWED and is_instance_valid(foe) and _foe_frame != [foe.sprite.frame, foe.sprite.flip_h, foe.sprite.texture]:
		_foe_image()
	pose()
	queue_redraw()




const FOLLOW_STEP: = 0.5
func _follow() -> void :
	if reaching or released or grip != Grip.SLOWED or _positions.size() < 2\
	or not is_instance_valid(foe) or not is_instance_valid(user):
		return
	var step: Vector3 = foe.global_position - _positions[1]
	if step.length() > FOLLOW_STEP:
		return
	_positions[1] = foe.global_position
	if not ranged and not secondary:
		user.global_position += step
		_positions[0] = user.global_position


func _valid() -> bool:
	if not is_instance_valid(user) or not user.alive() or user.evolving:
		return false
	if released and ranged:
		return user.mode == _modes[0]
	if user.mode != _modes[0] or user.global_position.distance_to(_positions[0]) > 0.12:
		return false
	if user.combat.stagger_t > 0.0 or user.combat.stun_t > 0.0 or user.status in ["sleep", "freeze"]:
		return false
	if _battle_started and not user._battle().in_battle:
		return false
	if reaching:
		return true
	if released and (user.combat.prepare_t > 0.0 or foe.combat.prepare_t > 0.0 or user.dash_t > 0.0 or foe.dash_t > 0.0):
		return false
	if not is_instance_valid(foe) or not foe.alive() or foe.evolving or foe.mode != _modes[1]:
		return false
	if foe.global_position.distance_to(_positions[1]) > 0.12:
		return false
	return not ranged or user.global_position.distance_to(foe.global_position) <= float(move.range)

func pose() -> void :
	if _done or reaching or (released and ranged):
		return


	if is_instance_valid(user) and is_instance_valid(foe) and age > 0.0 and _appearance_sampled:
		user.sprite.visible = _visible[0] if ranged else false
		if not ranged:
			user.label.visible = false
		foe.sprite.visible = false


func clash_foe_move(actor: Node) -> Dictionary:
	if not is_instance_valid(actor) or _shot_settled:
		return {}
	var c = actor.combat
	if c.cast_n != _foe_cast_n and float(c.cast_move.get("power", 0.0)) > 0.0:
		return c.cast_move.duplicate(true)
	if c.prepare_t > 0.0 and float(c.prepare_move.get("power", 0.0)) > 0.0:
		return c.prepare_move.duplicate(true)
	return {}




func _meets_charge() -> bool:
	if missed or age < REACH_TELL or not is_instance_valid(foe) or not foe.alive() or clash_foe_move(foe).is_empty():
		return false
	var tip: = _reach_d0 * _smooth((age - REACH_TELL) / REACH_TRAVEL)
	return user.global_position.distance_to(foe.global_position) <= tip + foe.combat.body_radius()








const SHOT_LANE: = 0.9
func _meet_shots() -> void :
	if missed or _shot_settled or age < REACH_TELL or not is_instance_valid(foe) or not is_instance_valid(user):
		return
	var PC: = preload("res://scripts/projectile_clash.gd")
	var tip_d: = _reach_d0 * _smooth((age - REACH_TELL) / REACH_TRAVEL)
	var axis: = foe.global_position - user.global_position
	axis.y = 0.0
	axis = axis.normalized() if axis.length() > 0.01 else dir
	for p in get_tree().get_nodes_in_group("clash_shot"):
		if not is_instance_valid(p) or p.user != foe or not PC.eligible(p):
			continue
		var rel: Vector3 = p.global_position - user.global_position
		rel.y = 0.0
		var along: = rel.dot(axis)
		if along < 0.0 or along > tip_d + 0.3 or (rel - axis * along).length() > SHOT_LANE:
			continue
		_clash_shot(p)
		return


func _clash_shot(p: Node) -> void :
	var PC: = preload("res://scripts/projectile_clash.gd")
	var moves: Node = user._moves()
	var vfx: = get_node("/root/Vfx")
	_shot_settled = true
	p.clashing = true
	var shot: Dictionary = p.mv.duplicate(true)
	shot.erase("accuracy")
	var res: int = PC.verdict(moves.expected_damage(user, foe, moves.wrap35()), PC.shot_damage(moves, p.user, user, shot))
	if moves.type_effectiveness(shot, user) > 1.0:
		res = PC.B_WINS
	var h: float = maxf(user.look_height(), foe.look_height())
	var at: Vector3 = p.global_position
	var fx: Control = vfx.style_a_clash(at, h, strand_color(), preload("res://scripts/dex.gd").type_color(String(shot.get("type", "normal"))), user.ground_y())
	match res:
		PC.A_WINS:
			PC._blow(fx, vfx, at, h, 0.8, 2.4, 0.18, "INTERCEPTED!", Color(0.75, 0.9, 1.0))
			p.clash_end()
		PC.B_WINS:
			PC._blow(fx, vfx, at, h, 0.8, 2.4, 0.18, "SNAPPED!", Color(1.0, 0.8, 0.55))
			p.power_scale = PC.WINNER_KEEPS
			p.clashing = false
			missed = true
			_cut = true
		_:
			p.held = true
			_frozen_t = PC.LOCK
			if fx != null:
				fx.lock()
			await get_tree().create_timer(PC.LOCK).timeout
			if is_instance_valid(fx):
				PC._blow(fx, vfx, at, h, 1.0, 3.0, 0.28, "CLASH!", Color(1.0, 0.91, 0.63))
			if is_instance_valid(p):
				p.clash_end()
			missed = true
			_cut = true




func _start_retract() -> void :
	lead = null
	reaching = false
	released = true
	_solo = true
	release_time = 0.0
	_appearance_sampled = true
	if _positions.is_empty() and is_instance_valid(user):
		_positions.append(user.global_position)
		_modes.append(user.mode)
		_visible.append(user.sprite.visible)
		_battle_started = user._battle().in_battle




static func broke_free_fx(vfx: Node, foe: Node3D, col: = Color("ffe890")) -> void :
	if not is_instance_valid(foe):
		return
	var h: float = foe.look_height()
	vfx.popup(foe.head_pos(1.0), "BROKE FREE!", Color("ffe890"), 1.1, "status")
	vfx.burst(foe.global_position + Vector3.UP * h * 0.45, col, 14, 0.4, 3.2, 0.07 * maxf(h, 0.5))
	vfx.shake(0.03 * h, 0.18)



static func slip_fx(vfx: Node, foe: Node3D) -> void :
	if not is_instance_valid(foe):
		return
	var h: float = foe.look_height()
	vfx.popup(foe.head_pos(1.0), "TOO BIG!", Color("#c8d0d8"), 1.1, "status")
	vfx.burst(foe.global_position + Vector3.UP * h * 0.3, Color("#c8d0d8"), 8, 0.3, 2.2, 0.06 * maxf(h, 0.5))



func strand_color() -> Color:
	if STRAND_COL.has(user.species):
		return Color(String(STRAND_COL[user.species]))
	return Color("#5fd05a") if ranged else Color("#8b5cb4")



func _finish_reach() -> void :
	if not missed and is_instance_valid(foe) and foe.alive()\
	and foe.global_position.distance_to(user.global_position) <= float(move.range)\
	and (foe.global_position - user.global_position).normalized().dot(dir) > 0.8:
		var mv: Dictionary = move.duplicate(true)
		mv["_foe_move"] = clash_foe_move(foe)
		user._moves().hit(user, foe, mv, dir)



func _siblings() -> Array:
	var out: Array = []
	if not is_instance_valid(user):
		return out
	var b = user.combat.binding
	if is_instance_valid(b) and b != self and b.user == user:
		out.append(b)
	for h in user.combat.extra_bindings:
		if is_instance_valid(h) and h != self:
			out.append(h)
	return out



func _foe_gone() -> bool:
	return not is_instance_valid(foe) or not foe.alive() or foe.evolving or _positions.size() < 2\
	or foe.mode != _modes[1] or foe.global_position.distance_to(_positions[1]) > 0.12



const JOLT: = 0.22
var _jolt_t: = 0.0
func jolt() -> void :
	_jolt_t = JOLT




func _squeeze() -> void :
	if _done or released or not is_instance_valid(foe):
		return
	foe.take_damage(int(ceilf(float(foe.max_hp) / 16.0)), Vector3.ZERO, 0, 
		{"source": user, "move": String(move.id), "kind": "trap"})
	_squeeze_fx()
	if not _done and squeezes >= MAX_SQUEEZES:
		release()




const SLAM_UP: = 0.16
const SLAM_DOWN: = 0.08
const SLAM_H: = 0.35
var _lift_t: = -1.0
var _lift_up: = 0.0
var _lift_down: = 0.0
var _lift_h: = 0.0
var _lift_hit: = Callable()


func _start_lift(up: float, down: float, h: float, on_hit: Callable) -> void :
	_lift_t = 0.0
	_lift_up = up
	_lift_down = down
	_lift_h = h
	_lift_hit = on_hit


func _advance_lift(d: float) -> void :
	_lift_t += d
	if _lift_t >= _lift_up + _lift_down:
		_lift_t = -1.0
		var hit: = _lift_hit
		_lift_hit = Callable()
		if hit.is_valid():
			hit.call()



func lift_m() -> float:
	if _lift_t < 0.0 or not is_instance_valid(foe):
		return 0.0
	var h: float = _lift_h * foe.look_height()
	if _lift_t < _lift_up:
		return h * _smooth(_lift_t / _lift_up)
	var p: = clampf((_lift_t - _lift_up) / maxf(_lift_down, 0.001), 0.0, 1.0)
	return h * (1.0 - p * p)



func throw() -> bool:
	if released or _done or _lift_t >= 0.0 or not is_instance_valid(foe) or not is_instance_valid(user):
		return false
	var f: = foe

	var dmg: = int(ceilf(float(f.max_hp) / 16.0)) * maxi(squeezes_left(), 1)
	release(false)
	user._moves().grip_throw(user, f, dmg, strand_color())
	return true






const PINCER_CRUSH: = ["vice_grip"]
const PINCER_CRUSH_MULT: = 1.5
func power_squeeze(mv: Dictionary) -> void :
	if _done or released or not is_instance_valid(foe) or not is_instance_valid(user):
		return
	var m: = mv.duplicate(true)
	m["_bind_tick"] = true
	m["knockback"] = 0.0
	if String(m.get("id", "")) in PINCER_CRUSH:
		m["power"] = float(m.get("power", 0.0)) * PINCER_CRUSH_MULT
	user._moves().hit(user, foe, m, dir)
	_squeeze_fx(true)
	if PINCER_CRUSH.has(String(m.get("id", ""))):
		jolt()



func _squeeze_fx(strong: = false) -> void :
	if _done or not is_instance_valid(foe) or not is_instance_valid(user):
		return
	var h: float = foe.look_height()
	var to: = foe.global_position - user.global_position
	to.y = 0.0
	var vfx: = get_node("/root/Vfx")

	var slam: bool = strong or (grip == Grip.BLOCKED and ranged)
	vfx.style_a_impact(foe.global_position, h, to.normalized() if to.length() > 0.01 else dir, 0.9 if slam else 0.55, 10 if slam else 4, 
		Color(0, 0, 0, 0), false, Color(0, 0, 0, 0), true, -1.0, 0.0)
	vfx.shake((0.035 if slam else 0.015) * h, 0.14)
	jolt()


func squeezes_left() -> int:
	return maxi(0, MAX_SQUEEZES - squeezes)


func damaged(actor: Node) -> void :
	if _done or reaching or released:
		return
	if actor.hp <= 0:
		cancel()





func foe_hit(src: Node, mv: Dictionary) -> void :
	if _done or reaching or released or not is_instance_valid(src) or src != foe:
		return
	var verdict: int = user._moves().grip_clash(user, foe, mv)
	if verdict == Grip.FREE:


		var se: bool = float(mv.get("power", 0.0)) > 0.0 and user._moves().type_effectiveness(mv, user) > 1.0
		release(se, true)
	elif verdict == Grip.SLOWED:
		grip = Grip.SLOWED




func release(propagate: = true, broke: = false) -> void :
	if released or _done:
		return
	released = true
	_solo = not propagate
	if ranged and _visible.size() > 1 and is_instance_valid(foe) and is_instance_valid(foe.sprite):
		foe.sprite.visible = _visible[1]
		foe.refresh_label()
	if broke:
		broke_free_fx(get_node("/root/Vfx"), foe, strand_color())
	if propagate:
		for h in _siblings():
			h.release(false, broke)


	for actor in [user, foe]:
		if is_instance_valid(actor) and actor.combat.binding == self:
			actor.combat.binding = null
	if _solo and is_instance_valid(user):
		user.combat.extra_bindings.erase(self)
		if user.combat.binding == null:
			_promote_next()



func _promote_next() -> void :
	for h in user.combat.extra_bindings:
		if is_instance_valid(h) and not h._done and not h.released:
			user.combat.binding = h
			user.combat.extra_bindings.erase(h)
			h.secondary = false
			return




func cancel() -> void :
	if _done:
		return
	if ranged and not reaching and not released and is_instance_valid(user) and user.alive() and user.is_inside_tree():
		release( not _solo and not _foe_gone())
		return
	_end()


func _end() -> void :
	if _done:
		return


	var propagate: = not reaching and not _solo and not _foe_gone()
	var sibs: Array = _siblings() if propagate else []
	_done = true
	for f in followers:
		if is_instance_valid(f):
			f._done = true
			f.queue_free()
	for i in _visible.size():
		var actor = [user, foe][i]
		if is_instance_valid(actor):
			if actor.combat.binding == self:
				actor.combat.binding = null
			if is_instance_valid(actor.sprite):
				actor.sprite.visible = _visible[i]
			actor.refresh_label()
			if actor.tree_exiting.is_connected(cancel):
				actor.tree_exiting.disconnect(cancel)
	if is_instance_valid(user):
		user.combat.extra_bindings.erase(self)
		if not propagate and not reaching and user.combat.binding == null:
			_promote_next()
	for h in sibs:
		h.cancel()
	queue_free()

func _exit_tree() -> void :
	if not _done:
		_end()

func _smooth(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return p * p * (3.0 - 2.0 * p)

func _pic(tex: Texture2D, at: Vector2, size_px: Vector2, angle: = 0.0, flip: = false) -> void :
	draw_set_transform(at, angle, Vector2(-1 if flip else 1, 1))
	draw_texture_rect(tex, Rect2( - size_px * 0.5, size_px), false)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	var pulling: = released and ranged
	if cam == null or not is_instance_valid(user) or ( not is_instance_valid(foe) and not pulling):
		return
	var foe_at: Vector3 = foe.global_position if is_instance_valid(foe) else _anchor
	var foe_h: float = foe.look_height() if is_instance_valid(foe) else _anchor_h
	var feet: = cam.unproject_position(foe_at)
	var ppm: = feet.distance_to(cam.unproject_position(foe_at + cam.global_basis.y))
	_vertical_ppm = absf(cam.unproject_position(foe_at + Vector3.UP).y - feet.y)
	var from: = cam.unproject_position(user.global_position + Vector3.UP * user.look_height() * 0.4)
	if reaching:
		var end: = feet - Vector2(0, foe_h * ppm * 0.4)
		if not _vines_3d():
			_reach_vines(from, end, feet, ppm)
		return
	if pulling:


		if not _vines_3d():
			var u: = _smooth(release_time / RETRACT)
			if u < 1.0:
				_strand(from, (feet - Vector2(0, foe_h * ppm * 0.4)).lerp(from, u), ppm)
		return
	if age <= 0.0 or not _appearance_sampled:
		return
	var grip: = _smooth(age / CAPTURE) * (1.0 - _smooth(release_time / RELEASE))
	var pulse_age: = fposmod(hold_time, 1.0)
	var pulse: = sin(pulse_age / 0.38 * PI) if age >= CAPTURE and not released and pulse_age < 0.38 else 0.0
	if _jolt_t > 0.0:
		pulse = maxf(pulse, 1.4 * sin(_jolt_t / JOLT * PI))
	if user.species == "Shellder":
		_draw_clamp(cam, feet, ppm, from, grip, pulse)
		return
	if _pincer_body != null:
		_draw_pincer(cam, feet, ppm, grip, pulse)
		return
	var thick: float = (10.0 if user.species == "Onix" else 11.0) * _pixel_m * ppm
	var target_h: = _held_size.y * _vertical_ppm * 0.7
	if not ranged and user.species != "Onix":
		thick = minf(thick, target_h * COIL_SHARE * 1.25)
	if ranged:


		thick = target_h * COIL_SHARE
		if not _vines_3d():
			_strand(from, feet - Vector2(0, thick), ppm)
	var rx: = maxf(target_h * 0.36 + thick * 0.18, thick * 0.85 if user.species == "Onix" else 0.0) * (1.0 - 0.14 * pulse)
	var ry: = maxf(3.0, thick * 0.22) * (1.0 - 0.1 * pulse)
	var rise: = thick * 0.7 * (1.0 + 0.1 * pulse)
	var base: = feet - Vector2(0, thick * 0.38)
	var points: = PackedVector2Array()
	var front: Array[bool] = []
	var start: = cam.unproject_position(user.global_position + _user_center)
	var side: = -1.0 if from.x > feet.x else 1.0


	var lay: = (1.0 - _upright) if _held_angle != 0.0 and ranged else 0.0
	var body_c: = cam.unproject_position(foe.global_position + _foe_center)
	var coil_mid: = base - Vector2(0, rise * 0.5)
	var lift_v: = Vector2(0, lift_m() * _vertical_ppm)
	for i in 181:
		var q: = float(i) / 180.0
		var theta: = q * TAU
		var initial: = start + Vector2(side * sin(q * PI * 1.2) * _user_size.x * ppm * 0.32, 
			(0.5 - q) * _user_size.y * _vertical_ppm * 0.65)
		if user.species == "Onix":
			var leg: = q * float(ONIX_CHAIN.size() - 1)
			var idx: = mini(int(leg), ONIX_CHAIN.size() - 2)
			var source: Vector2 = ONIX_CHAIN[idx].lerp(ONIX_CHAIN[idx + 1], leg - idx)
			initial = start + Vector2(side * (source.x / 62.0 - 0.5) * _user_size.x * ppm, 
				(source.y / 51.0 - 0.5) * _user_size.y * _vertical_ppm)
		if ranged:
			initial = feet - Vector2(0, target_h * 0.5)
		var coil: = base + Vector2(cos(theta) * rx, - q * rise + sin(theta) * ry)
		if lay > 0.0:
			coil = coil.lerp(body_c + (coil - coil_mid).rotated(PI * 0.5), lay)
		points.append(initial.lerp(coil, grip) - lift_v)
		front.append(grip > 0.15 and sin(theta) >= 0.0)
	_body(points, front, false, thick, ppm, grip, base, rx, rise)


	var lip: = base.y - rise * 0.25 + ry - thick * 0.5 * (_vertical_ppm / ppm)
	var center: = body_c.lerp(Vector2(feet.x, lip).lerp(body_c, lay), grip)
	center -= lift_v
	if pulse_age < 0.22 and age >= CAPTURE and not released:
		center.x += sin(pulse_age * 110.0) * sin(pulse_age / 0.22 * PI) * maxf(1.5, ppm * 0.05)
	_pic(_held_tex if grip > 0.05 else _foe_tex, center, _foe_size.lerp(_held_size, grip) * Vector2(ppm, _vertical_ppm), _held_angle * grip * _upright)
	_body(points, front, true, thick, ppm, grip, base, rx, rise)
	if not released:

		var over: float = foe.look_height() if ranged else user.look_height()
		var top: = minf(center.y - _foe_size.x * ppm * 0.4, base.y - rise - over * ppm * 0.65)
		_draw_squeezes(feet, top)



func _draw_clamp(cam: Camera3D, feet: Vector2, ppm: float, from: Vector2, grip: float, pulse: float) -> void :
	var centre: = cam.unproject_position(foe.global_position + _foe_center)
	_pic(_foe_tex, centre, _foe_size * Vector2(ppm, _vertical_ppm))
	var side: = -1.0 if from.x > feet.x else 1.0
	var px_m: = float(user.sprite.pixel_size)
	var size: = SHELL_FRAME * px_m * Vector2(ppm, _vertical_ppm) * 1.15 * (1.0 - 0.1 * pulse)
	var hung: = centre + Vector2(side * _foe_size.x * ppm * 0.34, - _foe_size.y * _vertical_ppm * 0.08)
	var at: = from.lerp(hung, grip)
	if pulse > 0.0:
		at.x += sin(hold_time * 90.0) * 2.0 * pulse
	draw_set_transform(at, 0.0, Vector2( - side, 1.0))
	draw_texture_rect_region(SHELL, Rect2( - size * 0.5, size), Rect2(Vector2(SHELL_SHUT * SHELL_FRAME.x, 0), SHELL_FRAME))
	draw_set_transform(Vector2.ZERO)
	if not released:
		var top: = minf(centre.y - _foe_size.y * _vertical_ppm * 0.6, at.y - size.y * 0.6)
		_draw_squeezes(feet, top)





const PINCER_HORN_H: = 0.42
const PINCER_HORN_W: = 0.4
const PINCER_GAP: = Vector2(0.5, 0.12)
func _draw_pincer(cam: Camera3D, feet: Vector2, ppm: float, grip: float, pulse: float) -> void :
	var px: = Vector2(ppm, _vertical_ppm) * _pixel_m
	var body_size: = Vector2(_pincer_body.get_size()) * px
	var own_feet: = cam.unproject_position(user.global_position)
	var top_left: = own_feet.lerp(feet, grip) - Vector2(body_size.x * 0.5, body_size.y)
	draw_texture_rect(_pincer_body, Rect2(top_left, body_size), false)
	var lift_v: = Vector2(0, lift_m() * _vertical_ppm)
	var foe_px: = _foe_size * Vector2(ppm, _vertical_ppm)
	var gap: = top_left + body_size * PINCER_GAP - Vector2(0, foe_px.y * 0.3)
	var body_c: = cam.unproject_position(foe.global_position + _foe_center)
	var center: = body_c.lerp(gap, grip) - lift_v
	if pulse > 0.0:
		center.x += sin(hold_time * 90.0) * 1.5 * pulse
	_pic(_foe_tex, center, foe_px)

	var src: = Vector2(_pincer_body.get_size())
	var horn_src: = Vector2(src.x * PINCER_HORN_W, src.y * PINCER_HORN_H)
	var horn: = Vector2(body_size.x * PINCER_HORN_W, body_size.y * PINCER_HORN_H)
	var bite: = body_size.x * (0.02 + 0.07 * clampf(pulse, 0.0, 1.4)) * grip
	draw_texture_rect_region(_pincer_body, Rect2(top_left + Vector2(bite, 0), horn), Rect2(Vector2.ZERO, horn_src))
	draw_texture_rect_region(_pincer_body, Rect2(top_left + Vector2(body_size.x - horn.x - bite, 0), horn), 
		Rect2(Vector2(src.x - horn_src.x, 0), horn_src))
	if not released:

		var tag: = cam.unproject_position(foe.global_position + Vector3.UP * (foe.look_height() + 0.4)).y
		_draw_squeezes(feet, minf(center.y - foe_px.y * 0.6, tag - 34.0))



func _draw_squeezes(feet: Vector2, top: float) -> void :
	var bar: = Rect2(feet.x - 28, top - 13, 56, 5)
	var lit: = Color("#9fd8ff") if grip == Grip.SLOWED else Color("#edd6a2")
	draw_rect(bar.grow(1), Color("#182d24"))
	var gap: = 1.0
	var w: = (bar.size.x - gap * float(MAX_SQUEEZES - 1)) / float(MAX_SQUEEZES)
	for i in MAX_SQUEEZES:
		var seg: = Rect2(bar.position + Vector2(float(i) * (w + gap), 0.0), Vector2(w, bar.size.y))
		draw_rect(seg, lit if i < squeezes_left() else Color("#526757"))


func _body(points: PackedVector2Array, fronts: Array[bool], front: bool, thick: float, ppm: float, 
		grip: float, base: Vector2, rx: float, rise: float) -> void :
	if not ranged and user.species == "Onix":
		var distance: = 999.0
		for i in points.size():
			if i > 0:
				distance += points[i].distance_to(points[i - 1])
			if distance < thick * 0.82 and i != points.size() - 1:
				continue
			distance = 0.0
			if fronts[i] == front:
				_pic(_rock_tex, points[i], Vector2(ROCK.get_size()) * _pixel_m * Vector2(ppm, _vertical_ppm), sin(float(i) / 180 * TAU) * 0.2)
	else:
		var path: = PackedVector2Array()
		for i in points.size():
			if fronts[i] == front:
				path.append(points[i])
			elif path.size() > 0:
				_tube(path, thick, front, false, false)
				path = PackedVector2Array()
		_tube(path, thick, front, false, false)
	if front == _cropped_head and not ranged and (HEADS.has(user.species) or _head_tex != null):
		var head: Texture2D = _head_tex if _head_tex != null else HEADS[user.species]
		var size_px: = Vector2(head.get_size()) * _pixel_m * Vector2(ppm, _vertical_ppm)
		if user.species != "Onix":
			size_px *= clampf(thick / (11.0 * _pixel_m * ppm), 0.55, 1.0)
		var hold_at: = Vector2(base.x + rx + size_px.x * 0.5 - thick * 0.1, base.y - rise - size_px.y * 0.45)
		if _cropped_head:
			hold_at = Vector2(base.x + rx * 0.7, base.y - rise - size_px.y * 0.3)
		elif user.species != "Onix":
			hold_at = Vector2(base.x + size_px.x * 0.12, base.y - rise - size_px.y * 0.32)
		var side: = -1.0 if cam_side() else 1.0
		var start: = get_viewport().get_camera_3d().unproject_position(user.global_position + _user_center)
		var initial: = points[-1] - Vector2(0, size_px.y * 0.3)
		if user.species == "Onix":
			initial = start + Vector2(side * (48.0 / 62.0 - 0.5) * _user_size.x * ppm, 
				(14.0 / 51.0 - 0.5) * _user_size.y * _vertical_ppm)
		var at: = initial.lerp(hold_at, grip)
		_pic(head, at, size_px, 0.16 * grip, true if grip > 0.5 else side < 0.0)


func _tube(path: PackedVector2Array, thick: float, front: bool, tip_leaf: = false, leaves: = true) -> void :
	if path.size() < 2:
		return
	var style: = strand_style() if ranged else ""
	var vine: bool = style == "vine"
	var tongue: bool = style == "tongue"
	var snake: Array = SNAKE_COL.get(user.species, SNAKE_COL.Ekans)
	var col: = Color("#3fae3f") if vine else (strand_color() if ranged else Color(String(snake[0])))
	var outline: = Color("#123d18") if vine else (col.darkened(0.6) if tongue else Color("#2a203a"))
	draw_polyline(path, outline, maxf(2.0, thick), true)
	if tongue and tip_leaf and path.size() >= 2:

		draw_circle(path[-1], thick * 0.62, outline)
		draw_circle(path[-1], thick * 0.48, col)
	draw_polyline(path, col, maxf(1.5, thick * 0.76), true)
	var highlight: = PackedVector2Array()
	for p in path:
		highlight.append(p - Vector2(0, thick * 0.18))
	var light: = Color("#8de06a") if vine else col.lightened(0.25) if ranged else Color(String(snake[1]))
	draw_polyline(highlight, light, maxf(1.0, thick * 0.28), true)
	if front:
		if not ranged:
			var belly: = PackedVector2Array()
			for p in path:
				belly.append(p + Vector2(0, thick * 0.2))
			draw_polyline(belly, Color(String(snake[2])), maxf(1.0, thick * 0.25), true)
		elif not tongue:
			for i in range(4, path.size(), 12):
				draw_circle(path[i] + Vector2(0, thick * 0.2), maxf(1.0, thick * 0.12), Color("#d9bb65") if not vine else Color("#86b758"))
	if vine:
		_vine_leaves(path, thick, tip_leaf, leaves)



func _vine_px(ppm: float) -> float:
	return maxf(2.0, ppm * 0.085 * 1.25 * clampf(user.look_height() / 1.4, 0.4, 1.0))



func _strand_px(ppm: float) -> float:
	return _vine_px(ppm) * (TONGUE_W if strand_style() == "tongue" else 1.0)





func _side_origin(i: int, from: Vector2, to: Vector2, ppm: float) -> Vector2:
	if strand_count() == 1:
		return from
	var w: = clampf(1.0 - absf(to.x - from.x) / maxf(user.look_height() * ppm * 1.2, 1.0), 0.0, 1.0)
	var r: float = user.body_radius() * ppm * 1.1 * (1.0 + 0.45 * float(i / 2))
	return from + Vector2((-1.0 if i % 2 == 0 else 1.0) * r * w, float(i / 2) * ppm * 0.06)


func _reach_vines(from: Vector2, end: Vector2, feet: Vector2, ppm: float) -> void :
	var tips: = strand_count()
	var uh: float = user.look_height() * ppm
	var side: = -1.0 if from.x > end.x else 1.0

	if age > REACH_TELL * 0.35 and age < REACH_TELL + REACH_TRAVEL:
		var a: = clampf((age - REACH_TELL * 0.35) / (REACH_TELL * 0.3), 0.0, 1.0)
		var ufeet: = get_viewport().get_camera_3d().unproject_position(user.global_position)
		draw_dashed_line(ufeet, feet, Color(1.0, 0.92, 0.47, 0.5 * a), 2.0, 7.0)
	for i in tips:
		var t: = age - REACH_STAGGER * float(i)
		if t < 0.0:
			continue
		var o: = _side_origin(i, from, end, ppm)
		var top: = o + Vector2((-1.0 if i % 2 == 0 else 1.0) * uh * 0.18 if absf(o.x - from.x) > 1.0 else side * (uh * 0.28 + float(i) * uh * 0.22), - uh * (0.75 + 0.08 * float(i)))
		var to: = end + Vector2(0.0, float(i) * 2.0)
		var rise_ctl: = o + Vector2(side * uh * 0.1, - uh * 0.5)
		var tip: Vector2
		var ctl: Vector2
		if t < REACH_TELL:

			var q: = _smooth(t / (REACH_TELL * 0.45))
			var sway: = sin(age * 12.0 + float(i) * 2.0) * uh * 0.07 * q
			tip = o.lerp(top, q) + Vector2(sway, 0.0)
			ctl = rise_ctl
		else:


			var u: = _smooth((t - REACH_TELL) / REACH_TRAVEL)
			var sway0: = Vector2(sin((REACH_TELL + REACH_STAGGER * float(i)) * 12.0 + float(i) * 2.0) * uh * 0.07, 0.0) * (1.0 - u)
			var arch: = Vector2((top.x + to.x) * 0.5, minf(top.y, to.y) - uh * 0.45)
			tip = top * (1.0 - u) * (1.0 - u) + arch * 2.0 * (1.0 - u) * u + to * u * u + sway0
			ctl = rise_ctl.lerp(Vector2((o.x + tip.x) * 0.5, minf(o.y, tip.y) - uh * 0.3), u)
		var path: = PackedVector2Array()
		for j in 25:
			var p: = float(j) / 24.0
			path.append(o * (1.0 - p) * (1.0 - p) + ctl * 2.0 * (1.0 - p) * p + tip * p * p)
		_tube(path, _strand_px(ppm), false, true)



func _vine_leaves(path: PackedVector2Array, thick: float, tip_leaf: bool, leaves: = true) -> void :
	var n: = path.size()
	for i in range(3, n - 2, 4):
		var a: = (path[i + 1] - path[i - 1]).angle()
		var w: = thick * (1.0 - 0.55 * float(i) / float(n))
		draw_line(path[i] + Vector2.from_angle(a + PI * 0.5) * w * 0.4, path[i] + Vector2.from_angle(a - PI * 0.5) * w * 0.4, Color("#2a4a1c"), maxf(1.0, thick * 0.12))
		if leaves and i % 8 == 3:
			for sg in [-1.0, 1.0]:
				var c: Vector2 = path[i] + Vector2.from_angle(a + sg * 0.9) * w * 0.55
				_leaf(c, a + sg * 0.9, w * 0.95, w * 0.42, Color("#123d18"))
				_leaf(c, a + sg * 0.9, w * 0.78, w * 0.3, Color("#5fd05a"))
	if tip_leaf and n >= 3:
		var at: = path[n - 1]
		var ang: = (at - path[n - 3]).angle()
		_leaf(at + Vector2.from_angle(ang) * thick * 0.9, ang, thick * 2.0, thick * 0.8, Color("#123d18"))
		_leaf(at + Vector2.from_angle(ang) * thick * 0.9, ang, thick * 1.7, thick * 0.6, Color("#78d65f"))


func _leaf(c: Vector2, rot: float, rx: float, ry: float, col: Color) -> void :
	var poly: = PackedVector2Array()
	for k in 12:
		var th: = TAU * float(k) / 12.0
		poly.append(c + Vector2(cos(th) * rx, sin(th) * ry).rotated(rot))
	draw_colored_polygon(poly, col)


func _strand(from: Vector2, to: Vector2, ppm: float) -> void :
	var tips: = strand_count()
	for i in tips:
		var o: = _side_origin(i, from, to, ppm)
		var path: = PackedVector2Array()
		for j in 25:
			var p: = float(j) / 24.0
			var end: = to + Vector2(0, float(i % 2) * ppm * 0.1)
			path.append(o.lerp(end, p) + Vector2(0, sin(p * PI) * ppm * (0.18 + float(i) * 0.05)))
		_tube(path, _strand_px(ppm), false, true)


func cam_side() -> bool:
	var cam: = get_viewport().get_camera_3d()
	return cam.unproject_position(user.global_position).x > cam.unproject_position(foe.global_position).x





func _sample_appearance() -> void :
	_appearance_sampling = true


	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if _done or not is_instance_valid(user):
		return
	_appearance_sampled = true
	var cam: = get_viewport().get_camera_3d()
	if user.species != "Onix" or cam == null or DisplayServer.get_name() == "headless":
		return
	var spr: Sprite3D = user.sprite
	var image: = spr.texture.get_image()
	var cell: = Vector2i(image.get_size()) / Vector2i(spr.hframes, spr.vframes)
	image = image.get_region(Rect2i(Vector2i(spr.frame % spr.hframes, spr.frame / spr.hframes) * cell, cell))
	var screen: = get_viewport().get_texture().get_image()
	if screen == null or screen.is_empty():
		return


	var to_pixels: = get_viewport().get_stretch_transform()
	var samples: = {}
	for y in image.get_height():
		for x in image.get_width():
			var raw: = image.get_pixel(x, y)
			if raw.a < 0.95:
				continue
			var sx: = (float(x) + 0.5 - cell.x * 0.5 + spr.offset.x) * spr.pixel_size * spr.scale.x
			if spr.flip_h:
				sx *= -1.0
			var sy: = (cell.y * 0.5 - float(y) - 0.5 + spr.offset.y) * spr.pixel_size * spr.scale.y
			var at: = Vector2i(to_pixels * cam.unproject_position(spr.global_position + cam.global_basis.x * sx + (Vector3.UP if spr.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y else cam.global_basis.y) * sy))
			if not Rect2i(Vector2i.ZERO, screen.get_size()).has_point(at):
				continue
			var key: = raw.to_rgba32()
			if not samples.has(key):
				samples[key] = [[], [], []]
			var colour: = screen.get_pixelv(at)
			for c in 3:
				samples[key][c].append(colour[c])
	var palette: = {}
	for key in samples:
		var colour: = Color.WHITE
		for c in 3:
			var channel: Array = samples[key][c]
			channel.sort()
			colour[c] = float(channel[channel.size() / 2])
		palette[key] = colour
	_head_tex = _match_palette(HEADS.Onix, palette)
	_rock_tex = _match_palette(ROCK, palette)

func _match_palette(tex: Texture2D, palette: Dictionary) -> Texture2D:
	var image: = tex.get_image()
	for y in image.get_height():
		for x in image.get_width():
			var raw: = image.get_pixel(x, y)
			if raw.a > 0.95 and palette.has(raw.to_rgba32()):
				image.set_pixel(x, y, palette[raw.to_rgba32()])
	return ImageTexture.create_from_image(image)
