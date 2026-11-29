class_name Prewarm
extends Node





const AsyncAssets: = preload("res://scripts/async_assets.gd")

signal progressed(f: float)

signal finished




const SHADERS: = [
	"res://shaders/giovanni_floor.gdshader", 
	"res://shaders/gym_flame.gdshader", 
	"res://shaders/boulder.gdshader", 
	"res://shaders/cliff_earth.gdshader", 
	"res://shaders/cloud_shadow.gdshader", 
	"res://shaders/firefly.gdshader", 
	"res://shaders/lamp_fireflies.gdshader", 
	"res://shaders/flame_jet.gdshader", 
	"res://shaders/hyper_groove.gdshader", 
	"res://shaders/quake_ground.gdshader", 
	"res://shaders/substitute_cloth.gdshader", 
	"res://shaders/hyper_plasma.gdshader", 
	"res://shaders/floor_mist.gdshader", 
	"res://shaders/ground.gdshader", 
	"res://shaders/hgss_foliage.gdshader", 
	"res://shaders/tree_card_transparent.gdshader", 
	"res://shaders/hgss_lamp_glow.gdshader", 
	"res://shaders/interior_surface.gdshader", 
	"res://shaders/legendary_aura.gdshader", 
	"res://shaders/path_organic.gdshader", 
	"res://shaders/paving.gdshader", 
	"res://shaders/garden_water.gdshader", 
	"res://shaders/garden_stone.gdshader", 
	"res://shaders/street_banner.gdshader", 
	"res://shaders/flower_petals.gdshader", 
	"res://shaders/pallet_lamp.gdshader", 
	"res://shaders/prop_stylize.gdshader", 
	"res://shaders/rock_foam.gdshader", 
	"res://shaders/sand_floor.gdshader", 
	"res://shaders/silph_aftermath.gdshader", 
	"res://shaders/silph_city.gdshader", 
	"res://shaders/silph_containment.gdshader", 
	"res://shaders/silph_floor.gdshader", 
	"res://shaders/silph_lab_fog.gdshader", 
	"res://shaders/silph_structure.gdshader", 
	"res://shaders/sprite_water_foam.gdshader", 
	"res://shaders/stat_down.gdshader", 
	"res://shaders/sun_shaft.gdshader", 
	"res://shaders/swim_wake.gdshader", 
	"res://shaders/tower_ground.gdshader", 
	"res://shaders/water.gdshader", 
	"res://shaders/water_beam.gdshader", 
	"res://shaders/water_reflection.gdshader", 
]




const CANVAS_SHADERS: = [
	"res://shaders/dragon_breath.gdshader", 
	"res://shaders/heat_volume.gdshader", 
	"res://shaders/silhouette_canvas.gdshader", 
	"res://shaders/status_outline.gdshader", 
]
const UNWARMED: = ["res://shaders/silph_sky.gdshader"]



const INLINE_SHADERS: = [
	["res://scripts/world/post_fx.gd", "SHADER"], 
	["res://scripts/world/buoy.gd", "STRIPES"], 
	["res://scripts/interiors/lava_plane.gd", "SHADER"], 
	["res://scripts/vfx_teleport_discs.gd", "BEAM_SHADER"], 
]


const WARM_SCENES: = [
	"res://scenes/interiors/pallet_town_interiors.tscn", 
	"res://scenes/interiors/pallet/Bedroom.tscn", 
	"res://scenes/interiors/pallet/PlayerHouse.tscn", 
	"res://scenes/world/overworld.tscn", 
	"res://scenes/world/zones/pallet_town.tscn", 
	"res://scenes/world/zones/route_1.tscn", 
]

const SHADER_FRACTION: = 0.1
const GRID_COLS: = 6
const GRID_SPACING: = 2.2




static var _kept: = {}
static var _released: = false




static func release() -> void :
	_kept.clear()
	_released = true



static func wanted() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_editor_hint()



func start() -> void :
	progressed.emit(0.0)
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx != null:
		await vfx.prepare_shared()
	var _p1: = Time.get_ticks_usec()
	await _warm_shader_zoo()
	P1Prof.span("boot prewarm shader zoo", Time.get_ticks_usec() - _p1)
	progressed.emit(SHADER_FRACTION)
	await _preload_scenes()
	progressed.emit(1.0)
	finished.emit()





func _warm_shader_zoo() -> void :
	var vp: = SubViewport.new()


	vp.size = Vector2i(64, 64)
	vp.msaa_3d = get_viewport().msaa_3d
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env: = WorldEnvironment.new()
	env.environment = await AsyncAssets.resource("res://resources/look/overworld_env.tres")
	vp.add_child(env)
	var light: = DirectionalLight3D.new()
	light.shadow_enabled = true
	vp.add_child(light)
	var camera: = Camera3D.new()
	var shaders: Array = []
	for path in SHADERS + CANVAS_SHADERS:
		shaders.append( await AsyncAssets.resource(path))
	shaders.append_array(_inline_shaders())
	var rows: = int(ceil(float(shaders.size()) / GRID_COLS))

	camera.position = Vector3(0.0, 0.0, 16.0)
	camera.current = true
	vp.add_child(camera)


	var img: = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var white: = ImageTexture.create_from_image(img)
	var arena_script: GDScript = load("res://scripts/battle_arena.gd")
	await arena_script.prepare()
	if not arena_script.uses_quad():
		var arena: Node3D = arena_script.new()
		vp.add_child(arena)
		arena._build_decal(Vector2(4, 3), Color.WHITE)
		arena._decal.modulate = Color.WHITE
	var canvas_n: = 0
	for i in shaders.size():
		var shader: Shader = shaders[i]
		var mat: = ShaderMaterial.new()
		mat.shader = shader
		for u in shader.get_shader_uniform_list():
			if u.get("hint") == PROPERTY_HINT_RESOURCE_TYPE and u.get("hint_string") == "Texture2D":
				mat.set_shader_parameter(u.get("name"), white)
		if shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			var rect: = ColorRect.new()
			rect.size = Vector2(8, 8)
			rect.position = Vector2((canvas_n % 6) * 10, (canvas_n / 6) * 10)
			rect.material = mat
			vp.add_child(rect)
			canvas_n += 1
			continue
		var mesh: = QuadMesh.new()
		mesh.size = Vector2(2.0, 2.0)
		mesh.material = mat
		var mi: = MeshInstance3D.new()
		mi.mesh = mesh
		var col: = i % GRID_COLS
		var row: = i / GRID_COLS
		mi.position = Vector3(
			(col - (GRID_COLS - 1) * 0.5) * GRID_SPACING, 
			(row - (rows - 1) * 0.5) * - GRID_SPACING, 
			0.0)
		vp.add_child(mi)
		await get_tree().process_frame

	var picnic_script: GDScript = load("res://scripts/world/picnic.gd")
	await picnic_script.prepare_assets()
	var picnic: Node3D = picnic_script.new()
	picnic.process_mode = Node.PROCESS_MODE_DISABLED
	vp.add_child(picnic)
	picnic.rotation.x = PI * 0.5
	picnic._build_prop()
	for i in picnic_script.BERRY_SPRITES.size():
		picnic._prop.add_child(picnic._make_berry(i, picnic_script.BERRY_SPRITES.size()))
	var capture_script: GDScript = load("res://scripts/capture_fx.gd")
	var ball: Node3D = capture_script.make_ball("poke_ball")
	vp.add_child(ball)
	ball.position = Vector3(3, 0, 1)

	var backdrop: = MeshInstance3D.new()
	var bq: = QuadMesh.new()
	bq.size = Vector2(2, 2)
	backdrop.mesh = bq
	backdrop.material_override = (load("res://scripts/world/world_builder.gd") as GDScript).backdrop_material(white)
	backdrop.position = Vector3(0, -3, 1)
	vp.add_child(backdrop)
	var reveal: = Sprite3D.new()
	reveal.texture = picnic_script._assets["res://assets/sprites/picnic/cooking/basket_cooking.png"]
	reveal.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	reveal.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	reveal.shaded = false
	reveal.position = Vector3(-3, 0, 1)
	vp.add_child(reveal)

	var fading: = reveal.duplicate() as Sprite3D
	fading.shaded = true
	fading.transparency = 0.5
	fading.position.y = 1.0
	vp.add_child(fading)
	var tag: = Label3D.new()
	tag.text = "PIKACHU Lv10"
	tag.font_size = 40
	tag.outline_size = 12
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.transparency = 0.5
	tag.position = Vector3(0, 2, 1)
	vp.add_child(tag)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.queue_free()




func _preload_scenes() -> void :
	var total: = float(WARM_SCENES.size())
	for i in WARM_SCENES.size():
		var path: String = WARM_SCENES[i]
		if ResourceLoader.load_threaded_request(path) != OK:
			progressed.emit(SHADER_FRACTION + (1.0 - SHADER_FRACTION) * (i + 1.0) / total)
			continue
		var prog: Array = []
		while true:
			var st: = ResourceLoader.load_threaded_get_status(path, prog)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			progressed.emit(SHADER_FRACTION + (1.0 - SHADER_FRACTION) * (i + (float(prog[0]) if not prog.is_empty() else 0.0)) / total)
			await get_tree().process_frame
		var res: = ResourceLoader.load_threaded_get(path)
		if res and not _released:
			_kept[path] = res
		progressed.emit(SHADER_FRACTION + (1.0 - SHADER_FRACTION) * (i + 1.0) / total)




static func _inline_shaders() -> Array:
	var out: Array = []
	for e in INLINE_SHADERS:
		var src = (load(e[0]) as GDScript).get_script_constant_map().get(e[1])

		out.append(preload("res://scripts/perf/shader_cache.gd").of(src) if src is String else src)
	out.append(preload("res://scripts/perf/shader_cache.gd").of((load("res://shaders/heat_volume.gdshader") as Shader).code.replace("render_mode unshaded;", "render_mode unshaded, blend_add;")))
	return out
