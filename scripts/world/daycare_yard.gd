extends Node3D






const Daycare: = preload("res://scripts/daycare.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")

@export var radius: = 4.0


func _ready() -> void :
	if not Daycare.has_mon(Game.state.daycare):
		queue_free()
		return

	_spawn.call_deferred()


func _spawn() -> void :
	var m = Daycare.grown(Game.state.daycare, Game.state.clock_minutes)
	var c: Creature = Encounters.spawn_mon(m, get_parent(), global_position, false, Creature.Behaviour.PASSIVE)
	c.trainer_owned = true
	c.owner_name = String(Game.state.player_name).to_upper()
	c.wander_radius = radius
	c.add_to_group("npc")
	c.label.modulate = Color(1.0, 0.9, 0.6)
	c.talk_lines = PackedStringArray(["%s: %s!" % [String(m.species).to_upper(), String(m.species).substr(0, 4).to_lower()], 
		"It seems to be enjoying the yard."])
	c.refresh_label()
