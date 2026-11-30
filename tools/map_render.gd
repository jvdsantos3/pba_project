extends Node
# Renders a top-down picture of one or more zones (orthographic camera) into a PNG.
# usage: godot --path . res://tools/map_render.tscn -- <out.png> <x0,z0,x1,z1 in metres> <px per metre> <zone_id> [<zone_id>...] [--collide=<mask.png>]
# --collide also probes the physics world with a player-sized capsule every half metre and writes a mask image
# (one pixel per 0.5 m; red channel = solid, green channel = water) of where the player cannot walk.
const CELL := 0.5
const SOLID_MASK := 1
const WATER_MASK := 8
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
	var collide_out := ""
	for i in range(3, args.size()):
		if (args[i] as String).begins_with("--collide="):
			collide_out = (args[i] as String).substr(10)
			continue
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
	if collide_out != "":
		await _probe(vp, world.get_world_3d(), x0, z0, x1, z1, collide_out)
	print("MAP wrote ", out, " ", vp.size)
	get_tree().quit(0)


func _strip_effects(n: Node) -> void:
	for c in n.get_children():
		var sc = c.get_script()
		if sc != null and String(sc.resource_path).get_file() in ["sun_shaft.gd", "cloud_shadow.gd", "fireflies.gd", "lamp_fireflies.gd", "falling_leaves.gd", "night_lights.gd"]:
			c.queue_free()
		else:
			_strip_effects(c)


func _probe(vp: SubViewport, world3d: World3D, x0: float, z0: float, x1: float, z1: float, path: String) -> void:
	for i in 90:                                  # let the world builder finish its colliders
		await get_tree().physics_frame
	var space := world3d.direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collide_with_areas = false
	var w := int(ceil((x1 - x0) / CELL))
	var h := int(ceil((z1 - z0) / CELL))
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for j in h:
		for i in w:
			q.transform = Transform3D(Basis(), Vector3(x0 + (i + 0.5) * CELL, 1.3, z0 + (j + 0.5) * CELL))
			q.collision_mask = SOLID_MASK
			var solid := not space.intersect_shape(q, 1).is_empty()
			q.collision_mask = WATER_MASK
			var water := not space.intersect_shape(q, 1).is_empty()
			img.set_pixel(i, j, Color(1.0 if solid else 0.0, 1.0 if water else 0.0, 0.0))
	img.save_png(path)
	print("MAP collision mask ", path, " ", img.get_size())
