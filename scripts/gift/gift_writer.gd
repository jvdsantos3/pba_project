extends RefCounted



const SaveGameScript: = preload("res://scripts/state/save_game.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const GameStateScript: = preload("res://scripts/state/game_state.gd")
const Species: = preload("res://scripts/gift/gift_species.gd")



static func can_write(i: int) -> bool:
	var st: Dictionary = SaveGameScript.peek_slot(i).get("state", {})
	if st.is_empty():
		return false
	return st.get("party", []).size() < GameStateScript.PARTY_CAPACITY\
	or st.get("box", []).size() < GameStateScript.BOX_CAPACITY



static func add(i: int, species: String) -> Dictionary:
	var d: = SaveGameScript.peek_slot(i)
	if d.is_empty():
		return {"ok": false, "text": "That save can't be opened."}
	var st = GameStateScript.new()
	st.from_dict(d.get("state", {}))
	var m = MonScript.create(species, Species.GIFT_LEVEL, null, true)
	m.owner = "player"
	m.met_level = m.level
	m.met_zone = "gift"
	m.ensure_ot_id(st.trainer_id, st.player_name)
	var where: = "party"
	if st.party.size() < GameStateScript.PARTY_CAPACITY:
		st.party.append(m)
	elif st.box.size() < GameStateScript.BOX_CAPACITY:
		st.box.append(m)
		where = "box"
	else:
		return {"ok": false, "text": "Your party and PC are full."}
	st.mark_caught(species)
	d["state"] = st.to_dict()
	var prev: = SaveGameScript.slot
	SaveGameScript.set_slot(i)
	var ok: = SaveGameScript.write(d)
	SaveGameScript.set_slot(prev)
	if not ok:
		return {"ok": false, "text": "The save could not be written."}
	return {"ok": true, "where": where, 
		"text": "Shiny %s was sent to your %s." % [species.to_upper(), "party" if where == "party" else "PC"]}
