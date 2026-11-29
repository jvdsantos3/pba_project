extends RefCounted




const Mon: = preload("res://scripts/stats/mon.gd")
const EVENTS: = ["rh_eevee", "coin_case", "coin_clerk", "coin_gift_fisher", "coin_gift_scientist", "coin_gift_gentleman", 
	"prize_mons", "prize_clerk_other"]


const PRIZE_MONS: = [["abra", "Abra", 9, 180], ["clefairy", "Clefairy", 8, 500], ["dratini", "Dratini", 18, 2800], 
	["scyther", "Scyther", 25, 5500], ["porygon", "Porygon", 26, 9999]]

const GIFTS: = {
	"coin_gift_fisher": [10, "got_10_coins_gambler", "Received10CoinsFromMan"], 
	"coin_gift_scientist": [20, "got_20_coins_gambler", "Received20CoinsFromNiceGuy"], 
	"coin_gift_gentleman": [20, "got_20_coins_gambler_2", "Received20CoinsFromMan"], 
}


static func has_case() -> bool:
	return Game.item_count("coin_case") > 0


static func run(story: Node, npc: Node3D, event: String) -> void :
	await story.begin(false)
	match event:
		"coin_case":
			await _coin_case(story)
		"coin_clerk":
			await _coin_clerk(story)
		"coin_gift_fisher", "coin_gift_scientist", "coin_gift_gentleman":
			await _gift(story, event)
		"prize_mons":
			await _prize_mons(story)
		"prize_clerk_other":
			await _prize_other(story)
		"rh_eevee":
			await _hideout_eevee(story)
	story.end()


static func _coin_case(story: Node) -> void :
	if Game.flags.get("got_coin_case", false):
		return
	Game.flags["got_coin_case"] = true
	Game.add_item("coin_case", 1)
	Audio.jingle(story.receive_jingle("coin_case"))
	await story.say("", ["{PLAYER} received a COIN CASE\nfrom the man."])


static func _coin_clerk(story: Node) -> void :
	var who: = "Clerk"
	var pick: String = await story.ask_choice(who, "Do you need some game COINS?\nWould you like to buy some?\n(You have ₽%d.)" % Game.state.money, [
		{"id": "50", "label": "50 COINS   ₽1000"}, {"id": "500", "label": "500 COINS   ₽10000"}, {"id": "", "label": "NO THANKS"}])
	if pick == "":
		await story.say(who, ["No?\nPlease come play sometime!"])
		return
	var n: = int(pick)
	var cost: = n * 20
	if not has_case():
		await story.say(who, ["Oh, I'm sorry.\nYou don't have a COIN CASE."])
	elif Game.state.coins + n > Game.state.MAX_COINS:
		await story.say(who, ["Whoops!\nYour COIN CASE is full."])
	elif Game.state.money < cost:
		await story.say(who, ["You can't afford the COINS."])
	else:
		Game.state.money -= cost
		Game.state.add_coins(n)
		Audio.play("sfx/world/item_pickup")
		await story.say(who, ["Thank you.\nHere are your COINS!"])


static func _gift(story: Node, event: String) -> void :
	var g: Array = GIFTS[event]
	if Game.flags.get(g[1], false):
		return
	if not has_case():
		await story.say("", ["Oops!\nDon't have the COIN CASE!"])
		return
	if Game.state.coins + g[0] > Game.state.MAX_COINS:
		return
	Game.flags[g[1]] = true
	Game.state.add_coins(g[0])
	Audio.jingle("music/item_get")
	await story.say("", ["{PLAYER} received %d COINS\nfrom %s." % [g[0], "the nice guy" if event.ends_with("scientist") else "the man"]])


static func _prize_mons(story: Node) -> void :
	if not has_case():
		return
	var items: Array = []
	for p in PRIZE_MONS:
		items.append({"id": p[0], "label": "%s   %d" % [String(p[1]).to_upper(), p[3]]})
	items.append({"id": "", "label": "NO THANKS"})
	var pick: String = await story.ask_choice("Clerk", "Which prize would you like?\n(You have %d COINS.)" % Game.state.coins, items)
	if pick == "":
		return
	var prize: Array = PRIZE_MONS.filter( func(p): return p[0] == pick)[0]
	if not await story.ask("Clerk", "So, you want the %s?" % String(prize[1]).to_upper()):
		return
	if Game.state.coins < prize[3]:
		await story.say("Clerk", ["Sorry, you'll need more COINS\nthan that."])
		return
	var mon = Mon.create(prize[1], prize[2])
	mon.owner = "player"
	mon.met_level = mon.level
	mon.met_zone = SaveGame.location_name()
	Game.state.coins -= prize[3]
	var to_box: bool = Game.party.size() >= Game.MAX_PARTY
	if to_box:
		Game.state.box.append(mon)
	else:
		Game.party.append(mon)
	Game.state.mark_caught(prize[1])
	Game.party_changed.emit()
	Audio.jingle("music/item_get")
	await story.say("", ["{PLAYER} obtained %s!" % String(prize[1]).to_upper()] + (["%s was sent to the PC." % String(prize[1]).to_upper()] if to_box else []))





static func _prize_other(_story: Node) -> void :
	pass



static func _hideout_eevee(story: Node) -> void :
	if Game.flags.get("got_hideout_eevee", false):
		return
	Game.flags["got_hideout_eevee"] = true
	var mon = Mon.create("Eevee", 25)
	mon.owner = "player"
	mon.met_level = mon.level
	mon.met_zone = SaveGame.location_name()
	var to_box: bool = Game.party.size() >= Game.MAX_PARTY
	if to_box:
		Game.state.box.append(mon)
	else:
		Game.party.append(mon)
	Game.state.mark_caught("Eevee")
	Game.party_changed.emit()
	Audio.jingle("music/item_get")
	await story.say("", ["The EEVEE crawls out of the tube and\nnuzzles up to you!", "{PLAYER} obtained EEVEE!"] + (["EEVEE was sent to the PC."] if to_box else []))
