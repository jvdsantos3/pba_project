extends Control








const OAK_PORTRAIT: = "res://assets/ui/portraits/oak.png"
const OAK_SIZE: = Vector2(479, 640)

const OAK_POS: = Vector2(640 - 240, 20)
const BLUE_PORTRAIT: = "res://assets/ui/portraits/blue.png"
const BLUE_SIZE: = Vector2(401, 640)



const STAGES: = {
	"center": {"oak": Vector2(400, 20), "oak_scale": 1.0, "mon": Vector2(890, 120), "mon_a": 1.0, "blue_a": 0.0}, 
	"side": {"oak": Vector2(720, 20), "oak_scale": 1.0, "mon": Vector2(480, 110), "mon_a": 1.0, "blue_a": 0.0}, 
	"rival": {"oak": Vector2(470, 20), "oak_scale": 0.8, "mon": Vector2(480, 110), "mon_a": 0.0, "blue_a": 1.0}, 
}
const BLUE_POS: = Vector2(870, 20)
const BLUE_SCALE: = 0.8

const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const MON_SPECIES: = "Nidorino"
const MON_SIZE: = Vector2(224, 224)
const MON_POS: = Vector2(890, 120)

const BALL_FROM: = Vector2(450, 284)

const BALL_ARC: = 54.0
const LINES_INTRO: = [
	"Hello there! Welcome to the world of POKéMON!", 
	"My name is OAK. People call me the POKéMON PROF.", 
	"This world is inhabited far and wide by creatures called POKéMON.", 
]
const LINE_AFTER_NAME: = "%s! Your very own POKéMON legend is about to unfold!"
const LINES_RIVAL: = [
	"This is my grandson. He's been your rival\nsince you were a baby.", 
	"…Er, what is his name?", 
]
const LINE_FINALE: = "A world of dreams and adventures with POKéMON awaits! Let's go!"



class BallIcon extends Control:
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	const D: = 54.0
	var alpha: = 0.0:
		set(v):
			alpha = v
			queue_redraw()

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		if alpha <= 0.0:
			return
		var tint: = Color(1, 1, 1, alpha)
		UI._ball(self, Rect2( - Vector2(D, D) * 0.5, Vector2(D, D)), UiKit.RED * tint, Color(0, 0, 0, 0), tint)


var _oak: TextureRect
var _blue: TextureRect
var _mon_out: = false
var _stage_tween: Tween
var _mon: TextureRect
var _ball: BallIcon
var _box: PkDialogBox
var _skip: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg: = ColorRect.new()
	bg.color = Color("10162a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var rg: = Gradient.new()
	rg.colors = PackedColorArray([Color("33447a"), Color(0.06, 0.08, 0.16, 0)])
	var rgt: = GradientTexture2D.new()
	rgt.gradient = rg
	rgt.fill = GradientTexture2D.FILL_RADIAL
	rgt.fill_from = Vector2(0.5, 0.42)
	rgt.fill_to = Vector2(0.5, 1.05)
	var glow: = TextureRect.new()
	glow.texture = rgt
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(glow)
	_blue = _portrait(BLUE_PORTRAIT, BLUE_SIZE, BLUE_POS)
	_blue.scale = Vector2.ONE * BLUE_SCALE
	_blue.modulate.a = 0.0
	add_child(_blue)
	_oak = _portrait(OAK_PORTRAIT, OAK_SIZE, OAK_POS)
	add_child(_oak)


	_ball = BallIcon.new()
	_ball.position = BALL_FROM
	add_child(_ball)
	_mon = TextureRect.new()
	_mon.texture = PokemonSprites.front(MON_SPECIES)
	_mon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mon.size = MON_SIZE
	_mon.position = MON_POS
	_mon.pivot_offset = MON_SIZE * 0.5
	_mon.modulate.a = 0.0
	add_child(_mon)
	_box = PkDialogBox.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.offset_left = 120
	_box.offset_right = -120
	_box.offset_top = -190
	_box.offset_bottom = -30
	add_child(_box)
	modulate.a = 0.0


func _portrait(path: String, size: Vector2, pos: Vector2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = load(path)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = size
	t.position = pos
	t.pivot_offset = size * 0.5
	return t



func stage(name: String, secs: = 0.45) -> void :
	var st: Dictionary = STAGES[name]
	var mon_a: float = st.mon_a if _mon_out else 0.0
	if _stage_tween != null:
		_stage_tween.kill()
	if _skip:
		secs = 0.0
	_stage_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_stage_tween.tween_property(_oak, "position", st.oak, secs)
	_stage_tween.tween_property(_oak, "scale", Vector2.ONE * float(st.oak_scale), secs)
	_stage_tween.tween_property(_mon, "position", st.mon, secs)
	_stage_tween.tween_property(_mon, "modulate:a", mon_a, secs)
	_stage_tween.tween_property(_blue, "modulate:a", float(st.blue_a), secs)
	await _stage_tween.finished


func play_intro() -> void :
	var tw: = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.5)
	await tw.finished
	await _say(LINES_INTRO)
	if _skip:
		return
	await _send_out_mon()




func _send_out_mon() -> void :
	var to: = MON_POS + MON_SIZE * 0.5
	_ball.position = BALL_FROM
	_ball.alpha = 1.0
	Audio.play_exact("sfx/pokemon/ball_throw")
	var tw: = create_tween()
	tw.tween_method(_fly_ball.bind(to), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	Audio.play_exact("sfx/pokemon/ball_open")
	Audio.cry(MON_SPECIES)
	_ball.alpha = 0.0
	_mon_out = true
	_mon.modulate.a = 1.0
	_mon.scale = Vector2(0.25, 0.25)
	var tw2: = create_tween()
	tw2.tween_property(_mon, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished



func _fly_ball(t: float, to: Vector2) -> void :
	_ball.position = BALL_FROM.lerp(to, t) - Vector2(0, sin(t * PI) * BALL_ARC)
	_ball.queue_redraw()


func play_after_player(player_name: String) -> void :
	if _skip:
		return
	await _say([tr(LINE_AFTER_NAME) % player_name])
	if _skip:
		return
	await stage("rival")
	await _say(LINES_RIVAL)


func play_finale() -> void :
	if not _skip:
		await stage("center")
		await _say([LINE_FINALE])
	var tw: = create_tween().set_parallel()
	tw.tween_property(_oak, "scale", Vector2(0.2, 0.2), 0.6)
	tw.tween_property(_oak, "modulate:a", 0.0, 0.6)
	tw.tween_property(_mon, "modulate:a", 0.0, 0.6)
	tw.tween_property(_blue, "modulate:a", 0.0, 0.6)
	tw.tween_property(_ball, "alpha", 0.0, 0.6)
	await tw.finished



func skip() -> void :
	_skip = true
	_box.skip()


func _say(lines: Array) -> void :
	if _skip:
		return
	await _box.say("PROF. OAK", lines)
