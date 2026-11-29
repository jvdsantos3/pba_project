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
	# Dragonite must draw above every flyer layer and below the near clouds
	var hero_i: int = sky._hero_layer.get_index()
	var top_flyer_i := -1
	for l in sky._flyer_layers:
		top_flyer_i = maxi(top_flyer_i, l.get_index())
	var near_clouds_i: int = (sky._cloud_strips[sky._cloud_strips.size() - 1][0] as Control).get_index()
	print("SKY hero_above_flyers=", hero_i > top_flyer_i, " hero_below_near_clouds=", hero_i < near_clouds_i)
	quit(0)
