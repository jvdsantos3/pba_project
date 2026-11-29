extends "res://scripts/npc.gd"



const Mon: = preload("res://scripts/stats/mon.gd")
const CreatureDef: = preload("res://scripts/creature.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")

var partners: Array[Node3D] = []
var _next_strike: = 0.5
var _turn: = 0


func _ready() -> void :
	super ()
	for species in ["Hitmonchan", "Hitmonlee"]:
		await PokemonSprites.prepare_species(species)
		if not is_inside_tree():
			return
		var i: = partners.size()
		var at: = Vector3(311 + i * 2, global_position.y, -442)
		var body: = Encounters.spawn_mon(Mon.create(species, 16), self, at, false)
		body.name = species + "Training"
		body.mode = CreatureDef.Mode.IDLE
		body.facing = Vector3.RIGHT if i == 0 else Vector3.LEFT
		body.label.visible = false
		body.collision_layer = 0
		body.collision_mask = 0
		Creatures.remove(body)
		partners.append(body)


func _process(delta: float) -> void :
	if partners.size() < 2:
		return
	var practicing: = not Battle.in_battle and not Battle.is_spar()
	for body in partners:
		body.visible = practicing
		if practicing:
			body._pmd_tick(delta)
	if not practicing:
		return
	_next_strike -= delta
	if _next_strike <= 0.0:
		partners[_turn]._pmd_play("Punch" if _turn == 0 else "Kick", true)
		_turn = 1 - _turn
		_next_strike = 1.1
