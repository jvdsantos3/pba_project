extends Node3D









const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const WildActs: = preload("res://scripts/wild_acts.gd")

const CALLOUT_S: = 0.32
const BREATHE_HZ: = 1.6

var body: Node3D
var act: = ""
var kind: = "ambient"
var fps: = 14.0
var deform: = "none"
var size_m: = 0.5
var anchor: = "head"

var _sprite: Sprite3D
var _t: = 0.0
var _frames: = 4


static func spawn(parent: Node, who: Node3D, act_name: String) -> Node3D:
	var spec: Dictionary = WildActs.MARK.get(act_name, {})
	if spec.is_empty():
		return null
	var m = load("res://scripts/wild_mark.gd").new()
	m.body = who
	m.act = act_name
	m.kind = spec.kind
	m.fps = float(spec.fps)
	m.deform = spec.deform
	m.size_m = float(spec.size)
	m.anchor = spec.anchor
	parent.add_child(m)
	return m


func _ready() -> void :
	var fx: String = WildActs.FX.get(act, "")
	var e: Dictionary = PmdFx.entry(fx)
	if e.is_empty():
		queue_free()
		return
	_frames = maxi(1, int(e.get("frames", 1)))
	var tex: Texture2D = load(PmdFx.DIR + fx + ".png")
	if tex == null:
		queue_free()
		return


	_sprite = Sprite3D.new()
	_sprite.texture = tex
	_sprite.hframes = _frames
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.no_depth_test = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.pixel_size = size_m / float(e.frame[1])
	add_child(_sprite)
	_follow()




func frame_index() -> int:
	return _sprite.frame if _sprite != null else 0


func _process(delta: float) -> void :
	if _sprite == null:
		return

	if body == null or not is_instance_valid(body) or body.is_queued_for_deletion()\
	or not body.is_inside_tree() or (bool(body.get("leaving")) and not body.is_in_group("wild")):
		queue_free()
		return
	_t += delta
	_follow()
	_sprite.frame = int(_t * fps) % _frames
	if kind == "beat" and _t > float(_frames) / maxf(fps, 1.0):
		queue_free()
		return
	var extra: = 1.0
	if kind == "callout" and _t < CALLOUT_S:
		extra = 1.35
	var sc: = Vector2.ONE
	var bob: = 0.0
	match deform:
		"breathe":
			var s: float = sin(_t * TAU * BREATHE_HZ)
			sc = Vector2(1.0 - 0.07 * s, 1.0 + 0.09 * s)
			bob = -0.02 * absf(s)
		"punch":
			sc = WildActs.PUNCH_MARK[frame_index() % 4]
	_sprite.scale = Vector3(sc.x * extra, sc.y * extra, 1.0)
	_sprite.position.y = bob



func _follow() -> void :
	if body == null or not is_instance_valid(body):
		return
	var h: float = body.look_height()
	match anchor:
		"feet":
			global_position = body.global_position + Vector3(0.0, 0.04, 0.0)
		"body":
			global_position = body.global_position + Vector3(0.0, h * 0.55, 0.0)
		"between":
			var partner = body.get("_amb_partner")
			if partner != null and is_instance_valid(partner) and partner != body:
				global_position = (body.global_position + partner.global_position) * 0.5\
				+ Vector3(0.0, h * 0.6, 0.0)
			else:
				global_position = body.global_position + Vector3(0.0, h + 0.2, 0.0)
		_:
			global_position = body.global_position + Vector3(0.0, h + 0.2, 0.0)
