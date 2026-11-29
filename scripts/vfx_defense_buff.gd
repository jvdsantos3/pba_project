extends Control

const Dex: = preload("res://scripts/dex.gd")
const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const CONFIG: = {
	"focus_energy": {"fx": "focus_energy", "size": 1.2, "ahead": 0.0}, 
	"charge": {"fx": "charge_up", "size": 1.2, "ahead": 0.0}, 
	"growth": {"fx": "growth_bloom", "size": 0.3, "ahead": 0.0}, 
	"agility": {"fx": "confidence", "size": 1.05, "ahead": 0.0}, 
	"meditate": {"fx": "psych_up", "size": 0.68, "ahead": 0.0}, 
	"curse": {"fx": "curse", "size": 1.2, "ahead": 0.0}, 
	"helping_hand": {"fx": "helping_hand", "size": 1.5, "ahead": 0.0}, 
	"splash": {"fx": "water_spout_splash", "size": 1.0, "ahead": 0.0}, 
	"water_sport": {"fx": "water_sport", "size": 1.5, "ahead": 0.0}, 
	"mud_sport": {"fx": "mud_shot_ball_small", "size": 1.5, "ahead": 0.0}, 
	"harden": {"fx": "harden_rse", "size": 1.2, "ahead": 0.0}, 
	"defense_curl": {"fx": "defense_curl", "size": 1.2, "ahead": 0.0}, 
	"withdraw": {"fx": "withdraw", "size": 1.2, "ahead": 0.22}, 
	"light_screen": {"fx": "screen_yellow", "size": 1.15, "ahead": 0.6}, 
	"reflect": {"fx": "screen_yellow", "size": 1.15, "ahead": 0.6}, 
	"safeguard": {"fx": "screen_yellow", "size": 1.15, "ahead": 0.6}, 
}
var body: Node3D
var move_id: = "harden"
var age: = 0.0
var _entry: Dictionary
var _texture: Texture2D
var _duration: = 0.0
var _water_origin: = Vector3.ZERO
var _water_radius: = 0.0

var _light: = -1
var _popped: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("defense_buff_fx")
	_entry = PmdFx.entry(CONFIG[move_id].fx)
	_texture = load("res://assets/vfx/pmd/%s.png" % CONFIG[move_id].fx)
	_duration = 0.42 if move_id == "withdraw" else float(_entry.frames) / float(_entry.fps)
	if move_id in ["water_sport", "mud_sport"]:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_duration = 1.1
		_water_origin = body.global_position
		_water_radius = float(Dex.move(move_id).radius)
	if move_id == "focus_energy":
		_duration = 1.0
	if move_id == "charge":
		_duration = 1.25
		_light = Vfx.cast_light(body, {"energy": 1.7, "range": 4.0, 
			"attack": 0.5, "hold": 0.0, "decay": 0.16, "flicker": true, 
			"pulse_hz": 5.0, "offset": Vector3.UP * body.look_height() * 0.5})


func _process(delta: float) -> void :
	if not is_instance_valid(body) or not body.alive():
		queue_free()
		return
	age += delta * (1.0 if move_id in ["water_sport", "mud_sport"] else body.combat.battle_speed())
	if move_id == "charge" and not _popped and age >= _duration * 0.82:
		_popped = true
		Vfx.cast_light(body, {"energy": 2.6, "range": 5.0, "attack": 0.0, 
			"hold": 0.02, "decay": 0.16, "color": Color("fff6a8"), 
			"offset": Vector3.UP * body.look_height() * 0.5})
	if age >= _duration:
		queue_free()
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(body) or _texture == null or cam.is_position_behind(body.global_position):
		return
	var cfg: Dictionary = CONFIG[move_id]
	var at: = cam.unproject_position(Vfx._status_move_anchor(body, 0.53, float(cfg.ahead)))
	var feet: Vector3 = body.sprite.global_position
	var hp: = absf(cam.unproject_position(feet + Vector3.UP * body.look_height()).y - cam.unproject_position(feet).y)
	if move_id in ["water_sport", "mud_sport"]:
		_draw_water(cam, hp)
		return
	if move_id in ["agility", "meditate", "growth"]:
		at.y -= hp * (0.42 if move_id != "growth" else 0.3)
	if move_id == "splash":
		at.y += hp * 0.48
	var frame: = mini(int(_entry.frames) - 1, int(age * (5.0 if move_id == "focus_energy" else float(_entry.fps))))
	var alpha: = clampf((_duration - age) / 0.065, 0.0, 1.0)
	if move_id == "withdraw":
		alpha = clampf(age / 0.035, 0.0, 1.0) * clampf((_duration - age) / 0.13, 0.0, 1.0)
	var size: = Vector2(float(_entry.frame[0]), float(_entry.frame[1]))
	var centre: = size * 0.5 + PmdFx.content_offset(_entry, 0, int(_entry.frames) - 1)
	var scale_px: = hp * float(cfg.size) / size.y
	if move_id == "growth":
		var feet_px: = cam.unproject_position(feet)
		var flower_alpha: = clampf(age / 0.045, 0, 1) * clampf((_duration - age) / 0.085, 0, 1)
		for i in range(3):
			var flower: = feet_px + Vector2((i - 1) * hp * 0.31, - hp * (0.82 + 0.15 * sin(i * 1.7) + 0.22 * clampf(age / 0.44, 0, 1)))
			draw_texture_rect_region(_texture, Rect2(flower - centre * scale_px, size * scale_px), Rect2(Vector2(((frame + i * 2) % int(_entry.frames)) * size.x, 0), size), Color(1, 1, 1, flower_alpha))
		return
	if move_id == "charge":
		_draw_gather(at, hp, size, centre)
		return
	draw_texture_rect_region(_texture, Rect2(at - centre * scale_px, size * scale_px), 
		Rect2(Vector2(frame * size.x, 0), size), Color(1, 1, 1, alpha))


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _arc_stroke(pts: PackedVector2Array, hp: float, a: float, w: = 1.0) -> void :
	draw_polyline(pts, Color(1.0, 0.68, 0.08, a * 0.35), maxf(4.0, hp * 0.09 * w), true)
	draw_polyline(pts, Color("ffe94a", a), maxf(2.0, hp * 0.045 * w), true)
	draw_polyline(pts, Color(1, 1, 1, a), maxf(1.0, hp * 0.018 * w), true)





func _draw_gather(at: Vector2, hp: float, size: Vector2, centre: Vector2) -> void :
	var g: = clampf(age / 0.7, 0.0, 1.0)
	var a: = 1.0 if age < 1.0 else clampf((_duration - age) / 0.25, 0.0, 1.0)
	for i in 16:
		var q: = fposmod(age * 2.4 + i * 0.0625, 1.0)
		var an: = i * 0.62 + age * 3.0
		var d: = hp * (2.1 - 1.8 * q)
		var p1: = at + Vector2(cos(an) * d, sin(an) * d * 0.75)
		var p2: = at + Vector2(cos(an) * (d + hp * 0.25), sin(an) * (d + hp * 0.25) * 0.75)
		draw_line(p2, p1, Color("ffe94a", q * a), maxf(1.5, hp * 0.045))
		draw_circle(p1, maxf(1.5, hp * 0.05), Color(1, 1, 1, q * a))
	draw_circle(at, hp * (0.35 + 0.35 * g), Color(1.0, 0.9, 0.24, 0.28 * a))
	var ph: = floorf(age / 0.055)
	for k in 6:
		var an: = k * 1.05 + ph * 2.3
		var r0: = hp * (0.52 + 0.14 * _rnd(ph + k))
		var a0: = Vector2(cos(an) * r0, sin(an) * r0 * 1.15)
		var a1: = Vector2(cos(an + 0.7) * r0, sin(an + 0.7) * r0 * 1.15)
		var pts: = PackedVector2Array([at + a0])
		for j in 1:
			var m: = (a0 + a1) * 0.5 + Vector2(_rnd(ph * 5.0 + k + j) - 0.5, _rnd(ph * 7.0 + k) - 0.5) * hp * 0.16
			pts.append(at + m)
		pts.append(at + a1)
		_arc_stroke(pts, hp, a * (0.5 + 0.5 * g))
	var t0: = 0.7 * 0.55
	if age >= t0:
		var f: = int((age - t0) * float(_entry.fps))
		if f < int(_entry.frames):
			var sc: = hp * 2.1 / size.y
			draw_texture_rect_region(_texture, Rect2(at - centre * sc, size * sc), 
				Rect2(Vector2(f * size.x, 0), size), Color(1, 1, 1, 0.95 * a))


func _exit_tree() -> void :
	if _light >= 0:
		Vfx.release_light(_light, 0.0)
		_light = -1



func _draw_water(cam: Camera3D, hp: float) -> void :
	if age < 0.8:
		var caster: = cam.unproject_position(Vfx._status_move_anchor(body, 0.45, 0.0))
		_water_stamp(caster, hp * 1.5, age, clampf((0.8 - age) / 0.18, 0, 1))
	var fade: = clampf((1.1 - age) / 0.3, 0, 1)
	for i in range(20):
		var angle: = TAU * i / 20.0
		var reach: = 0.55 + 0.45 * float(i % 4) / 3.0
		var flight: = 0.45 + 0.3 * float(i % 4) / 3.0
		var progress: = clampf(age / flight, 0, 1)
		var at: = _water_origin + Vector3(cos(angle), 0, sin(angle)) * _water_radius * reach * progress
		var h: float = body.look_height()
		at.y += h * (0.1 + 0.35 * (1.0 - progress) + (0.9 + 0.6 * float(i % 4) / 3.0) * 4.0 * progress * (1.0 - progress))
		if cam.is_position_behind(at):
			continue
		_water_stamp(cam.unproject_position(at), hp * 0.4, age + i * 0.03, fade)


func _water_stamp(at: Vector2, height: float, phase: float, alpha: float) -> void :
	var frame: = int(phase * float(_entry.fps)) % int(_entry.frames)
	var size: = Vector2(float(_entry.frame[0]), float(_entry.frame[1]))
	var rect: = Rect2(at - Vector2.ONE * height * 0.5, Vector2.ONE * height)
	draw_texture_rect_region(_texture, rect, Rect2(Vector2(frame * size.x, 0), size), Color(1, 1, 1, alpha))
