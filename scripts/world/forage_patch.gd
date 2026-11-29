extends Node3D






const ForageNodeScript: = preload("res://scripts/world/forage_node.gd")
const PicnicScript: = preload("res://scripts/world/picnic.gd")


const CAP: = 4
const MINUTES_PER_DAY: = 1440.0
const TILE: = 0.9
const ITEM_TINY: = "tiny_mushroom"
const ITEM_BIG: = "big_mushroom"
const BIG_ODDS: = 4
const TINY_HEIGHTS: = [0.3, 0.3, 0.35, 0.35]
const BIG_HEIGHT: = 0.75


@export var uid: = "mm_b1f_garden"


@export var spots: = PackedVector3Array()


@export var pickup_only: = false

var _alive: Array = []
var _due: = -1.0
var _rng: = RandomNumberGenerator.new()






static func next_day_due(now_minutes: float) -> float:
	return (floorf(now_minutes / MINUTES_PER_DAY) + 1.0) * MINUTES_PER_DAY







static func plan(alive: PackedVector3Array, candidates: PackedVector3Array, blocked: PackedVector3Array, 
		due: float, now: float, seed: = 0) -> Dictionary:
	var missing: = maxi(0, CAP - alive.size())
	var out: = {"alive": alive.duplicate(), "due": due, "add": PackedVector3Array()}
	if missing == 0 or (due >= 0.0 and now < due):
		return out
	var taken: = blocked.duplicate()
	taken.append_array(alive)
	var free: = _free_tiles(candidates, taken)
	_shuffle(free, seed)
	var add: = PackedVector3Array()
	for p in free:
		if add.size() >= missing:
			break
		var ok: = true
		for q in add:
			if p.distance_to(q) < TILE:
				ok = false
				break
		if ok:
			add.append(p)
	for p in free:
		if add.size() >= missing:
			break
		if not add.has(p):
			add.append(p)
	out["alive"] = alive.duplicate()
	out["alive"].append_array(add)
	out["due"] = -1.0
	out["add"] = add
	return out



static func _free_tiles(candidates: PackedVector3Array, blocked: PackedVector3Array) -> PackedVector3Array:
	var out: = PackedVector3Array()
	for p in candidates:
		var ok: = true
		for b in blocked:
			if p.distance_to(b) < TILE * 0.5:
				ok = false
				break
		if ok:
			out.append(p)
	return out


static func _shuffle(arr: PackedVector3Array, seed: int) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(arr.size() - 1, 0, -1):
		var j: = rng.randi_range(0, i)
		var t: = arr[i]
		arr[i] = arr[j]
		arr[j] = t




func _ready() -> void :
	_rng.randomize()
	var st: Dictionary = Game.state.forage.get(uid, {})
	var alive: = _packed_from_state(st.get("alive", []))
	var step: = plan(alive, spots, PackedVector3Array(), float(st.get("due", -1.0)), Clock.minutes, _rng.randi())
	_due = float(step["due"])
	_alive = []
	for p in step["alive"]:
		_spawn(p)
	_save()


func _process(_delta: float) -> void :
	if _due >= 0.0 and Clock.minutes >= _due:
		_advance()



func _advance() -> void :
	var step: = plan(_alive_positions(), spots, PackedVector3Array(), _due, Clock.minutes, _rng.randi())
	_due = float(step["due"])
	for p in step["add"]:
		_spawn(p)
	_save()



func notify_collected(node: Node) -> void :
	for i in range(_alive.size() - 1, -1, -1):
		if _alive[i]["node"] == node:
			_alive.remove_at(i)
			break
	if _due < 0.0:
		_due = next_day_due(Clock.minutes)
	_save()


func _spawn(pos: Vector3) -> void :
	var big: = _rng.randi() % BIG_ODDS == 0
	var node = ForageNodeScript.new()
	node.position = pos
	if pickup_only:
		node.item_id = ITEM_BIG if big else ITEM_TINY
		node.patch = self
		add_child(node)
		_alive.append({"pos": pos, "item": node.item_id, "node": node})
		return
	var sprite: = Sprite3D.new()
	sprite.texture = load(PicnicScript.mushroom_for_slot(_rng.randi(), big))
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var h: float = BIG_HEIGHT if big else TINY_HEIGHTS[_rng.randi() % TINY_HEIGHTS.size()]
	sprite.pixel_size = h / maxf(1.0, float(sprite.texture.get_height()))
	sprite.position.y = h * 0.5
	node.add_child(sprite)
	node.item_id = ITEM_BIG if big else ITEM_TINY
	node.patch = self
	add_child(node)
	_alive.append({"pos": pos, "item": node.item_id, "node": node})


func _alive_positions() -> PackedVector3Array:
	var out: = PackedVector3Array()
	for e in _alive:
		out.append(e["pos"])
	return out


func _save() -> void :
	var alive: = []
	for e in _alive:
		var p: Vector3 = e["pos"]
		alive.append([p.x, p.y, p.z])
	Game.state.forage[uid] = {"alive": alive, "due": _due}


static func _packed_from_state(v) -> PackedVector3Array:
	var out: = PackedVector3Array()
	if v is Array:
		for a in v:
			if a is Array and a.size() == 3:
				out.append(Vector3(float(a[0]), float(a[1]), float(a[2])))
	return out
