extends RefCounted











const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")



const BODY_SCALE: = 0.65

const REF_SUM: = 0.3


const REACH_SMALL: = 0.2
const REACH_BIG: = 0.3
const REACH_BIG_R: = 0.55


const R_MIN: = 0.15
const R_MAX: = 0.75

const IMPACT_BACK_MIN: = 0.3



static func radius(species: String) -> float:
	return clampf(PokemonSprites.footprint_m(species) * 0.5 * BODY_SCALE, R_MIN, R_MAX)



static func reach(a_radius: float) -> float:
	return lerpf(REACH_SMALL, REACH_BIG, clampf((a_radius - R_MIN) / (REACH_BIG_R - R_MIN), 0.0, 1.0))



static func contact(a_radius: float, b_radius: float) -> float:
	return a_radius + b_radius + reach(a_radius)




static func impact_back(radius_to_target: float, look_height: float) -> float:
	return maxf(IMPACT_BACK_MIN, minf(0.5 * look_height, radius_to_target))
