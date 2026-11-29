extends Node3D











const CAVE_KIT: = "res://assets/models/cave_kit/"
const BOULDER_GLB: = CAVE_KIT + "cave-movable-rock.glb"
const BARRIER_GLB: = CAVE_KIT + "cave-rocks.glb"
const STRENGTH_JSON: = "res://data/strength_species.json"
const PUSH_HOLD: = 0.22
const PUSH_TIME: = 0.55
const HINT_COOLDOWN: = 6.0
const PLAT_H: = 0.45


@export var origin: = Vector2.ZERO
@export var tile: = 0.9

@export var levels: = PackedStringArray()

@export var boulders: = PackedVector2Array()
@export var boulder_rules: = PackedStringArray()

@export var switches: = PackedVector2Array()
@export var switch_flags: = PackedStringArray()

@export var barriers: = PackedVector2Array()
@export var barrier_switch: = PackedInt32Array()

@export var hole: = Vector2(-1, -1)
@export var hole_flag: = ""

static var _strength: = {}

var _boulder: = {}
var _barrier: = []
var _push_t: = 0.0
var _push_dir: = Vector2i.ZERO
var _pushing: = false
var _hint_at: = -1000000000.0


static func can_push(species: String) -> bool:
	if _strength.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(STRENGTH_JSON))
		for s in (d.get("species", []) if d is Dictionary else []):
			_strength[String(s)] = true
	return _strength.has(species)


func _ready() -> void :
	add_to_group("strength_puzzle")
	for i in switches.size():
		_build_switch(Vector2i(switches[i]))
	for i in barriers.size():
		_build_barrier(Vector2i(barriers[i]), barrier_switch[i])
	for i in boulders.size():
		var rule: = boulder_rules[i] if i < boulder_rules.size() else ""
		if rule.begins_with("requires:") and not _flag(rule.substr(9)):
			_pending[i] = rule.substr(9)
			continue
		if rule.begins_with("hidden_by:") and _flag(rule.substr(10)):
			continue
		var at: = Vector2i(boulders[i])

		for s in switches.size():
			if _flag(switch_flags[s]) and _flag("%s_b%d_%d" % [switch_flags[s], at.x, at.y]):
				at = Vector2i(switches[s])
		_add_boulder(at)





var _pending: = {}


func _process(_delta: float) -> void :
	if _pending.is_empty():
		return
	for i in _pending.keys():
		if _flag(String(_pending[i])):
			_pending.erase(i)
			var at: = Vector2i(boulders[i])
			if not _boulder.has(at):
				_add_boulder(at)



func level(t: Vector2i) -> String:
	if t.y < 0 or t.y >= levels.size() or t.x < 0 or t.x >= levels[t.y].length():
		return "#"
	return levels[t.y][t.x]


func tile_pos(t: Vector2i) -> Vector3:
	var y: = PLAT_H if level(t) == "4" else 0.0
	return Vector3(origin.x + (t.x + 0.5) * tile, y, origin.y + (t.y + 0.5) * tile)


func tile_of(p: Vector3) -> Vector2i:
	var l: = to_local(p)
	return Vector2i(floori((l.x - origin.x) / tile), floori((l.z - origin.y) / tile))


func has_boulder(t: Vector2i) -> bool:
	return _boulder.has(t)


func boulder_tiles() -> Array:
	return _boulder.keys()


func _flag(f: String) -> bool:
	return f != "" and bool(Game.flags.get(f, false))


func _barrier_closed(t: Vector2i) -> bool:
	for b in _barrier:
		if b.tile == t and not b.open:
			return true
	return false




func can_move(from: Vector2i, ax: Vector2i) -> bool:
	var to: = from + ax
	if Vector2(to) == hole:
		return true
	var l: = level(to)
	return l != "#" and l != "0" and l == level(from) and not _boulder.has(to) and not _barrier_closed(to)



func _model(path: String, footprint: float) -> Node3D:
	var scene: = load(path) as PackedScene
	var m: Node3D = scene.instantiate() if scene != null else Node3D.new()
	var box: = _aabb(m)
	var s: = footprint / maxf(maxf(box.size.x, box.size.z), 0.01)
	m.scale = Vector3.ONE * s
	m.position = Vector3( - box.get_center().x * s, - box.position.y * s, - box.get_center().z * s)
	return m


func _aabb(n: Node) -> AABB:
	var out: = AABB()
	var first: = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = (mi as Node3D).transform
		var p: Node = mi.get_parent()
		while p != n and p is Node3D:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var a: AABB = xf * (mi as MeshInstance3D).get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


func _add_boulder(t: Vector2i) -> void :
	var b: = AnimatableBody3D.new()
	b.name = "Boulder_%d_%d" % [t.x, t.y]
	b.collision_layer = 1
	b.collision_mask = 0
	b.add_to_group("strength_boulder")
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = Vector3(tile * 0.94, 1.4, tile * 0.94)
	cs.shape = sh
	cs.position.y = 0.7
	b.add_child(cs)
	var model: = _model(BOULDER_GLB, tile * 0.95)
	var pivot: = Node3D.new()
	pivot.add_child(model)
	b.add_child(pivot)
	b.set_meta("model", pivot)
	b.position = tile_pos(t)
	add_child(b)
	_boulder[t] = b


func _build_switch(t: Vector2i) -> void :
	var plate: = MeshInstance3D.new()
	plate.name = "Switch_%d_%d" % [t.x, t.y]
	var cm: = CylinderMesh.new()
	cm.top_radius = tile * 0.36
	cm.bottom_radius = tile * 0.42
	cm.height = 0.05
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.3, 0.26)
	m.roughness = 0.95
	cm.material = m
	plate.mesh = cm
	plate.position = tile_pos(t) + Vector3(0, 0.025, 0)
	var ring: = MeshInstance3D.new()
	var tm: = TorusMesh.new()
	tm.inner_radius = tile * 0.24
	tm.outer_radius = tile * 0.3
	var rm: = StandardMaterial3D.new()
	rm.albedo_color = Color(0.78, 0.62, 0.36)
	rm.emission_enabled = true
	rm.emission = Color(0.55, 0.4, 0.18)
	rm.emission_energy_multiplier = 0.4
	tm.material = rm
	ring.mesh = tm
	ring.scale = Vector3(1, 0.25, 1)
	ring.position.y = 0.03
	plate.add_child(ring)
	add_child(plate)


func _build_barrier(t: Vector2i, sw: int) -> void :
	var body: = StaticBody3D.new()
	body.name = "Barrier_%d_%d" % [t.x, t.y]
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = Vector3(tile, 2.0, tile)
	cs.shape = sh
	cs.position.y = 1.0
	body.add_child(cs)
	var rock: = _model(BARRIER_GLB, tile * 1.05)
	body.add_child(rock)
	body.position = tile_pos(t)
	add_child(body)
	var open: = sw >= 0 and sw < switch_flags.size() and _flag(switch_flags[sw])
	_barrier.append({"tile": t, "body": body, "mesh": rock, "open": false, "switch": sw})
	if open:
		_open_barriers(sw, true)


func _open_barriers(sw: int, instant: = false) -> void :
	for b in _barrier:
		if b.switch != sw or b.open:
			continue
		b.open = true
		(b.body as StaticBody3D).collision_layer = 0
		if instant:
			(b.mesh as Node3D).visible = false
		else:

			var tw: = create_tween()
			tw.tween_property(b.mesh, "position:y", (b.mesh as Node3D).position.y - 2.2, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback((b.mesh as Node3D).hide)
			Vfx.rising_dust(to_global(tile_pos(b.tile)), 2.0, 1.3)
			Vfx.shake(0.1, 1.0)
			Audio.play("sfx/moves/rumble", -3.0)



func _physics_process(delta: float) -> void :
	if _pushing or _boulder.is_empty():
		return
	var p: = Game.get_player()
	if p == null or not p.controls_enabled or Game.is_busy() or Battle.in_battle:
		_push_t = 0.0
		return
	var driven = p.get("pilot")
	var body: Node3D = driven if driven != null and is_instance_valid(driven) else p
	var input: = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var yaw: float = p._camera_yaw() if p.has_method("_camera_yaw") else 0.0
	if yaw != 0.0:
		input = input.rotated( - deg_to_rad(yaw))
	var ax: = Vector2i.ZERO
	if absf(input.x) > 0.6 and absf(input.x) > absf(input.y):
		ax = Vector2i(signi(roundi(input.x)), 0)
	elif absf(input.y) > 0.6:
		ax = Vector2i(0, signi(roundi(input.y)))
	if ax == Vector2i.ZERO:
		_push_t = 0.0
		return
	var front: = _boulder_ahead(body, ax)
	if front == Vector2i(-999, -999):
		_push_t = 0.0
		return
	if body == p or not can_push(String(body.get("species"))):
		_explain(body, p)
		return
	if ax != _push_dir:
		_push_dir = ax
		_push_t = 0.0
	_push_t += delta
	if _push_t < PUSH_HOLD:
		return
	_push_t = 0.0
	if not can_move(front, ax):
		return
	push(front, ax)




func _boulder_ahead(body: Node3D, ax: Vector2i) -> Vector2i:
	var at: = to_local(body.global_position)
	for t in _boulder:
		var c: = tile_pos(t)
		var along: = (c.x - at.x) * ax.x + (c.z - at.z) * ax.y
		var lateral: = absf((c.x - at.x) * ax.y) + absf((c.z - at.z) * ax.x)
		if along > 0.0 and along < tile * 1.6 and lateral < tile * 0.5 and absf(c.y - at.y) < 0.5:
			return t
	return Vector2i(-999, -999)



func _explain(body: Node3D, p: Node3D) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	if now - _hint_at < HINT_COOLDOWN:
		return
	_hint_at = now
	if body == p:
		_notice("Heavy boulder", "Too heavy to move by hand. A POKéMON that can learn STRENGTH could push it: take control of it with %s." % Controls.key_label("pilot"), "", 4.5)
	else:
		_notice("Heavy boulder", "%s can't move it. Only a POKéMON that can learn STRENGTH is strong enough." % String(body.get("species")).to_upper(), String(body.get("species")), 3.5)








func push(from: Vector2i, ax: Vector2i) -> void :
	var b: Node3D = _boulder[from]
	_boulder.erase(from)
	_pushing = true
	var to: = from + ax
	var step: = Vector3(ax.x, 0, ax.y)
	var pusher: = _pusher()
	if pusher != null:
		pusher.pilot_push = step * (tile / PUSH_TIME)
	Audio.play("sfx/moves/rumble", -6.0)
	Vfx.shake(0.05, 0.3)
	_burst(b, - step, 14, 1.0)
	if pusher != null:
		pusher.squash = -0.16
	var goal: = tile_pos(to) if Vector2(to) != hole else tile_pos(from) + step * tile
	var tw: = create_tween()
	tw.tween_property(b, "position", goal, PUSH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var model: = b.get_meta("model") as Node3D
	var axis: = Vector3(step.z, 0, - step.x).normalized()
	var t: = 0.0
	var plow: = 0.0
	while tw.is_running():
		await get_tree().process_frame
		var dt: = get_process_delta_time()
		t += dt
		plow += dt
		if plow >= 0.09:
			plow = 0.0
			_plow_tick(b, step)
		if model != null:
			model.transform.basis = Basis(axis, sin(t * 22.0) * deg_to_rad(2.5))
		if pusher != null and is_instance_valid(pusher):


			pusher.squash = -0.07 - 0.07 * absf(sin(t * 11.0))
	if model != null:
		model.transform.basis = Basis()
	if pusher != null and is_instance_valid(pusher):
		pusher.pilot_push = Vector3.ZERO
		pusher.squash = 0.08
	_burst(b, step, 10, 0.8)
	if Vector2(to) == hole:
		var down: = create_tween()
		down.tween_property(b, "position:y", b.position.y - 1.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await down.finished
		Vfx.rising_dust(to_global(tile_pos(to)), 1.6, 1.2)
		Vfx.shake(0.14, 0.5)
		b.queue_free()
		Audio.play("sfx/moves/rumble", -2.0)
		if hole_flag != "":
			Game.flags[hole_flag] = true
		_notice("Boulder", "It fell through the hole to the floor below!", "", 2.6)
	else:
		_boulder[to] = b
		for s in switches.size():
			if Vector2i(switches[s]) == to and not _flag(switch_flags[s]):
				Game.flags[switch_flags[s]] = true
				var start: = _start_of(b)
				Game.flags["%s_b%d_%d" % [switch_flags[s], start.x, start.y]] = true
				_press_switch(to)
				_open_barriers(s)
				_notice("Switch", "The boulder pressed the switch. The rock barrier sank!", "", 2.6)
	_pushing = false







const DUST_COL: = Color(0.86, 0.78, 0.66)
static var _puff_mesh: QuadMesh
static var _puff_tex: ImageTexture




static func _soft_tex() -> ImageTexture:
	if _puff_tex == null:
		var n: = 64
		var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
		var lobes: Array[Vector3] = [Vector3(0.0, 0.0, 1.0), Vector3(-0.22, 0.08, 0.7), Vector3(0.2, -0.1, 0.65), Vector3(0.05, 0.22, 0.6)]
		for y in n:
			for x in n:
				var p: = Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0)
				var a: = 0.0
				for l in lobes:
					var d: float = (p - Vector2(l.x, l.y)).length() / (0.62 * l.z)
					a = maxf(a, exp( - d * d * 2.2))
				a *= clampf((1.0 - p.length()) * 3.0, 0.0, 1.0)
				var v: = lerpf(1.0, 0.82, clampf(p.length(), 0.0, 1.0))
				img.set_pixel(x, y, Color(v, v, v, a))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


func _puff(at: Vector3, drift: Vector3, size: float, life: float, alpha: = 1.0) -> void :
	if _puff_mesh == null:
		_puff_mesh = QuadMesh.new()
		_puff_mesh.size = Vector2.ONE
	var mi: = MeshInstance3D.new()
	mi.mesh = _puff_mesh
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	m.albedo_texture = _soft_tex()
	m.albedo_color = Color(DUST_COL.r, DUST_COL.g, DUST_COL.b, alpha * 0.8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3(0, size * 0.5, 0)
	mi.scale = Vector3.ONE * size * 0.5
	var tw: = mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "global_position", mi.global_position + drift, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * size * 1.25, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)



func _burst(b: Node3D, dir: Vector3, amount: int, strength: float) -> void :
	var side: = Vector3(dir.z, 0, - dir.x)
	var foot: = to_global(b.position) + dir * tile * 0.45
	for i in amount:
		var k: = (float(i) / maxf(amount - 1, 1)) * 2.0 - 1.0
		var at: = foot + side * k * tile * 0.42 + Vector3(0, 0.02, 0)
		var out: = (dir * randf_range(0.35, 0.8) + side * k * randf_range(0.3, 0.7)) * strength
		_puff(at, out + Vector3(0, randf_range(0.2, 0.45), 0), randf_range(0.5, 0.75) * strength, randf_range(0.6, 0.9))



func _plow_tick(b: Node3D, step: Vector3) -> void :
	var side: = Vector3(step.z, 0, - step.x)
	var front: = to_global(b.position) + step * tile * 0.4
	for s in [-1.0, 1.0]:
		var at: Vector3 = front + side * s * tile * 0.42
		_puff(at, side * s * randf_range(0.35, 0.6) + step * 0.1 + Vector3(0, randf_range(0.1, 0.25), 0), 
			randf_range(0.34, 0.5), randf_range(0.45, 0.6), 0.95)



func _notice(title: String, detail: String, species: String, secs: float) -> void :
	var h: = Game.get_hud()
	if h != null and h.has_method("show_notice"):
		h.show_notice(title, detail, species, secs)



func _pusher() -> Node:
	var p: = Game.get_player()
	var d = p.get("pilot") if p != null else null
	return d if d != null and is_instance_valid(d) else null



func _press_switch(t: Vector2i) -> void :
	var plate: = get_node_or_null("Switch_%d_%d" % [t.x, t.y]) as Node3D
	if plate == null:
		return
	var tw: = create_tween()
	tw.tween_property(plate, "position:y", plate.position.y - 0.03, 0.15)
	for c in plate.get_children():
		var m: = (c as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D if c is MeshInstance3D else null
		if m != null:
			m.emission_energy_multiplier = 2.0
			create_tween().tween_property(m, "emission_energy_multiplier", 0.8, 1.2)
	Vfx.style_a_dust(to_global(tile_pos(t)), 1.0, Vector3.ZERO, 6, 1.4)


func _start_of(b: Node3D) -> Vector2i:

	var parts: = String(b.name).split("_")
	return Vector2i(int(parts[1]), int(parts[2])) if parts.size() >= 3 else Vector2i(-1, -1)
