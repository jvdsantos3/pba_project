extends RefCounted





const TYPES: = ["fighting", "flying", "poison", "ground", "rock", "bug", "ghost", "steel", 
	"fire", "water", "grass", "electric", "psychic", "ice", "dragon", "dark"]

const PHYSICAL: = ["fighting", "flying", "poison", "ground", "rock", "bug", "ghost", "steel"]

const ORDER: = ["hp", "atk", "def", "spe", "spa", "spd"]


static func of(ivs: Dictionary) -> Dictionary:
	var type_bits: = 0
	var power_bits: = 0
	for i in ORDER.size():
		var v: = int(ivs.get(ORDER[i], 0))
		type_bits |= (v & 1) << i
		power_bits |= ((v & 2) >> 1) << i
	var type: String = TYPES[(15 * type_bits) / 63]
	return {"type": type, "power": (40 * power_bits) / 63 + 30, 
		"category": "physical" if type in PHYSICAL else "special"}
