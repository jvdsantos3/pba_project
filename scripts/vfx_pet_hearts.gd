extends Node3D

const SHEET: = preload("res://assets/vfx/pet/hearts_sheet.png")
var body: Node3D
var age: = 0.0
var _hearts: Array[Sprite3D] = []

func _ready() -> void :
	add_to_group("pet_hearts")
	for i in 3:
		var heart: = Sprite3D.new()
		heart.texture = SHEET
		heart.hframes = 4
		heart.vframes = 2
		heart.pixel_size = body.look_height() / (float(SHEET.get_width()) / 4.0)
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		heart.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		heart.shaded = false
		heart.no_depth_test = true
		heart.render_priority = 2
		heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(heart)
		_hearts.append(heart)
	_process(0.0)

func _process(delta: float) -> void :
	age += delta
	if not is_instance_valid(body) or age > 1.6:
		queue_free()
		return
	var camera: = get_viewport().get_camera_3d()
	var right: = Vector3.RIGHT if camera == null else camera.global_basis.x
	var height: float = body.look_height()
	for i in _hearts.size():
		var t: = (age - float(i) * 0.17) / 1.2
		var heart: = _hearts[i]
		heart.visible = t >= 0.0 and t <= 1.0
		heart.frame = clampi(floori(t * 8), 0, 7)
		heart.modulate.a = clampf((1.0 - t) / 0.18, 0.0, 1.0)
		heart.position = Vector3.UP * (height + 0.1 + t * height * 0.65) + right * (i - 1) * height * (0.28 + t * 0.1)
