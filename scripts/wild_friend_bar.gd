class_name WildFriendBar
extends Node3D









const WildFriend: = preload("res://scripts/wild_friend.gd")

const PLATE_W: = 1.44
const PLATE_H: = 0.26
const TRACK_H: = 0.045
const FILL_H: = 0.034
const PAD: = 0.05
const LIFT: = 0.42

const COL_BG: = Color(0.045, 0.055, 0.08, 0.95)
const COL_EDGE: = Color(0.03, 0.035, 0.05, 1.0)
const COL_TRACK: = Color(0.14, 0.16, 0.2, 1.0)
const COL_FILL: = Color(0.42, 0.78, 0.4, 1.0)
const COL_NAME: = Color(0.92, 0.95, 1.0)
const COL_WORD: = Color(1.0, 0.84, 0.42)
const BALL_M: = 0.21
const BALL_TREMBLE_HZ: = 9.0
const BALL_TREMBLE_RAD: = 0.2
const COL_CATCH: = Color(1.0, 1.0, 1.0, 0.62)
const COL_BUBBLE: = Color(1.0, 0.84, 0.42)


var body: Node3D = null

var _fill: MeshInstance3D
var _ball: Sprite3D
var _ball_t: = 0.0
var _ball_y: = 0.0
var _name_label: Label3D
var _word_label: Label3D
var _shown: = -1
var _shown_word: = ""


func _ready() -> void :
	_build()
	_follow()


func _build() -> void :
	var half: = PLATE_W * 0.5
	_quad(Vector2(PLATE_W, PLATE_H), COL_BG, Vector3(0, 0, 0), 1)

	var t: = 0.012
	_quad(Vector2(PLATE_W + t * 2.0, t), COL_EDGE, Vector3(0, PLATE_H * 0.5, 0), 1)
	_quad(Vector2(PLATE_W + t * 2.0, t), COL_EDGE, Vector3(0, - PLATE_H * 0.5, 0), 1)
	_quad(Vector2(t, PLATE_H), COL_EDGE, Vector3(half, 0, 0), 1)
	_quad(Vector2(t, PLATE_H), COL_EDGE, Vector3( - half, 0, 0), 1)

	var track_y: = - PLATE_H * 0.5 + PAD * 0.7 + TRACK_H * 0.5
	var inner: = PLATE_W - PAD * 2.0
	_quad(Vector2(inner, TRACK_H), COL_TRACK, Vector3(0, track_y, 0.001), 2)
	_fill = _quad(Vector2(inner, FILL_H), COL_FILL, Vector3( - inner * 0.5, track_y, 0.002), 3)

	for x in [_x_for(WildFriend.CATCH_OPEN), _x_for(WildFriend.BUBBLE)]:
		var tick: = _quad(Vector2(0.006, TRACK_H), COL_CATCH, Vector3(x, track_y, 0.003), 4)
		tick.name = "Tick"



	var inner_w: = PLATE_W - PAD * 2.0


	var text_y: = PLATE_H * 0.5 - PAD * 0.6 - 0.03


	_ball = Sprite3D.new()
	_ball.texture = ball_texture()
	_ball.pixel_size = BALL_M / 32.0
	_ball.no_depth_test = true
	_ball.render_priority = 5
	_ball_y = text_y
	_ball.position = Vector3( - half + PAD * 0.6 + BALL_M * 0.5, _ball_y, 0.006)
	_ball.visible = false
	add_child(_ball)
	_name_label = _label("", Color(COL_NAME), HORIZONTAL_ALIGNMENT_LEFT)
	_name_label.position = Vector3( - half + PAD + BALL_M + 0.03, text_y, 0.004)
	_word_label = _label("", Color(COL_WORD), HORIZONTAL_ALIGNMENT_RIGHT)
	_word_label.width = inner_w
	_word_label.position = Vector3(half - PAD, text_y, 0.004)




func _face_camera() -> void :
	var cam: = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	global_transform.basis = cam.global_transform.basis



func _x_for(f: int) -> float:
	var inner: = PLATE_W - PAD * 2.0
	return - inner * 0.5 + inner * clampf(float(f) / float(WildFriend.MAX), 0.0, 1.0)




static func ball_texture() -> Texture2D:
	var n: = 32
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: = (n - 1) * 0.5
	var r: = n * 0.5 - 1.0
	for y in n:
		for x in n:
			var dx: = float(x) - c
			var dy: = float(y) - c
			var d: = sqrt(dx * dx + dy * dy)
			if d > r:
				continue
			var col: = Color(0.95, 0.96, 1.0)
			if dy < 0.0:
				col = Color(0.89, 0.2, 0.17)
			if absf(dy) < 1.6:
				col = Color(0.06, 0.07, 0.09)
			if d < 4.6:
				col = Color(0.06, 0.07, 0.09)
			if d < 2.8:
				col = Color(0.97, 0.98, 1.0)
			if d > r - 1.2:
				col = Color(0.06, 0.07, 0.09)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _quad(size: Vector2, col: Color, at: Vector3, prio: int) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = size
	m.mesh = q
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED



	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.no_depth_test = true
	mat.render_priority = prio
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _label(text: String, col: Color, align: int) -> Label3D:
	var l: = Label3D.new()
	l.text = text
	l.modulate = col
	l.font_size = 24
	l.pixel_size = 0.0048
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = true
	l.render_priority = 4
	l.outline_size = 0
	l.double_sided = true
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l



func _tremble(delta: float) -> void :
	if _ball == null or not _ball.visible:
		return
	_ball_t += delta
	_ball.rotation.z = sin(_ball_t * TAU * BALL_TREMBLE_HZ) * BALL_TREMBLE_RAD
	_ball.position.y = _ball_y + absf(sin(_ball_t * TAU * BALL_TREMBLE_HZ * 0.5)) * 0.012


func _process(_delta: float) -> void :
	if body == null or not is_instance_valid(body) or not body.is_inside_tree():
		queue_free()
		return
	_follow()
	_face_camera()
	_sync()
	_tremble(_delta)


func _follow() -> void :
	if body == null:
		return
	var h: float = body.look_height() if body.has_method("look_height") else 0.9
	global_position = body.global_position + Vector3(0.0, h + LIFT, 0.0)



func _sync() -> void :
	var raw = body.get("friend")
	var f: int = int(raw) if raw != null else -1
	if f < 0:
		visible = false
		return
	visible = true
	if f == _shown and _shown_word != "":
		return
	_shown = f
	_shown_word = WildFriend.word(f)
	var name: String = str(body.get("species")) if body.get("species") != null else ""

	if body.has_method("friend_bar_title"):
		name = body.friend_bar_title()
	_name_label.text = name
	_word_label.text = _shown_word
	var inner: = PLATE_W - PAD * 2.0
	var w: float = inner * clampf(float(WildFriend.clamp_f(f)) / float(WildFriend.MAX), 0.0, 1.0)
	_fill.visible = w > 0.001
	if _fill.visible:
		_fill.scale.x = maxf(w, 0.004) / (inner)
		_fill.position.x = - inner * 0.5 + maxf(w, 0.004) * 0.5

	_word_label.modulate = COL_BUBBLE if WildFriend.has_bubble(f) else COL_NAME
	_ball.visible = WildFriend.has_bubble(f)
