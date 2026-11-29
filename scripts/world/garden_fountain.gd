extends Node3D


func _ready() -> void :
	var water: = MeshInstance3D.new()
	var disc: = CylinderMesh.new()
	disc.top_radius = 0.365
	disc.bottom_radius = 0.365
	disc.height = 0.008
	disc.radial_segments = 8
	water.mesh = disc
	water.position.y = 0.235
	var mat: = ShaderMaterial.new()
	mat.shader = preload("res://shaders/garden_water.gdshader")
	water.material_override = mat
	add_child(water)
	var jet: = MeshInstance3D.new()
	var stream: = CylinderMesh.new()
	stream.top_radius = 0.009
	stream.bottom_radius = 0.018
	stream.height = 0.19
	stream.radial_segments = 8
	jet.mesh = stream
	jet.position.y = 0.475
	jet.material_override = mat
	add_child(jet)
