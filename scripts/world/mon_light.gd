class_name MonLight
extends OmniLight3D






const BY_SPECIES: = {
	"Charmander": {"color": Color(1.0, 0.58, 0.2), "energy": 1.5, "range": 6.5, "flicker": 0.4, "height": 0.5}, 
	"Charmeleon": {"color": Color(1.0, 0.56, 0.2), "energy": 1.8, "range": 7.5, "flicker": 0.38, "height": 0.7}, 
	"Charizard": {"color": Color(1.0, 0.62, 0.26), "energy": 2.2, "range": 9.0, "flicker": 0.34, "height": 1.1}, 
}

const DEFAULT_HEIGHT: = 0.6



static func light_for(species: String) -> Dictionary:
	return BY_SPECIES.get(species, {})



static func attach(body: Node3D, species: String) -> void :
	var spec: = light_for(species)
	if spec.is_empty() or body.has_node("MonLight"):
		return
	var l: = MonLight.new()
	l.name = "MonLight"
	l.light_color = spec["color"]
	l.light_energy = spec["energy"]
	l.omni_range = spec["range"]
	l.base_energy = spec["energy"]
	l.flicker = spec["flicker"]
	l.shadow_enabled = false
	l.position = Vector3(0, spec.get("height", DEFAULT_HEIGHT), 0)
	body.add_child(l)


@export var base_energy: = 1.5
@export var flicker: = 0.3
var _t: = 0.0


func _process(delta: float) -> void :

	_t += delta
	var f: = 1.0 + sin(_t * 7.3) * flicker * 0.5 + sin(_t * 17.9 + 1.7) * flicker * 0.25
	light_energy = maxf(0.05, base_energy * f + randf_range(-0.04, 0.04) * base_energy)
