extends RefCounted






const FLAG_DONE: = "gyarados_done"
const FLAG_SEEN: = "cape_scene_seen"
const FLAG_TICKET: = "cape_ticket_given"
const STATIC_UID: = "r25_gyarados"
const FLAG_RESULT: = "cape_result"
const FLAG_PARTY_BEFORE: = "cape_party_before"
const FLAG_ASKED: = "cape_asked"



static func is_done(flags: Dictionary) -> bool:
	return bool(flags.get(FLAG_DONE, false)) or bool(flags.get("bill_helped", false))



static func normalize_flags(flags: Dictionary) -> void :
	if flags.get("bill_helped", false):
		flags[FLAG_DONE] = true
		flags[FLAG_SEEN] = true
		flags[FLAG_TICKET] = true
		flags[FLAG_ASKED] = true




static func outcome(result: String) -> String:
	match result:
		"won":
			return "misty_catches"
		"caught":
			return "player_caught"
	return "retry"




static func newest_caught(party_before: int, party: Array, box: Array) -> Dictionary:
	if party.size() > party_before:
		return {"from": "party", "index": party.size() - 1}
	return {"from": "box", "index": box.size() - 1}
