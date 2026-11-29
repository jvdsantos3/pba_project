extends RefCounted
class_name Flail









static func power(hp: int, max_hp: int) -> int:
	var hp_fraction: = 0
	if hp > 0 and max_hp > 0:
		hp_fraction = maxi(1, int(float(hp) * 48.0 / float(max_hp)))
	if hp_fraction <= 1:
		return 200
	if hp_fraction <= 4:
		return 150
	if hp_fraction <= 9:
		return 100
	if hp_fraction <= 16:
		return 80
	if hp_fraction <= 32:
		return 40
	return 20






static func visual_k(power: int) -> float:
	if power <= 20:
		return 0.55
	if power <= 40:
		return 0.55 + 0.45 * float(power - 20) / 20.0
	return minf(1.8, 1.0 + 0.8 * float(power - 40) / 110.0)



static func turns(power: int) -> int:
	return 2 if power > 40 else 1
