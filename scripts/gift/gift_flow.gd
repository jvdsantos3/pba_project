extends Node




const Server: = preload("res://scripts/gift/gift_server.gd")
const Writer: = preload("res://scripts/gift/gift_writer.gd")
const Species: = preload("res://scripts/gift/gift_species.gd")
const NameEntry: = preload("res://scripts/ui/kit/pk_name_entry.gd")
const SaveGameScript: = preload("res://scripts/state/save_game.gd")

const PAGE: = 7
const ERRORS: = {
	"bad_code": "That code isn't valid.", 
	"used": "That code has already been used.", 
	"bad_species": "That Pokémon can't be chosen with this code.", 
	"slow_down": "Too many wrong codes. Try again in an hour.", 
	"offline": "Could not reach the gift server. Try again later.", 
}

var dialog: Node



func run() -> void :
	var slot: = await _pick_slot()
	if slot < 0:
		return
	var code: = await _ask_code()
	if code == "":
		return
	var c: = await Server.check(code)
	if not c.ok:
		await dialog.say("", [ERRORS.get(c.error, "Something went wrong.")])
		return
	var species: = await _pick_species(Species.allowed(String(c.kind)))
	if species == "":
		return
	var sure: String = await dialog.ask_choice("", "Send a shiny %s to SLOT %d?\nThis can't be undone." % [species.to_upper(), slot + 1], 
		[{"id": "yes", "label": "YES"}, {"id": "no", "label": "NO"}])
	if sure != "yes":
		return
	if not Writer.can_write(slot):
		await dialog.say("", ["That save can't take another Pokémon. The code was not used."])
		return
	var r: = await Server.redeem(code, species)
	if not r.ok:
		await dialog.say("", [ERRORS.get(r.error, "Something went wrong.")])
		return
	var w: = Writer.add(slot, species)
	await dialog.say("", [w.text])


func _pick_slot() -> int:
	var items: Array = []
	for i in SaveGameScript.SLOTS:
		var d: = SaveGameScript.peek_slot(i)
		var label: = "SLOT %d  (empty)" % (i + 1)
		if not d.is_empty():
			var rows: = SaveGameScript.summary_rows(d)
			label = "SLOT %d  %s  %s" % [i + 1, rows[0][1], rows[1][1]]
		items.append({"id": str(i), "label": label, "disabled": not Writer.can_write(i)})
	items.append({"id": "back", "label": "CANCEL"})
	var id: String = await dialog.ask_choice("", "Which save gets the gift?", items)
	return -1 if id == "" or id == "back" else int(id)



func _ask_code() -> String:
	var entry: = NameEntry.new()
	entry.position = Vector2(40, 380)
	get_parent().add_child(entry)
	var code: String = await entry.ask_code("GIFT CODE", Server.ALPHABET, Server.CODE_LEN)
	entry.queue_free()
	return code



func _pick_species(list: Array) -> String:
	var page: = 0
	var pages: = int(ceil(list.size() / float(PAGE)))
	while true:
		var items: Array = []
		for sp in list.slice(page * PAGE, (page + 1) * PAGE):
			items.append({"id": "sp:" + String(sp), "label": String(sp).to_upper()})
		if pages > 1:
			items.append({"id": "next", "label": "NEXT PAGE  (%d/%d)" % [page + 1, pages]})
		items.append({"id": "back", "label": "CANCEL"})
		var id: String = await dialog.ask_choice("", "Choose your shiny.", items)
		if id == "" or id == "back":
			return ""
		if id == "next":
			page = (page + 1) % pages
			continue
		return id.substr(3)
	return ""
