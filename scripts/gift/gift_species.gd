extends RefCounted



const Dex: = preload("res://scripts/dex.gd")
const STARTERS: = ["Bulbasaur", "Charmander", "Squirtle"]
const LEGENDARIES: = ["Articuno", "Zapdos", "Moltres", "Mewtwo", "Mew"]
const GIFT_LEVEL: = 5


static func allowed(kind: String) -> Array:
	if kind == "starter":
		return STARTERS.duplicate()
	if kind != "any":
		return []
	var evolved: = {}
	var all: Array = Dex.all_species()
	for sp in all:
		for b in Dex.evolutions(String(sp)):
			evolved[String(b.get("into", ""))] = true
	var out: Array = []
	for sp in all:
		var n: = String(sp)
		if not evolved.has(n) and not LEGENDARIES.has(n):
			out.append(n)
	out.sort()
	return out
