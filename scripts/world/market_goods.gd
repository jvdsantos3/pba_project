extends RefCounted

static func place(stall: Node3D, stock: String, face_north: = false) -> void :
	var names: = ["berry_oran", "berry_pecha", "berry_cheri"] if stock == "berries" else ["ingredients/honey", "ingredients/bitter_herbs", "berry_pinap"]
	var wood: = StandardMaterial3D.new()
	wood.albedo_color = Color("795335")
	wood.roughness = 1.0
	for i in 3:
		var tray: = MeshInstance3D.new()
		tray.name = "StockTray" + str(i)
		var box: = BoxMesh.new()
		box.size = Vector3(0.15, 0.025, 0.12)
		tray.mesh = box
		tray.material_override = wood
		tray.position = Vector3((i - 1) * 0.21, 0.455, 0.19)
		stall.add_child(tray)
		for j in 3:
			var card: = MeshInstance3D.new()
			var mesh: = QuadMesh.new()
			mesh.size = Vector2(0.085, 0.085)
			card.mesh = mesh
			var mat: = StandardMaterial3D.new()
			mat.albedo_texture = load("res://assets/sprites/picnic/" + names[i] + ".png")
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			card.material_override = mat
			card.position = Vector3((j - 1) * 0.035, 0.045, (j % 2) * 0.018)
			card.rotation.x = deg_to_rad(-35)
			if face_north:
				card.rotation.y = - stall.rotation.y
			tray.add_child(card)
