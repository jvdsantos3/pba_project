extends SceneTree
# Simulates 10 minutes of the title sky and reports how the rare flyers behave.
func _initialize() -> void:
	var sky = load("res://scripts/front/title_sky.gd").new()
	root.add_child(sky)
	await process_frame
	var max_rare := 0
	var first_rare := -1.0
	var rare_spawns := []
	var seen_ids := {}
	var t := 0.0
	var species := {}
	while t < 600.0:
		sky._process(0.25)
		t += 0.25
		var rare_now := 0
		for f in sky._flyers:
			species[f.sp] = true
			if f.rare:
				rare_now += 1
				var id: int = f.node.get_instance_id()
				if not seen_ids.has(id):
					seen_ids[id] = true
					rare_spawns.append("%s@%ds" % [f.sp, int(t)])
					if first_rare < 0.0:
						first_rare = t
		max_rare = maxi(max_rare, rare_now)
	print("SKY species=", species.keys())
	print("SKY rare_spawns=", rare_spawns)
	print("SKY first_rare=", first_rare, " max_rare_on_screen=", max_rare)
	quit(0)
