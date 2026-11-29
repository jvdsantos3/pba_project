class_name WildWoundedFx
extends Node3D








const WildWounded: = preload("res://scripts/wild_wounded.gd")

const LIFT: = 0.34
const PULSE_HZ: = 1.1
const TINT_MIN: = 0.25
const TINT_MAX: = 0.95

var body: Node3D = null
var cond: = ""

var _tag: Label3D
var _t: = 0.0


func _ready() -> void :
	_tag = Label3D.new()
	_tag.text = WildWounded.tag(cond)
	_tag.modulate = WildWounded.tint(cond)
	_tag.font_size = 30
	_tag.pixel_size = 0.0044
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.render_priority = 7
	_tag.outline_size = 6
	_tag.outline_modulate = Color(0.03, 0.04, 0.06, 0.9)
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_tag)
	_follow()


func _process(delta: float) -> void :
	if body == null or not is_instance_valid(body) or not is_instance_tree(body):
		queue_free()
		return
	if String(body.get("wounded")) == "":
		queue_free()
		return
	_follow()
	_pulse(delta)


func is_instance_tree(n: Node) -> bool:
	return n.is_inside_tree() and not n.is_queued_for_deletion()


func _follow() -> void :
	var h: float = body.look_height() if body.has_method("look_height") else 0.9
	global_position = body.global_position + Vector3(0.0, h + LIFT, 0.0)



func _pulse(delta: float) -> void :
	_t += delta
	var k: float = TINT_MIN + (TINT_MAX - TINT_MIN) * (0.5 + 0.5 * sin(_t * TAU * PULSE_HZ))
	var spr = body.get("sprite")
	if spr == null:
		return
	spr.modulate = Color.WHITE.lerp(WildWounded.tint(cond), k)
