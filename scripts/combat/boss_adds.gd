extends RefCounted






static func due(spec: Dictionary, hp: int, max_hp: int, fired: bool) -> bool:
	if fired or max_hp <= 0 or hp <= 0:
		return false
	return float(hp) <= float(spec.get("at_hp", 0.5)) * float(max_hp)


static func valid(spec: Dictionary) -> bool:
	var at_hp: = float(spec.get("at_hp", 0.5))
	var level: = int(spec.get("level", 0))
	return String(spec.get("species", "")) != "" and level >= 1 and level <= 100 and at_hp > 0.0 and at_hp <= 1.0
