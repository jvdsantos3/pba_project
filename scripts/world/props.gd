extends RefCounted





















const ROOT: = "res://assets/models/kenney/"


const HGSS_ROOT: = "res://assets/models/"
const STYLIZE_SHADER: = preload("res://shaders/prop_stylize.gdshader")

const FOLIAGE_SHADER: = preload("res://shaders/hgss_foliage.gdshader")

const NightLights: = preload("res://scripts/world/night_lights.gd")

const GLOW_SHADER: = preload("res://shaders/hgss_lamp_glow.gdshader")
const GLOW_ALPHA: = 0.35

const WINDOW_COLOR: = Color(1.0, 0.5, 0.15)




const WINDOW_MIN_COVER: = 0.6


const NATURE_PALETTE: = {
	"leafsGreen": Color(0.33, 0.62, 0.27), 
	"leafsDark": Color(0.2, 0.45, 0.2), 
	"leafsFall": Color(0.85, 0.55, 0.25), 
	"grass": Color(0.45, 0.72, 0.3), 
	"woodBark": Color(0.45, 0.31, 0.22), 
	"woodBarkDark": Color(0.35, 0.24, 0.17), 
	"wood": Color(0.82, 0.62, 0.42), 
	"woodDark": Color(0.62, 0.45, 0.31), 
	"dirt": Color(0.6, 0.47, 0.33), 
	"stone": Color(0.62, 0.63, 0.66), 
	"stoneDark": Color(0.45, 0.46, 0.5), 
}

static var _scenes: = {}
static var _mats: = {}


const CELL: = 8.0
static var _cells: = {}


static func register_fader(n: Node3D, rect: Rect2) -> void :
	var a: = Vector2i(floori(rect.position.x / CELL), floori(rect.position.y / CELL))
	var b: = Vector2i(floori(rect.end.x / CELL), floori(rect.end.y / CELL))
	for cx in range(a.x, b.x + 1):
		for cz in range(a.y, b.y + 1):
			var k: = Vector2i(cx, cz)
			if not _cells.has(k):
				_cells[k] = []
			_cells[k].append(n)



static func faders_near(p: Vector3, radius: float) -> Array:
	var out: = {}
	var a: = Vector2i(floori((p.x - radius) / CELL), floori((p.z - radius) / CELL))
	var b: = Vector2i(floori((p.x + radius) / CELL), floori((p.z + radius) / CELL))
	for cx in range(a.x, b.x + 1):
		for cz in range(a.y, b.y + 1):
			var k: = Vector2i(cx, cz)
			if not _cells.has(k):
				continue
			var arr: Array = _cells[k]
			for i in range(arr.size() - 1, -1, -1):
				if not is_instance_valid(arr[i]):
					arr.remove_at(i)
				else:
					out[arr[i]] = true
	return out.keys()







static func trim_unused() -> int:
	var dropped: = 0
	for cache: Dictionary in [_scenes, _mats]:
		for k in cache.keys():
			if _refs(cache, k) <= 2:
				cache.erase(k)
				dropped += 1
	return dropped


static func _refs(cache: Dictionary, k: Variant) -> int:
	var r: RefCounted = cache[k]
	return r.get_reference_count() if r != null else 0


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		var t: = Time.get_ticks_usec()
		_scenes[path] = load(path)
		P1Prof.span("props first load %s" % path.trim_prefix("res://assets/models/"), Time.get_ticks_usec() - t)
	return _scenes[path]



static func model_path(id: String, root: = "") -> String:
	if root == "":
		var authored: = id.begins_with("hgss/") or id.begins_with("pallet_kit/") or id.begins_with("viridian_kit/")\
		or id.begins_with("pewter_kit/") or id.begins_with("cerulean_kit/") or id.begins_with("rock_kit/") or id.begins_with("forest_kit/") or id.begins_with("indigo_kit/")
		root = HGSS_ROOT if authored else ROOT
	return root + id + ".glb"





static func adopt(scenes: Dictionary) -> void :
	for path in scenes:
		if scenes[path] is PackedScene and not _scenes.has(path):
			_scenes[path] = scenes[path]





static func _remap(m: Material, tex: Texture2D, palette: = {}, stylize: = false) -> Material:
	var sm: = m as StandardMaterial3D
	if sm == null:
		return m
	var key: = "%s|%s|%s|%s" % [sm.get_instance_id(), tex.resource_path if tex else "", str(palette), stylize]
	if _mats.has(key):
		return _mats[key]
	if palette.get(sm.resource_name) is Material:
		_mats[key] = palette[sm.resource_name]
		return _mats[key]
	var out: = sm
	if tex and sm.albedo_texture:
		out = sm.duplicate()
		out.albedo_texture = tex
	elif palette.has(sm.resource_name) or NATURE_PALETTE.has(sm.resource_name):
		out = sm.duplicate()
		out.albedo_color = palette.get(sm.resource_name, NATURE_PALETTE.get(sm.resource_name))
	if out != sm:
		out.roughness = 0.9


	var res: Material = _stylized(out) if stylize and not out.emission_enabled else out
	_mats[key] = res
	return res




static func stylizes(id: String) -> bool:
	return not id.begins_with("suburban/building") and not id.begins_with("hgss/")









static func _hgss_material(m: Material, billboard: = false, tint: = Color.WHITE, windows: = false, sway: = 0.04) -> Material:
	var sm: = m as StandardMaterial3D
	if sm == null:
		return m
	var key: = "hgss|%s|%s|%s|%s|%s" % [sm.get_instance_id(), billboard, tint, windows, sway]
	if _mats.has(key):
		return _mats[key]
	if _is_glow_card(sm):
		var gm: = _glow_card_material(sm)
		_mats[key] = gm
		return gm
	if billboard and not String(sm.resource_name).contains("_un"):
		var fm: = ShaderMaterial.new()
		fm.shader = FOLIAGE_SHADER
		fm.set_shader_parameter("albedo_tex", sm.albedo_texture)
		fm.set_shader_parameter("tint", tint)
		fm.set_shader_parameter("sway", sway)
		_mats[key] = fm
		return fm
	var out: = sm.duplicate()
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	out.albedo_color = tint



	if windows:


		var mask: = _window_mask(sm.albedo_texture)
		if mask:
			out.emission_enabled = true
			out.emission_texture = mask
			out.emission = WINDOW_COLOR


			out.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			out.emission_energy_multiplier = 0.0
			out.set_meta("window_glow", true)


			out.set_meta("window_base", out.albedo_color)
	_mats[key] = out
	return out






static func _is_glow_card(sm: StandardMaterial3D) -> bool:
	var t: = sm.albedo_texture
	return t != null and String(t.resource_path).to_lower().contains("_sl3.")


static func _glow_card_material(sm: StandardMaterial3D) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.resource_name = sm.resource_name
	m.shader = GLOW_SHADER
	m.set_shader_parameter("glow_tex", sm.albedo_texture)
	m.set_shader_parameter("glow_alpha", GLOW_ALPHA)
	return m






static var _masks: = {}
static func _window_mask(tex: Texture2D) -> ImageTexture:
	if tex == null:
		return null
	if _masks.has(tex):
		return _masks[tex]

	if String(tex.resource_path).to_lower().contains("door"):
		_masks[tex] = null
		return null
	var img: = tex.get_image()
	if img == null or img.is_empty():
		_masks[tex] = null
		return null
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var w: = img.get_width()
	var h: = img.get_height()
	var seed: = false
	for y in h:
		for x in w:
			var c: = img.get_pixel(x, y)
			if c.a >= 0.5 and c.b - c.r >= 0.078 and c.b - c.g >= 0.059 and maxf(c.r, maxf(c.g, c.b)) >= 0.55:
				seed = true
				break
		if seed:
			break
	var out: = Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color.BLACK)
	var lit: = 0
	var tot: = 0
	for y in h:
		for x in w:
			var c: = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			tot += 1
			var mx: = maxf(c.r, maxf(c.g, c.b))
			var mn: = minf(c.r, minf(c.g, c.b))
			var blue: = c.b - c.r >= 0.078 and c.b - c.g >= 0.059 and mx >= 0.55
			var white: = seed and mx >= 0.9 and mx - mn <= 0.078
			if blue or white:
				out.set_pixel(x, y, Color.WHITE)
				lit += 1
	if tot == 0 or float(lit) / float(tot) < WINDOW_MIN_COVER:
		_masks[tex] = null
		return null
	var it: = ImageTexture.create_from_image(out)
	_masks[tex] = it
	return it


static func _stylized(sm: StandardMaterial3D) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = STYLIZE_SHADER
	m.resource_name = sm.resource_name
	m.set_shader_parameter("albedo", sm.albedo_color)

	m.set_shader_parameter("alpha_cutoff", sm.alpha_scissor_threshold
		if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0)
	if sm.albedo_texture:
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("albedo_tex", sm.albedo_texture)
	m.set_shader_parameter("is_foliage", String(sm.resource_name).begins_with("leafs"))
	return m




static func _hedge_material() -> ShaderMaterial:
	var sm: = StandardMaterial3D.new()
	sm.resource_name = "colormap"
	sm.albedo_color = Color(0.28, 0.52, 0.24)
	return _stylized(sm)


static func meshes(n: Node) -> Array:
	var out: Array = []
	var stack: Array = [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is MeshInstance3D:
			out.append(c)
		stack.append_array(c.get_children())
	return out



static func bounds(n: Node) -> AABB:
	var box: = AABB()
	var first: = true
	for mi in meshes(n):
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box



static func _has_sprite(n: Node) -> bool:
	if n is Sprite3D:
		return true
	for c in n.get_children():
		if _has_sprite(c):
			return true
	return false


const PALLET_DECOR_LAYER: = 1 << 19




static func pallet_decor(node: Node, foliage: = false) -> void :
	if node is GeometryInstance3D:
		node.layers = PALLET_DECOR_LAYER
		node.add_to_group("pallet_decor")
		if foliage:
			node.add_to_group("pallet_foliage")
	for child in node.get_children():
		pallet_decor(child, foliage)



static func walkthrough_foliage(id: String) -> bool:
	var name: = id.get_file()
	return name.contains("bush") or name.contains("hedge")


static func place(parent: Node, id: String, pos: Vector3, opts: = {}) -> Node3D:
	var hgss: = id.begins_with("hgss/")
	var pallet_kit: = id.begins_with("pallet_kit/")
	var authored_kit: = pallet_kit or id.begins_with("viridian_kit/") or id.begins_with("pewter_kit/") or id.begins_with("cerulean_kit/") or id.begins_with("rock_kit/") or id.begins_with("forest_kit/") or id.begins_with("indigo_kit/")
	var low_foliage: = id in ["pallet_kit/berry_bush_full", "pallet_kit/hedge_full", "pallet_kit/grass_low", "pallet_kit/grass_tall", "pallet_kit/flowers_white", "pallet_kit/flowers_yellow"]
	var inst: Node3D = _scene(model_path(id, String(opts.get("root", "")))).instantiate()
	inst.name = id.get_file().validate_node_name()
	parent.add_child(inst)
	var s: = float(opts.get("scale", 1.0))
	inst.scale = Vector3.ONE * s
	inst.rotation_degrees.y = float(opts.get("rot", 0.0))
	inst.global_position = pos
	var tex: Texture2D = opts.get("texture", null)
	var palette: Dictionary = opts.get("palette", {})
	var stylize: = bool(opts.get("stylize", not authored_kit))


	var town_colour: = String(opts.get("town_colour", ""))
	if not stylize and not id.contains("tree"):
		inst.add_to_group("cast_prop")
	if id == "town/hedge":
		palette = palette.duplicate()
		palette["colormap"] = _hedge_material()
	var geoms: Array = []
	var window_mats: Array = []
	for mi: MeshInstance3D in meshes(inst):
		for i in mi.mesh.get_surface_count():
			var m: = mi.get_active_material(i)

			var r: = _hgss_material(m, bool(opts.get("billboard", false)), opts.get("tint", Color.WHITE), bool(opts.get("windows", false)), opts.get("sway", 0.04))\
			if hgss else (_remap(m, tex, palette, stylizes(id)) if stylize else m)
			if town_colour != "" and r is BaseMaterial3D:
				r = _town_colour(r, id, town_colour)
			if low_foliage and r is StandardMaterial3D:
				var key: = "contact_foliage_%s" % r.get_instance_id()
				if not _mats.has(key):
					var lit: StandardMaterial3D = r.duplicate()
					lit.disable_receive_shadows = false
					if id.begins_with("pallet_kit/grass_"):
						lit.albedo_color *= Color("a0b88c")
					_mats[key] = lit
				r = _mats[key]
			var bush: = id.begins_with("pallet_kit/berry_bush") or id.begins_with("pallet_kit/hedge")
			if (id.begins_with("pallet_kit/grass_") or id.begins_with("pallet_kit/flowers_") or bush) and r is StandardMaterial3D:
				var key: = "garden_sway_%s" % r.get_instance_id()
				if not _mats.has(key):
					var moving: = ShaderMaterial.new()
					moving.shader = preload("res://shaders/flower_petals.gdshader")
					moving.set_shader_parameter("albedo_tex", r.albedo_texture)
					moving.set_shader_parameter("albedo_color", r.albedo_color)
					var box: = mi.mesh.get_aabb()
					moving.set_shader_parameter("height_range", Vector2(box.position.y, box.end.y))
					if bush:
						moving.set_shader_parameter("sway_amount", 0.03)
					_mats[key] = moving
				r = _mats[key]
				mi.extra_cull_margin = 0.15
			if r != m:
				mi.set_surface_override_material(i, r)
			if r.has_meta("window_glow"):
				window_mats.append(r)
		if low_foliage or not opts.get("shadow", true):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var vr: = float(opts.get("vis_range", 0.0))
		if vr > 0.0:
			mi.visibility_range_end = vr
			mi.visibility_range_end_margin = 4.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		geoms.append(mi)
	inst.set_meta("geoms", geoms)
	var body: StaticBody3D = null
	match "" if walkthrough_foliage(id) else String(opts.get("collide", "")):
		"mesh":

			for mi: MeshInstance3D in meshes(inst):
				mi.create_trimesh_collision()
		"box":
			if id.begins_with("rock_kit/") and not id.ends_with("rock-arch"):
				body = _hull_collider(parent, inst, 1.0, opts.get("collide_into", null))
			else:
				body = _box_collider(parent, bounds(inst), 1.0, opts.get("collide_into", null))
		"trunk":
			var bb: = bounds(inst)
			body = _trunk_collider(parent, pos, maxf(bb.size.x * 0.18, 0.3), bb.size.y, opts.get("collide_into", null))
		"round":


			var rb: = bounds(inst)
			var r: = float(opts.get("collide_radius", maxf(rb.size.x, rb.size.z) * 0.5))
			body = _trunk_collider(parent, pos, maxf(r, 0.2), float(opts.get("collide_height", rb.size.y)), opts.get("collide_into", null))
	if body != null and opts.has("collide_layer"):
		body.collision_layer = int(opts["collide_layer"])
	match String(opts.get("fade", "")):
		"occluder":
			var bb: = bounds(inst)
			var r: = Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)
			if bool(opts.get("billboard", false)):



				var side: = maxf(bb.size.x, bb.size.z)
				var c: = Vector2(bb.position.x + bb.size.x * 0.5, bb.position.z + bb.size.z * 0.5)
				r = Rect2(c.x - side * 0.5, c.y - side * 0.5, side, side)
			if _has_sprite(inst):

				inst.add_to_group("fade_occluder")
				inst.set_meta("rect", r)
			else:





				inst.set_meta("rect", r)
			register_fader(inst, r)
		"building":
			var bb2: = bounds(inst)
			inst.add_to_group("fade_building")
			inst.set_meta("rect", Rect2(bb2.position.x, bb2.position.z, bb2.size.x, bb2.size.z))
			inst.set_meta("height", bb2.size.y)
			inst.set_meta("back_z", bb2.position.z)
			register_fader(inst, Rect2(bb2.position.x, bb2.position.z, bb2.size.x, bb2.size.z))
	if id == "town/lantern" or bool(opts.get("light", false)):
		_lantern_light(parent, inst, id in ["pallet_kit/lamp", "viridian_kit/lamp", "pewter_kit/lamp"], bool(opts.get("lamp_fireflies", false)), id == "pewter_kit/lamp", id == "viridian_kit/lamp")
	if id in ["viridian_kit/market_stall", "pewter_kit/market_stall", "cerulean_kit/market_stall", "cerulean_kit/market_stall_lavender"]:
		preload("res://scripts/world/market_goods.gd").place(inst, String(opts.get("stock", "berries")), id == "pewter_kit/market_stall")
	if id == "viridian_kit/lamp":
		preload("res://scripts/world/street_banner.gd").place(inst, town_colour)
	if id == "pallet_kit/fountain":
		inst.add_child(preload("res://scripts/world/garden_fountain.gd").new())
	if id == "pallet_kit/planter":
		var soil: = MeshInstance3D.new()
		soil.name = "Soil"
		var box: = BoxMesh.new()
		box.size = Vector3(0.82, 0.045, 0.46)
		soil.mesh = box
		soil.position.y = 0.3475
		var material: = StandardMaterial3D.new()
		material.albedo_color = Color("513821")
		material.roughness = 1.0
		soil.material_override = material
		inst.add_child(soil)
	if low_foliage:
		var bb: = bounds(inst)
		var local_box: = inst.global_transform.affine_inverse() * bb
		var shadow: = MeshInstance3D.new()
		shadow.name = "ContactShadow"
		var plane: = PlaneMesh.new()
		plane.size = Vector2(local_box.size.x, local_box.size.z) * 1.05
		shadow.mesh = plane
		shadow.material_override = contact_shadow_material()
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.add_child(shadow)
		shadow.global_position = Vector3(bb.get_center().x, pos.y + 0.025, bb.get_center().z)
		shadow.add_to_group("pallet_contacts")
	if not window_mats.is_empty():
		var nw: = NightLights.new()
		nw.window_mats = window_mats
		inst.add_child(nw)
	if pallet_kit:
		pallet_decor(inst, low_foliage)
	return inst


static var _contact_shadow: StandardMaterial3D

static func contact_shadow_material() -> StandardMaterial3D:
	if _contact_shadow == null:
		var gradient: = Gradient.new()
		gradient.set_color(0, Color(0.03, 0.04, 0.02, 0.44))
		gradient.set_color(1, Color(0.06, 0.08, 0.03, 0))
		gradient.add_point(0.45, Color(0.03, 0.04, 0.02, 0.3))
		var texture: = GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 64
		texture.height = 64
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1, 0.5)
		_contact_shadow = StandardMaterial3D.new()
		_contact_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow.disable_receive_shadows = true
		_contact_shadow.albedo_texture = texture
	return _contact_shadow







static func _town_colour(m: BaseMaterial3D, id: String, colour: String) -> Material:
	var key: = "town_colour_%s_%s_%s" % [id, colour, m.get_instance_id()]
	if not _mats.has(key):
		var path: = "res://assets/models/%s_%s.png" % [id, colour]
		if not ResourceLoader.exists(path):
			push_warning("props: no %s colour texture %s" % [colour, path])
			_mats[key] = m
		else:
			var d: BaseMaterial3D = m.duplicate()
			d.albedo_texture = load(path)
			_mats[key] = d
	return _mats[key]


static func _lantern_light(parent: Node, inst: Node3D, pallet: = false, fireflies: = false, stone: = false, id_viridian: = false) -> void :
	var bb: = bounds(inst)
	var head: = Vector3(bb.get_center().x, bb.position.y + bb.size.y, bb.get_center().z)
	var light: = OmniLight3D.new()
	light.light_color = Color(1.0, 0.88, 0.72) if pallet else Color(1.0, 0.78, 0.5)
	light.light_energy = 2.0 if pallet else 6.0
	light.omni_range = 4.8 if pallet else 6.0
	light.omni_attenuation = 0.8
	light.shadow_enabled = false
	parent.add_child(light)

	light.global_position = head - Vector3(0, bb.size.y * 0.12, 0)
	if fireflies:
		var swarm: = preload("res://scripts/world/lamp_fireflies.gd").new()
		swarm.name = "LampFireflies"
		if pallet:
			pallet_decor(swarm)
		light.add_child(swarm)

	var nl: = NightLights.new()
	nl.light = light
	if pallet:
		for mi in meshes(inst):
			for i in mi.mesh.get_surface_count():
				var source: = mi.get_active_material(i) as StandardMaterial3D
				if source == null:
					continue
				var mat: = ShaderMaterial.new()
				mat.shader = preload("res://shaders/pallet_lamp.gdshader")
				mat.set_shader_parameter("albedo_tex", source.albedo_texture)
				mat.set_shader_parameter("albedo_color", source.albedo_color)
				var box: AABB = mi.mesh.get_aabb()
				mat.set_shader_parameter("globe_bottom", box.position.y + box.size.y * 0.87)
				if id_viridian:
					mat.set_shader_parameter("globe_bottom", box.position.y + box.size.y * 0.5)
					mat.set_shader_parameter("glass_only", true)
					mat.set_shader_parameter("cream_glass", true)
				if stone:
					mat.set_shader_parameter("globe_bottom", box.position.y + box.size.y * 0.76)
					mat.set_shader_parameter("globe_top", box.position.y + box.size.y * 0.92)
					mat.set_shader_parameter("glass_only", true)
				mi.set_surface_override_material(i, mat)
				nl.lamp_mats.append(mat)
	parent.add_child(nl)





static func _box_collider(parent: Node, bb: AABB, min_h: = 1.0, sink: StaticBody3D = null) -> StaticBody3D:
	var sb: = sink if sink else StaticBody3D.new()
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	var h: = maxf(bb.size.y, min_h)
	sh.size = Vector3(bb.size.x, h, bb.size.z)
	cs.shape = sh
	sb.add_child(cs)
	if not sink:
		parent.add_child(sb)
	var at: = Vector3(bb.get_center().x, bb.position.y + h / 2.0, bb.get_center().z)
	if sink:
		cs.global_position = at
	else:
		sb.global_position = at
	return sb


static var _hull_cache: = {}





static func _hull_collider(parent: Node, inst: Node3D, min_h: = 1.0, sink: StaticBody3D = null) -> StaticBody3D:
	var pts: = PackedVector2Array()
	var y0: = INF
	var y1: = - INF
	for mi: MeshInstance3D in meshes(inst):
		if mi.mesh == null:
			continue
		if not _hull_cache.has(mi.mesh):
			var cv: ConvexPolygonShape3D = mi.mesh.create_convex_shape(true, true)
			_hull_cache[mi.mesh] = cv.points if cv != null else PackedVector3Array()
		for v: Vector3 in _hull_cache[mi.mesh]:
			var w: = mi.global_transform * v
			pts.append(Vector2(w.x, w.z))
			y0 = minf(y0, w.y)
			y1 = maxf(y1, w.y)
	if pts.size() < 3:
		return _box_collider(parent, bounds(inst), min_h, sink)
	var hull: = Geometry2D.convex_hull(pts)

	var cen: = Vector2.ZERO
	for q in hull:
		cen += q
	cen /= maxf(hull.size(), 1)
	for i in hull.size():
		hull[i] = cen + (hull[i] - cen) * 0.88
	var h: = maxf(y1 - y0, min_h)
	var pts3: = PackedVector3Array()
	for q in hull:
		pts3.append(Vector3(q.x, y0, q.y))
		pts3.append(Vector3(q.x, y0 + h, q.y))
	var sb: = sink if sink else StaticBody3D.new()
	var cs: = CollisionShape3D.new()
	var sh: = ConvexPolygonShape3D.new()
	sh.points = pts3
	cs.shape = sh
	sb.add_child(cs)
	if not sink:
		parent.add_child(sb)
	cs.global_transform = Transform3D.IDENTITY
	return sb


static func _trunk_collider(parent: Node, base: Vector3, radius: float, height: float, sink: StaticBody3D = null) -> StaticBody3D:
	var sb: = sink if sink else StaticBody3D.new()
	var cs: = CollisionShape3D.new()
	var sh: = CylinderShape3D.new()
	sh.radius = radius
	sh.height = maxf(height, 1.5)
	cs.shape = sh
	sb.add_child(cs)
	if not sink:
		parent.add_child(sb)
	var at: = base + Vector3(0, sh.height / 2.0, 0)
	if sink:
		cs.global_position = at
	else:
		sb.global_position = at
	return sb




static func wall(parent: Node, center: Vector3, size: Vector3, sink: StaticBody3D = null) -> StaticBody3D:
	return _box_collider(parent, AABB(center - size / 2.0, size), 0.0, sink)




static func place_fit(parent: Node, id: String, target: AABB, rot_deg: = 0.0, opts: = {}) -> Node3D:
	var o: = opts.duplicate()
	o["rot"] = rot_deg
	o["scale"] = 1.0
	o.erase("collide")
	o.erase("fade")
	var inst: = place(parent, id, target.get_center(), o)
	var bb: = bounds(inst)
	var swap: = absf(fmod(absf(rot_deg), 180.0) - 90.0) < 1.0
	var sx: = target.size.x / maxf(bb.size.x, 0.001)
	var sy: = target.size.y / maxf(bb.size.y, 0.001)
	var sz: = target.size.z / maxf(bb.size.z, 0.001)
	inst.scale = Vector3(sz, sy, sx) if swap else Vector3(sx, sy, sz)
	var bb2: = bounds(inst)
	inst.global_position += target.position - bb2.position
	return inst
