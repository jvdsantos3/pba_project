extends RefCounted







const Items: = preload("res://scripts/items.gd")

static var _shops: = {}


static func _ensure() -> void :
	if not _shops.is_empty():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/shops.json"))
	if d is Dictionary:
		_shops = d




static func meta(shop_id: String, key: String) -> String:
	_ensure()
	var t = _shops.get("_meta", {})
	if t is Dictionary and t.has(shop_id):
		var row = t[shop_id]
		if row is Dictionary:
			return String(row.get(key, ""))
	return ""





static func exchange(state, shop_id: String) -> String:
	_ensure()
	var ex = _exchange_meta(shop_id)
	var needs: = String(ex.get("needs", ""))
	var gives: = String(ex.get("gives", ""))
	if needs == "" or gives == "" or state.item_count(needs) <= 0:
		return ""
	state.remove_item(needs, 1)
	state.add_item(gives, 1)
	return gives


static func exchange_line(shop_id: String) -> String:
	_ensure()
	return String(_exchange_meta(shop_id).get("line", ""))


static func _exchange_meta(shop_id: String) -> Dictionary:
	_ensure()
	var t = _shops.get("_meta", {})
	if t is Dictionary and t.has(shop_id):
		var row = t[shop_id]
		if row is Dictionary and row.get("exchange") is Dictionary:
			return row.exchange
	return {}



static func stock(shop_id: String) -> Array:
	_ensure()
	var s = _shops.get(shop_id, [])
	return s.duplicate() if s is Array else []


static func price(id: String) -> int:
	return int(Items.item(id).get("price", 0))




static func multiplier(shop_id: String) -> float:
	_ensure()
	var t = _shops.get("_prices", {})
	return float(t.get(shop_id, 1.0)) if t is Dictionary else 1.0



static func price_at(id: String, rate: float) -> int:
	return maxi(1, int(round(price(id) * rate)))



static func daily_limit(shop_id: String, id: String) -> int:
	_ensure()
	var t = _shops.get("_stock", {})
	if t is Dictionary and t.has(shop_id):
		var row = t[shop_id]
		if row is Dictionary:
			return int(row.get(id, 0))
	return 0




static func stock_left(state, shop_id: String, id: String, day: int) -> int:
	var lim: = daily_limit(shop_id, id)
	if lim <= 0:
		return -1
	if int(state.market.get("day", -1)) != day:
		state.market = {"day": day, "left": {}}
	var left: Dictionary = state.market.get("left", {})
	return int(left.get(shop_id + "|" + id, lim))






static func sell_price(id: String) -> int:
	if Items.pocket_of(id) == "key":
		return 0
	var row: = Items.item(id)
	if row.has("sell"):
		return int(row["sell"])
	return price(id) / 2


static func can_sell(state, id: String, n: int) -> bool:
	n = maxi(n, 1)

	return sell_price(id) > 0 and state.item_count(id) >= n



static func buy(state, id: String, n: int, rate: = 1.0, shop_id: = "", day: = 0) -> bool:
	n = maxi(n, 1)
	var unit: = price_at(id, rate)
	if unit <= 0:
		return false
	var cost: = unit * n
	if state.money < cost:
		return false
	if shop_id != "":
		var left: = stock_left(state, shop_id, id, day)
		if left >= 0 and left < n:
			return false
	state.money -= cost
	state.add_item(id, n)
	if shop_id != "" and daily_limit(shop_id, id) > 0:
		var key: = shop_id + "|" + id
		var left: Dictionary = state.market.get("left", {})
		left[key] = int(left.get(key, daily_limit(shop_id, id))) - n
		state.market["left"] = left

	if id == "poke_ball" and n >= 10:
		state.add_item("premier_ball", 1)
	return true



static func sell(state, id: String, n: int) -> bool:
	n = maxi(n, 1)
	if not can_sell(state, id, n):
		return false
	state.remove_item(id, n)
	state.money += sell_price(id) * n
	return true



static func max_buy(state, id: String, n: int, rate: = 1.0, shop_id: = "", day: = 0) -> int:
	var unit: = price_at(id, rate)
	if unit <= 0:
		return 1
	var cap: = mini(99, maxi(state.money / unit, 1))
	if shop_id != "":
		var left: = stock_left(state, shop_id, id, day)
		if left >= 0:
			cap = mini(cap, maxi(left, 1))
	return clampi(n, 1, cap)



static func max_sell(state, id: String, n: int) -> int:
	if sell_price(id) <= 0:
		return 0
	return clampi(n, 1, maxi(state.item_count(id), 1))
