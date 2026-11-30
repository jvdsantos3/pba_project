extends Node
# Renders a top-down picture of one or more zones (orthographic camera) into a PNG.
# usage: godot --path . res://tools/map_render.tscn -- <out.png> <x0,z0,x1,z1 in metres> <px per metre> <zone_id> [<zone_id>...]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var box := (args[1] as String).split(",")
	var x0 := float(box[0]); var z0 := float(box[1]); var x1 := float(box[2]); var z1 := float(box[3])
	var ppm := float(args[2])
	var vp := SubViewport.new()
	vp.size = Vector2i(int((x1 - x0) * ppm), int((z1 - z0) * ppm))
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var world_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for i in range(3, args.size()):
		for z in world_cfg.zones:
			if z.id == args[i]:
				var inst: Node = (load(z.scene) as PackedScene).instantiate()
				world.add_child(inst)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.62, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.75
	env.fog_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 1.25
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = z1 - z0
	cam.near = 1.0
	cam.far = 400.0
	cam.position = Vector3((x0 + x1) / 2.0, 150.0, (z0 + z1) / 2.0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	world.add_child(cam)
	cam.current = true
	for i in 60:
		await get_tree().process_frame
	_strip_effects(world)                   # light shafts are volumetric glows that wash out a top-down view
	for i in 30:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(out)
	print("MAP wrote ", out, " ", vp.size)
	get_tree().quit(0)


func _strip_effects(n: Node) -> void:
	for c in n.get_children():
		var sc = c.get_script()
		if sc != null and String(sc.resource_path).get_file() in ["sun_shaft.gd", "cloud_shadow.gd", "fireflies.gd", "lamp_fireflies.gd", "falling_leaves.gd", "night_lights.gd"]:
			c.queue_free()
		else:
			_strip_effects(c)
