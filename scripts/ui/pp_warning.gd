class_name PpWarning
extends RefCounted






enum {OK, LOW, REST}



static func pp_ratio(pp: float, pp_base: float) -> float:
	return clampf(pp / maxf(pp_base, 1.0), 0.0, 1.0)




static func state(pp: float, pp_base: float, costs: Array) -> int:
	if pp <= 0.0:
		return REST
	var min_cost: = INF
	var max_cost: = 0.0
	for c in costs:
		var cost: = float(c)
		if cost > 0.0:
			min_cost = minf(min_cost, cost)
			max_cost = maxf(max_cost, cost)
	if not is_inf(min_cost) and pp < min_cost:
		return REST
	if pp <= pp_base * 0.4 or pp < 2.0 * max_cost:
		return LOW
	return OK
