extends Node3D


@export var items: PackedStringArray = ["potion", "super_potion", "antidote", "poke_ball", "paralyze_heal"]
class IconStrip extends Node2D:
	const UI: = preload("res://scripts/ui/ui_draw.gd")
	var ids: PackedStringArray
	func _draw() -> void :
		for i in ids.size(): UI.item_icon(self, ids[i], Rect2(i * 32, 0, 32, 32))

func _ready() -> void :
	var viewport: = SubViewport.new()
	viewport.size = Vector2i(32 * items.size(), 32)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var strip: = IconStrip.new()
	strip.ids = items
	viewport.add_child(strip)

	await get_tree().process_frame
	var room: = get_parent()
	var shelves: Array[Node3D] = []
	for id in ["WallShelfW", "WallShelfE", "IslandA", "IslandB"]:
		var shelf: = room.get_node("Props/" + id) as Node3D
		shelves.append(shelf)
		for mesh in shelf.find_children("*", "MeshInstance3D", true, false):
			mesh.create_trimesh_collision()
			for body in mesh.get_children():
				if body is StaticBody3D:
					body.collision_layer = 16
					body.collision_mask = 0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space: = get_world_3d().direct_space_state
	var index: = 0
	for shelf in shelves:
		var wall: = String(shelf.name).begins_with("Wall")
		var factor: = 1.0 if room.name != "PokeMart" else float(room.get_node("Room").size.x) / 11.0
		for tier in 3:
			for side in ([1] if wall else [-1, 1]):
				for col in (4 if wall else 5):
					var offset: = Vector3((col - 1.5) * 0.33, 0, 0.17) if wall else Vector3(side * 0.23, 0, (col - 2) * 0.29)
					var y: float = [0.34, 0.64, 0.94][tier] if wall else [0.16, 0.37, 0.6][tier]
					var at: = shelf.global_position + offset * factor
					var hit: = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * (y + 0.12) * factor, at + Vector3.UP * (y - 0.16) * factor, 16))
					if hit.is_empty() or hit.normal.y < 0.65: continue
					var sprite: = Sprite3D.new()
					var texture: = AtlasTexture.new()
					texture.atlas = viewport.get_texture()
					texture.region = Rect2((index % items.size()) * 32, 0, 32, 32)
					sprite.texture = texture
					sprite.pixel_size = 0.006 * factor
					sprite.centered = false
					sprite.offset = Vector2(-16, 0)
					sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					sprite.no_depth_test = false
					add_child(sprite)
					sprite.global_position = hit.position + Vector3.UP * 0.003
					index += 1
	set_meta("stock_count", index)
