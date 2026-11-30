extends Node
# RECON-05 AC3 behaviour check: every online path except the trade refuses without opening a connection.
var _reasons: Array[String] = []
func _ready() -> void:
	var fails := 0
	Net.closed.connect(func(r: String): _reasons.append(r))
	for kind in ["battle", "tower", "daily", "gift"]:
		Net.host(kind, "1234")
		Net.join(kind, "abcd", "1234")
	await get_tree().process_frame
	await get_tree().process_frame
	if _reasons.size() != 8 or _reasons.any(func(r): return r != "http"):
		print("net fail: non-trade kinds gave ", _reasons); fails += 1
	else:
		print("net ok: host/join refuse 4 non-trade kinds with reason http")
	var tower = await BattleTower.request("board")
	var daily_up = load("res://scripts/challenges/daily_upload.gd").new()
	var gift = await load("res://scripts/gift/gift_server.gd")._post({})
	var league = await load("res://scripts/league/league_net.gd").request("board")
	if tower != {}: print("tower fail ", tower); fails += 1
	if await daily_up.submit("x", {}) != {}: print("daily upload fail"); fails += 1
	if gift != {"ok": false, "error": "offline"}: print("gift fail ", gift); fails += 1
	if league != {"_status": 0}: print("league fail ", league); fails += 1
	if DiscordPresence.is_processing():
		print("discord fail: DiscordPresence is processing"); fails += 1
	else:
		print("discord ok: DiscordPresence is not processing")
	if fails == 0: print("offline ok: tower, daily upload, gift, league")
	get_tree().quit(1 if fails > 0 else 0)
