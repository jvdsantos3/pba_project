extends Node3D








const CaptureFX: = preload("res://scripts/capture_fx.gd")
const Items: = preload("res://scripts/items.gd")

@export var uid: = ""
@export var item_id: = "potion"
@export var count: = 1


@export var visual: = ""

@export var hidden: = false






@export var ephemeral: = false
@export var ball_visible: = true

@export var requires_flag: = ""

var npc_name: String:
	get:
		return ""


const FLOAT_Y: = 0.4

var _ball: Node3D
var _sprite: Sprite3D
var _taken: = false
var _t: = 0.0


func _ready() -> void :
	if not ephemeral and Game.flags.get("item_" + uid, false):
		queue_free()
		return
	if requires_flag == "" or Game.flags.get(requires_flag, false):
		add_to_group("npc")
	if hidden:
		_sprite = _make_glint()
		add_child(_sprite)
		return
	if not ball_visible:
		return
	if visual != "":
		_sprite = _make_sprite()
		add_child(_sprite)
		return
	_ball = CaptureFX.make_ball("poke_ball")
	_ball.position = Vector3(0, CaptureFX.R, 0)
	_ball.rotation.y = randf() * TAU
	add_child(_ball)


func _process(delta: float) -> void :
	if requires_flag != "" and not is_in_group("npc") and Game.flags.get(requires_flag, false):
		add_to_group("npc")
	if _taken or (_ball == null and _sprite == null):
		return

	_t += delta
	var e: = maxf(0.0, sin(_t * 2.2) - 0.85) * 12.0
	if _sprite != null:

		if hidden:
			var k: = 0.55 + 0.45 * sin(_t * 3.0)
			_sprite.position.y = 0.35 + sin(_t * 1.6) * 0.05
			_sprite.scale = Vector3.ONE * (0.8 + 0.4 * k)
			_sprite.modulate = Color(1, 1, 0.8, 0.5 + 0.5 * k)
			return
		_sprite.position.y = FLOAT_Y + sin(_t * 2.0) * 0.04
		_sprite.modulate = Color(1.0 + e * 0.05, 0.98 + e * 0.05, 0.8 + e * 0.04)
	else:
		CaptureFX.glow(_ball, Color(1, 1, 0.85), e)




func _make_sprite() -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = load(visual)
	s.pixel_size = 0.3 / 16.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.position = Vector3(0, FLOAT_Y, 0)
	return s



# hidden items show a small twinkling star so the player can spot them
func _make_glint() -> Sprite3D:
	var img: = Image.create(15, 15, false, Image.FORMAT_RGBA8)
	for i in 15:
		var d: = absi(i - 7)
		var a: = clampf(1.0 - d / 7.0, 0.0, 1.0)
		img.set_pixel(i, 7, Color(1, 1, 0.75, a))
		img.set_pixel(7, i, Color(1, 1, 0.75, a))
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			img.set_pixel(7 + dx, 7 + dy, Color(1, 1, 0.85, 0.7))
	img.set_pixel(7, 7, Color(1, 1, 1, 1))
	var s: = Sprite3D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.pixel_size = 0.5 / 15.0
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.transparent = true
	s.no_depth_test = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.position = Vector3(0, 0.35, 0)
	return s


func prompt_verb() -> String:
	return "Pick up"



func prompt_hidden() -> bool:
	return _taken



func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)


func talk_to(_player: Node3D) -> PackedStringArray:
	if item_id == "coins":
		return PackedStringArray(["Found %d COINS!" % count] if Game.item_count("coin_case") > 0 else ["It looks like COINS...", "But you have nowhere to keep them."])
	var n: = Items.item_name(item_id)
	var what: = ("%d× %s" % [count, n]) if count > 1 else n
	return PackedStringArray(["You found %s!" % what, "You put the %s in the %s pocket." % [n, _pocket_name()]])


func _pocket_name() -> String:
	var pk: = Items.pocket_of(item_id)
	for p in Items.POCKETS:
		if p[0] == pk:
			return p[1]
	return "Items"


func finish_talk() -> void :
	if _taken or (item_id == "coins" and Game.item_count("coin_case") == 0):
		return
	_taken = true
	remove_from_group("npc")
	if item_id == "coins":
		Game.state.add_coins(count)
	else:
		Game.add_item(item_id, count)
	Audio.play("sfx/world/item_pickup")
	Audio.jingle("music/key_item" if Items.pocket_of(item_id) == "key" else "music/item_get")
	if not ephemeral:
		Game.flags["item_" + uid] = true
	var node: Node3D = _sprite if _sprite != null else _ball
	if node == null:
		queue_free()
		return
	var tw: = create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
