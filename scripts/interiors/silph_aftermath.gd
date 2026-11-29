extends Node3D

const ART: = preload("res://shaders/silph_aftermath.gdshader")
var _puffs: Array[Dictionary] = []
var _time: = 2.0

func _ready() -> void :
	var puff_texture: = _smoke_texture()
	for side in [-1.0, 1.0]:
		for i in 3:
			var source: = Node3D.new()
			source.position = Vector3(side * 15.4, 0.1, [-7.5, 0.0, 5.5][i])
			add_child(source)
			for j in 3:
				var flame: = MeshInstance3D.new()
				var quad: = QuadMesh.new()
				var h: float = [5.2, 4.5, 3.8][i] * (0.8 + j * 0.15)
				quad.size = Vector2(1.8, h)
				flame.mesh = quad
				flame.position = Vector3((j - 1) * 0.45, h * 0.5, 0)
				var material: = ShaderMaterial.new()
				material.shader = ART
				material.set_shader_parameter("phase", i * 3.7 + j * 1.3 + side)
				flame.material_override = material
				flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				source.add_child(flame)
			var smoke: = Node3D.new()
			smoke.name = "RisingSmoke"
			smoke.position.y = 2.0
			source.add_child(smoke)
			for k in 10:
				var puff: = Sprite3D.new()
				puff.texture = puff_texture
				puff.pixel_size = 0.095
				puff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				puff.shaded = false
				puff.no_depth_test = true
				puff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				smoke.add_child(puff)
				_puffs.append({"sprite": puff, "phase": k * 0.6 + i * 0.43, "side": side})
			var glow: = OmniLight3D.new()
			glow.position.y = 2
			glow.light_color = Color(1, 0.32, 0.08)
			glow.light_energy = 0.75
			glow.omni_range = 4.5
			source.add_child(glow)

func _process(delta: float) -> void :
	if not is_visible_in_tree():
		return
	_time += delta
	for puff in _puffs:
		var p: = fposmod(_time + float(puff.phase), 6.0) / 6.0
		var sprite: Sprite3D = puff.sprite
		sprite.position = Vector3(float(puff.side) * ( - p * 2.8 + sin(_time + float(puff.phase)) * 0.12), p * 7.0, - p * 7.0)
		sprite.scale = Vector3.ONE * (0.55 + p * 1.3)
		sprite.modulate = Color(0.12 + p * 0.08, 0.14 + p * 0.08, 0.17 + p * 0.08, sin(p * PI) * 0.58)

func _smoke_texture() -> Texture2D:

	var image: = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var p: = Vector2(x - 7.5, y - 7.5) / 8.0
			var edge: = minf((p - Vector2(-0.15, 0.1)).length(), (p - Vector2(0.2, -0.12)).length())
			var alpha: = floorf(clampf((0.85 - edge) * 2, 0, 1) * 4) / 4
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)
