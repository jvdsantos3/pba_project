extends Node3D





const TEX: = 128
const LAYERS: = [
	{"y": 0.03, "col": "8fc4ea", "alpha": 0.62, "spin": 0.05, "seed": 11, "scale": 1.0, "freq": 0.045}, 
	{"y": 0.15, "col": "b8dcf4", "alpha": 0.42, "spin": -0.08, "seed": 23, "scale": 1.15, "freq": 0.035}, 
	{"y": 0.32, "col": "dcefff", "alpha": 0.26, "spin": 0.11, "seed": 37, "scale": 1.3, "freq": 0.03}, 
]
static var _tex: = {}

var body: Node3D
var _t: = 0.0
var _quads: Array = []



static func texture(seed_v: int, freq: float, col: Color) -> ImageTexture:
	if _tex.has(seed_v):
		return _tex[seed_v]
	var img: = Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	var n: = FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	var warp: = FastNoiseLite.new()
	warp.seed = seed_v + 5
	warp.frequency = 0.02
	for y in TEX:
		for x in TEX:
			var u: = (x + 0.5) / TEX * 2.0 - 1.0
			var v: = (y + 0.5) / TEX * 2.0 - 1.0
			u += warp.get_noise_2d(x, y) * 0.35
			v += warp.get_noise_2d(x + 200.0, y) * 0.35
			var d: = sqrt(u * u * 0.8 + v * v * 1.25)
			var falloff: = clampf((1.05 - d) / 0.7, 0.0, 1.0)
			var c: = n.get_noise_2d(x, y) * 0.5 + 0.5
			var a: = falloff * clampf((c - 0.28) * 2.1, 0.0, 1.0)
			var band: = clampf(floorf(a * 6.0) / 6.0, 0.0, 1.0)
			if band > 0.0:
				img.set_pixel(x, y, Color(col.r, col.g, col.b, band))
	var t: = ImageTexture.create_from_image(img)
	_tex[seed_v] = t
	return t


func _ready() -> void :
	var r: = maxf(1.2, body.look_height() * 1.3) if is_instance_valid(body) else 1.5
	for L in LAYERS:
		var pm: = PlaneMesh.new()
		pm.size = Vector2.ONE * r * 2.0 * float(L.scale)
		var mat: = StandardMaterial3D.new()
		mat.albedo_texture = texture(int(L.seed), float(L.freq), Color(String(L.col)))
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1, 1, 1, 0)
		var mi: = MeshInstance3D.new()
		mi.mesh = pm
		mi.position = Vector3(0, float(L.y), 0)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_quads.append({"node": mi, "mat": mat, "L": L})


func _process(delta: float) -> void :
	_t += delta
	if not is_instance_valid(body) or not body.alive() or body.combat.mist_t <= 0.0:
		queue_free()
		return

	if body.get("sprite") != null:
		global_position = Vector3(body.sprite.global_position.x, body.global_position.y, body.sprite.global_position.z)
	var fade: = clampf(body.combat.mist_t / 1.5, 0.0, 1.0) * clampf(_t / 0.6, 0.0, 1.0)
	for q in _quads:
		var L: Dictionary = q.L
		var node: MeshInstance3D = q.node
		node.rotation.y = _t * float(L.spin)
		var breathe: = 1.0 + 0.04 * sin(_t * 0.9 + float(L.seed))
		node.scale = Vector3(breathe, 1.0, breathe)
		q.mat.albedo_color = Color(1, 1, 1, float(L.alpha) * fade * (0.88 + 0.12 * sin(_t * 1.3 + float(L.seed))))
