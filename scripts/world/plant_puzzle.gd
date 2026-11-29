extends Node3D









const HINT_DIST: = 3.4
const HINT_COOLDOWN: = 25.0
const BAR_CLOSED: = Color(1.0, 0.28, 0.16)
const BAR_OPEN: = Color(0.2, 0.9, 0.55)
const KIT: = "res://assets/models/powerplant_kit/"
const GATE_POSTS: = KIT + "pp_indoor_a_gate_posts.glb"
const GATE_BARS: = KIT + "pp_indoor_a_gate_bars.glb"
const PANEL: = KIT + "pp_indoor_a_receptor_panel.glb"
const GATE_W: = 0.264
const PANEL_W: = 0.187

@export var origin: = Vector2.ZERO
@export var tile: = 0.9
@export var gate_ids: = PackedStringArray()
@export var gate_open: = PackedInt32Array()
@export var gate_tiles: = PackedVector2Array()
@export var gate_tile_gate: = PackedInt32Array()
@export var rec_ids: = PackedStringArray()
@export var rec_tiles: = PackedVector2Array()
@export var rec_faces: = PackedStringArray()
@export var rec_toggles: = PackedStringArray()


@export var seq_ids: = PackedStringArray()
@export var seq_tiles: = PackedVector2Array()
@export var seq_faces: = PackedStringArray()
@export var shutter: = Vector3.ZERO

@export var sparks: = PackedVector3Array()

var _gates: = []
var _recs: = []
var _hint_at: = -1000000000.0
var _seq_done: = 0
var _breakers: = {}
var _shutter: Node3D = null
const SEQ_COLOURS: = {"BLUE": Color(0.25, 0.55, 1.0), "RED": Color(1.0, 0.25, 0.2), "GREEN": Color(0.25, 0.95, 0.4), 
	"YELLOW": Color(1.0, 0.85, 0.2)}



class WallPanel extends Node3D:
	var puzzle: Node
	var rid: = ""
	var npc_name: = "Electric panel"

	func _ready() -> void :
		add_to_group("npc")
		add_to_group("pilot_device")

	func prompt_verb() -> String:
		return "Zap" if puzzle.zapper() != null else "Check"

	func prompt_anchor() -> Vector3:
		return global_position + Vector3(0, 0.15, 0)

	func interact(_who: Node3D) -> void :
		await puzzle.use_panel(rid)



func zapper() -> Node3D:
	return OverworldZap.shooter(Game.get_player())



func use_panel(rid: String) -> void :
	var s: = zapper()
	var h: = Game.get_hud()
	if s == null:
		if h != null and h.has_method("open_dialog"):
			h.open_dialog("Electric panel", PackedStringArray(["The panel is dead, but its copper plate is still wired in.", 
				"An electric POKéMON could activate this."]))
			await h.dialog_closed
		return
	var to: = panel_position(rid)
	await OverworldZap.thunder_shock(s, to)
	if rid.begins_with("SEQ:"):
		await _breaker_hit(rid.substr(4))
	else:
		toggle(rid)


func _ready() -> void :
	add_to_group("plant_puzzle")
	for i in gate_ids.size():
		_build_gate(i)
	for i in rec_ids.size():
		_build_receptor(i)
	_build_sparks()
	for i in seq_ids.size():
		_build_breaker(i)
	_build_shutter()
	_refresh()


func _flag(id: String) -> int:
	var k: = "pp_gate_" + id
	if Game.flags.has(k):
		return 1 if bool(Game.flags[k]) else 0
	return gate_open[gate_ids.find(id)]


func is_open(id: String) -> bool:
	return _flag(id) == 1


func _tile_centre(t: Vector2) -> Vector3:
	return Vector3(origin.x + (t.x + 0.5) * tile, 0.0, origin.y + (t.y + 0.5) * tile)


func _dir(face: String) -> Vector3:
	return {"N": Vector3(0, 0, -1), "S": Vector3(0, 0, 1), "W": Vector3(-1, 0, 0), "E": Vector3(1, 0, 0)}.get(face, Vector3.ZERO)


func _box(parent: Node, size: Vector3, pos: Vector3, col: Color, glow: = 0.0) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	var m: = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi


func _model(path: String, parent: Node, sc: float) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.scale = Vector3.ONE * sc
	parent.add_child(n)
	return n



var _spark_lights: = []
var _spark_t: = []


func _build_sparks() -> void :
	for p in sparks:
		var l: = OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.45)
		l.light_energy = 0.0
		l.omni_range = 3.6
		l.position = p
		add_child(l)
		_spark_lights.append(l)
		_spark_t.append(randf_range(0.5, 2.5))


func _tick_sparks(delta: float) -> void :
	for i in _spark_lights.size():
		var l: = _spark_lights[i] as OmniLight3D
		l.light_energy = maxf(0.0, l.light_energy - delta * 9.0)
		_spark_t[i] -= delta
		if _spark_t[i] > 0.0:
			continue
		_spark_t[i] = randf_range(0.6, 3.2)
		l.light_energy = randf_range(1.4, 2.6)
		_arc(l.position)


func _arc(at: Vector3) -> void :
	var mi: = MeshInstance3D.new()
	var im: = ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var p: = at
	for k in 5:
		im.surface_add_vertex(p)
		p += Vector3(randf_range(-0.18, 0.18), randf_range(-0.12, 0.2), randf_range(-0.18, 0.18))
	im.surface_end()
	mi.mesh = im
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.95, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	add_child(mi)
	var tw: = mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(mi.queue_free)



func _build_gate(i: int) -> void :
	var cs: Array[Vector2] = []
	for k in gate_tiles.size():
		if gate_tile_gate[k] == i:
			cs.append(gate_tiles[k])
	var c0: = 1000000000.0
	var c1: = -1000000000.0
	var r0: = 1000000000.0
	var r1: = -1000000000.0
	for t in cs:
		c0 = minf(c0, t.x)
		c1 = maxf(c1, t.x)
		r0 = minf(r0, t.y)
		r1 = maxf(r1, t.y)
	var w: = (c1 - c0 + 1.0) * tile
	var d: = (r1 - r0 + 1.0) * tile
	var centre: = Vector3(origin.x + (c0 + (c1 - c0 + 1.0) * 0.5) * tile, 0.0, origin.y + (r0 + (r1 - r0 + 1.0) * 0.5) * tile)
	var body: = StaticBody3D.new()
	body.name = "Gate_" + gate_ids[i]
	var shape: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = Vector3(w, 2.4, d)
	shape.shape = bs
	shape.position.y = 1.2
	body.add_child(shape)
	body.position = centre
	add_child(body)

	var across_x: = w >= d
	var span: = w if across_x else d
	var sc: = (span + 0.25) / GATE_W
	var posts: = _model(GATE_POSTS, body, sc)
	var bars_node: = _model(GATE_BARS, body, sc)
	if not across_x:
		posts.rotation_degrees.y = 90.0
		bars_node.rotation_degrees.y = 90.0
	var bar_mat: = StandardMaterial3D.new()
	bar_mat.albedo_color = BAR_CLOSED
	bar_mat.emission_enabled = true
	bar_mat.emission = BAR_CLOSED
	bar_mat.emission_energy_multiplier = 2.6
	for mi in bars_node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = bar_mat
	var bars: = [bars_node]
	var leds: = []

	var top: = 0.176 * sc
	for sx in [-1.0, 1.0]:
		var cap: = Vector3(sx * 0.095 * sc, top + 0.05, 0) if across_x else Vector3(0, top + 0.05, sx * 0.095 * sc)
		leds.append(_box(body, Vector3(0.13, 0.1, 0.13), cap, BAR_CLOSED, 2.2))
	var light: = OmniLight3D.new()
	light.light_color = BAR_CLOSED
	light.light_energy = 0.9
	light.omni_range = 3.2
	light.position.y = 1.3
	body.add_child(light)
	_gates.append({"id": gate_ids[i], "body": body, "bars": bars, "leds": leds, "light": light, "centre": centre})


func _apply_gate(g: Dictionary, instant: bool) -> void :
	var open: = _flag(String(g.id)) == 1
	(g.body as StaticBody3D).collision_layer = 0 if open else 1
	var col: = BAR_OPEN if open else BAR_CLOSED
	for b in g.bars:
		(b as Node3D).visible = not open
	for l in g.leds:
		var mat2: = ((l as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
		mat2.albedo_color = col
		mat2.emission = col
	(g.light as OmniLight3D).light_color = col
	(g.light as OmniLight3D).light_energy = 0.35 if open else 0.9
	if not instant:
		Audio.play("sfx/moves/thunder", -9.0)



func _build_receptor(i: int) -> void :
	var f: = _dir(rec_faces[i])
	var wall: = _tile_centre(rec_tiles[i])
	var front: = wall + f * (tile * 0.5)
	var panel: = WallPanel.new()
	panel.puzzle = self
	panel.rid = rec_ids[i]
	panel.name = "Receptor_" + rec_ids[i]
	panel.position = front + Vector3(0, 1.25, 0)
	add_child(panel)
	var sc: = 0.95 / PANEL_W
	var m: = _model(PANEL, panel, sc)
	m.position = f * 0.04 + Vector3(0, -0.6, 0)
	m.rotation_degrees.y = {"S": 0.0, "E": 90.0, "N": 180.0, "W": 270.0}.get(rec_faces[i], 0.0)
	var ids: = rec_toggles[i].split(",")
	var leds: = []
	var along: = Vector3(1, 0, 0) if absf(f.z) > 0.5 else Vector3(0, 0, 1)
	for k in ids.size():
		var off: = along * ((k - (ids.size() - 1) * 0.5) * 0.28)
		leds.append(_box(panel, Vector3(0.12, 0.08, 0.12), off * 1.3 + f * 0.25 + Vector3(0, 0.224 * sc - 0.6 + 0.04, 0), BAR_CLOSED, 2.4))
	var glow: = OmniLight3D.new()
	glow.light_color = Color(0.4, 0.8, 1.0)
	glow.light_energy = 0.8
	glow.omni_range = 2.6
	glow.position = f * 0.5
	panel.add_child(glow)
	_recs.append({"id": rec_ids[i], "panel": panel, "wall": wall, "face": f, "toggles": ids, "leds": leds})


func _refresh(instant: = true) -> void :
	for g in _gates:
		_apply_gate(g, instant)
	for r in _recs:
		for k in r.toggles.size():
			var mat: = ((r.leds[k] as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
			var col: = BAR_OPEN if _flag(String(r.toggles[k])) == 1 else BAR_CLOSED
			mat.albedo_color = col
			mat.emission = col


func toggle(rid: String) -> void :
	for r in _recs:
		if r.id != rid:
			continue
		for gid in r.toggles:
			Game.flags["pp_gate_" + String(gid)] = _flag(String(gid)) != 1
		_refresh(false)
		Vfx.shake(0.05, 0.4)
		return


func panel_position(rid: String) -> Vector3:
	if rid.begins_with("SEQ:") and _breakers.has(rid.substr(4)):
		return (_breakers[rid.substr(4)].panel as Node3D).global_position
	for r in _recs:
		if r.id == rid:
			return (r.panel as Node3D).global_position
	return Vector3.ZERO



func _process(delta: float) -> void :
	_tick_sparks(delta)
	var now: = Time.get_ticks_msec() / 1000.0
	if now - _hint_at < HINT_COOLDOWN:
		return
	var p: = Game.get_player()
	if p == null or not is_instance_valid(p) or Game.is_busy():
		return
	var near: = false
	for g in _gates:
		if is_open(String(g.id)):
			continue
		if p.global_position.distance_to(to_global(g.centre)) < HINT_DIST:
			near = true
	for r in _recs:
		if p.global_position.distance_to((r.panel as Node3D).global_position) < HINT_DIST:
			near = false
	if not near:
		return
	_hint_at = now
	var h: = Game.get_hud()
	if h != null and h.has_method("show_notice"):
		h.show_notice("Electric panel", "An electric POKéMON could activate this.", "", 4.5)



func north_open() -> bool:
	return bool(Game.flags.get("pp_north_open", false))


func _build_breaker(i: int) -> void :
	var colour: = seq_ids[i]
	var col: Color = SEQ_COLOURS.get(colour, Color.WHITE)
	var f: = _dir(seq_faces[i])
	var wall: = _tile_centre(seq_tiles[i])
	var panel: = WallPanel.new()
	panel.puzzle = self
	panel.rid = "SEQ:" + colour
	panel.npc_name = colour + " breaker"
	panel.name = "Breaker_" + colour
	panel.position = wall + f * (tile * 0.5) + Vector3(0, 1.25, 0)
	add_child(panel)
	var sc: = 0.95 / PANEL_W
	var m: = _model(PANEL, panel, sc)
	m.position = f * 0.04 + Vector3(0, -0.6, 0)
	m.rotation_degrees.y = {"S": 0.0, "E": 90.0, "N": 180.0, "W": 270.0}.get(seq_faces[i], 0.0)

	_box(panel, Vector3(0.95, 0.14, 0.06) if absf(f.z) > 0.5 else Vector3(0.06, 0.14, 0.95), 
		f * 0.03 + Vector3(0, -0.72, 0), col, 1.2)
	var lamp: = _box(panel, Vector3(0.18, 0.12, 0.18), f * 0.25 + Vector3(0, 0.224 * sc - 0.6 + 0.05, 0), col.darkened(0.6), 0.3)
	var glow: = OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 0.25
	glow.omni_range = 2.4
	glow.position = f * 0.5
	panel.add_child(glow)
	_breakers[colour] = {"panel": panel, "lamp": lamp, "glow": glow, "col": col, "index": i}


func _light_breaker(colour: String, on: bool) -> void :
	var b: Dictionary = _breakers[colour]
	var mat: = ((b.lamp as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	var col: Color = b.col
	mat.albedo_color = col if on else col.darkened(0.6)
	mat.emission = col
	mat.emission_energy_multiplier = 3.0 if on else 0.3
	(b.glow as OmniLight3D).light_energy = 1.4 if on else 0.25


func _breaker_hit(colour: String) -> void :
	var h: = Game.get_hud()
	if north_open():
		return
	if _seq_done < seq_ids.size() and seq_ids[_seq_done] == colour:
		_seq_done += 1
		_light_breaker(colour, true)
		if _seq_done == seq_ids.size():
			Game.flags["pp_north_open"] = true
			await _open_shutter(false)
			if h != null and h.has_method("open_dialog"):
				h.open_dialog("Core", PackedStringArray(["The four breakers hum together...", "With a groan, the north shutter rolls up!"]))
				await h.dialog_closed
		return

	_seq_done = 0
	for c in _breakers:
		_light_breaker(String(c), false)
	Vfx.shake(0.12, 0.5)
	Audio.play("sfx/moves/thunder", -6.0)
	if h != null and h.has_method("open_dialog"):
		h.open_dialog("Core", PackedStringArray(["Bzzt! The breakers trip and the bank goes dark.", "They must be restarted in the right order."]))
		await h.dialog_closed


func _build_shutter() -> void :
	if shutter == Vector3.ZERO:
		return
	_shutter = Node3D.new()
	_shutter.name = "NorthShutter"
	_shutter.position = shutter
	add_child(_shutter)

	var body: = StaticBody3D.new()
	body.name = "ShutterBody"
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = Vector3(2.9, 2.6, 0.4)
	cs.shape = bs
	cs.position = Vector3(0, 1.3, 0)
	body.add_child(cs)
	body.position = shutter
	add_child(body)
	_shutter.set_meta("body", body)
	_box(_shutter, Vector3(2.7, 2.5, 0.18), Vector3(0, 1.25, -0.05), Color(0.4, 0.45, 0.52))
	for k in 6:
		_box(_shutter, Vector3(2.6, 0.05, 0.03), Vector3(0, 0.3 + k * 0.38, 0.06), Color(0.3, 0.34, 0.4))
	_box(self, Vector3(2.9, 0.18, 0.28), shutter + Vector3(0, 2.5, -0.05), Color(0.3, 0.33, 0.38))
	var lamp: = _box(self, Vector3(0.22, 0.14, 0.05), shutter + Vector3(0, 2.2, 0.06), Color(1.0, 0.25, 0.2), 1.6)
	_shutter.set_meta("lamp", lamp)
	if north_open():
		_open_shutter(true)
		for c in _breakers:
			_light_breaker(String(c), true)


func _open_shutter(instant: bool) -> void :
	if _shutter == null:
		return
	var lamp: = _shutter.get_meta("lamp") as MeshInstance3D
	var mat: = (lamp.mesh as BoxMesh).material as StandardMaterial3D
	mat.albedo_color = BAR_OPEN
	mat.emission = BAR_OPEN
	(_shutter.get_meta("body") as StaticBody3D).collision_layer = 0
	if instant:
		_shutter.position.y = 2.3
		_shutter.scale.y = 0.08
		return
	Vfx.shake(0.08, 1.2)
	Audio.play("sfx/moves/rumble", -4.0)
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(_shutter, "position:y", 2.3, 1.4).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_shutter, "scale:y", 0.08, 1.4).set_trans(Tween.TRANS_QUAD)
	await tw.finished
