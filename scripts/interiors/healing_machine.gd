extends Node3D

const Sprites: = preload("res://scripts/pokemon_sprites.gd")
@export var unit_scale: = 1.0
var playing: = false
var balls: Array[Node3D] = []
var portraits: Array[Sprite3D] = []
var lamps: Array[StandardMaterial3D] = []

func _material(color: Color, glow: = false) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.4
	return m

func _ready() -> void :
	scale = Vector3.ONE * unit_scale
	var appliance: = load("res://assets/models/center_kit/pkmncenter_machine.glb").instantiate() as Node3D
	appliance.name = "Appliance"
	appliance.scale = Vector3(1.944, 1.784, 1.392)
	add_child(appliance)
	for i in 6:
		var at: = Vector3((i % 3 - 1) * 0.52, 0.375, - 0.05 + floori(i / 3.0) * 0.35)
		var slot: = MeshInstance3D.new()
		var disc: = TorusMesh.new()
		disc.inner_radius = 0.13;disc.outer_radius = 0.15
		slot.mesh = disc
		var lamp: = _material(Color("79b5b2"), true)
		slot.material_override = lamp
		slot.position = at
		add_child(slot)
		lamps.append(lamp)
		var ball: = Node3D.new()
		ball.position = at + Vector3(0, 0.13, 0)
		add_child(ball)
		for upper in [false, true]:
			var shell: = MeshInstance3D.new()
			var sphere: = SphereMesh.new()
			sphere.radius = 0.12;sphere.height = 0.12;sphere.radial_segments = 16;sphere.rings = 8
			sphere.is_hemisphere = true
			shell.mesh = sphere
			shell.material_override = _material(Color("e34c55") if upper else Color("f5f2df"))
			if not upper: shell.rotation.z = PI
			ball.add_child(shell)
		var band: = MeshInstance3D.new()
		var ring: = TorusMesh.new()
		ring.inner_radius = 0.111;ring.outer_radius = 0.125
		ring.rings = 16;ring.ring_segments = 8
		band.mesh = ring
		band.material_override = _material(Color("30343c"))
		ball.add_child(band)
		var button: = MeshInstance3D.new()
		var dot: = SphereMesh.new()
		dot.radius = 0.032;dot.height = 0.064
		button.mesh = dot
		button.position.z = 0.117
		button.material_override = _material(Color("f5f2df"))
		ball.add_child(button)
		ball.visible = false
		balls.append(ball)
		var portrait: = Sprite3D.new()
		portrait.position = Vector3((i % 3 - 1) * 0.52, 1.12 - floori(i / 3.0) * 0.22, - 0.22)
		portrait.pixel_size = 0.0032
		portrait.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		portrait.shaded = false
		portrait.visible = false
		add_child(portrait)
		portraits.append(portrait)

func play() -> void :
	if playing: return
	playing = true
	var count: = mini(Game.party.size(), 6)
	for i in count:
		balls[i].visible = true
		balls[i].position.y = 0.775
		var tween: = create_tween()
		tween.tween_property(balls[i], "position:y", 0.505, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tween.finished
		portraits[i].texture = Sprites.icon_fitted(String(Game.party[i].species), 64, 0.95, Game.party[i].shiny)
		portraits[i].visible = true
		await get_tree().create_timer(0.12).timeout
	Game.heal_party()
	for pulse in 6:
		for i in count:
			lamps[i].emission_energy_multiplier = 2.0 if pulse % 2 == 0 else 0.4
			portraits[i].modulate = Color("c1fff1") if pulse % 2 == 0 else Color.WHITE
		await get_tree().create_timer(0.3).timeout
	for i in count:
		balls[i].visible = false
		portraits[i].visible = false
		lamps[i].emission_energy_multiplier = 0.4
		await get_tree().create_timer(0.1).timeout
	playing = false
