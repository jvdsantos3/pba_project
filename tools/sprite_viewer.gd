extends Control
# Sprite viewer for the PMD sprite sheets (RECON-03).
# Reads res://assets/pokemon/<species>/pmd/anims.json, plays one animation by its frame durations
# (1/60 s ticks) and draws the frame of the chosen direction row. Sheet layout: columns = frames, rows = dirs.
const ROOT := "res://assets/pokemon/"
const ATTACK_CHAIN := ["Attack", "Shoot", "Charge"]  # same order as kinds.dash/projectile in data/pmd_anims.json
var species := ""
var anims: Dictionary = {}
var current := ""
var dir_row := 0
var scale_px := 6.0
var _tex: Texture2D
var _t := 0.0
var _frame := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--viewer-check" in args:
		var sp: String = args[args.find("--viewer-check") + 1] if args.size() > args.find("--viewer-check") + 1 else "pikachu"
		var ok := check(sp)
		get_tree().quit(0 if ok else 1)
		return
	_wire_ui()
	if species == "":
		var list := species_list()
		if not list.is_empty():
			var first: String = "pikachu" if "pikachu" in list else list[0]
			set_species(first)
			var sel := get_node_or_null("Species") as OptionButton
			if sel:
				sel.select(list.find(first))

static func species_list() -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(ROOT):
		if FileAccess.file_exists(ROOT + d + "/pmd/anims.json"):
			out.append(d)
	out.sort()
	return out

func set_species(s: String) -> bool:
	var path := ROOT + s + "/pmd/anims.json"
	if not FileAccess.file_exists(path):
		push_warning("viewer: %s has no pmd/anims.json" % s)
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return false
	species = s
	anims = parsed
	return play("Idle")

# Returns the first animation of the chain the species has, or "".
func resolve(chain: Array) -> String:
	for n in chain:
		if anims.has(n):
			return String(n)
	return ""

func play(anim: String) -> bool:
	if not anims.has(anim):
		push_warning("viewer: %s has no %s animation" % [species, anim])
		return false
	var a: Dictionary = anims[anim]
	_tex = load(ROOT + species + "/pmd/" + String(a.file)) as Texture2D
	if _tex == null:
		return false
	current = anim
	_t = 0.0
	_frame = 0
	queue_redraw()
	return true

func frame_count() -> int:
	return (anims[current].durations as Array).size() if anims.has(current) else 0

func frame_secs(i: int) -> float:
	return float(anims[current].durations[i]) / 60.0

func step(delta: float) -> void:
	if current == "":
		return
	_t += delta
	var n := frame_count()
	while n > 0 and _t >= frame_secs(_frame):
		_t -= frame_secs(_frame)
		_frame = (_frame + 1) % n
	queue_redraw()

func _process(delta: float) -> void:
	step(delta)

func _draw() -> void:
	if _tex == null or current == "":
		return
	var a: Dictionary = anims[current]
	var w := int(a.w)
	var h := int(a.h)
	var src := Rect2(_frame * w, dir_row * h, w, h)
	var dst := Rect2((size - Vector2(w, h) * scale_px) / 2.0, Vector2(w, h) * scale_px)
	draw_texture_rect_region(_tex, dst, src)

# Headless self-test: Idle and Attack (or the first attack-chain animation the species has) play through every frame.
func check(sp: String) -> bool:
	if not set_species(sp):
		print("viewer fail: cannot load ", sp)
		return false
	var attack := resolve(ATTACK_CHAIN)
	if attack == "":
		print("viewer: ", sp, " has no attack animation (tried ", ATTACK_CHAIN, ")")
		return false
	var played: Array[String] = []
	for name in ["Idle", attack]:
		if not play(name):
			print("viewer fail: cannot play ", name)
			return false
		var seen := {}
		for i in range(int(frame_count() * 600)):
			step(1.0 / 60.0)
			seen[_frame] = true
		if seen.size() != frame_count():
			print("viewer fail: ", name, " showed ", seen.size(), " of ", frame_count(), " frames")
			return false
		played.append(name)
	print("viewer ok ", sp, " ", played[0], " ", "Attack" if attack == "Attack" else attack)
	return true

func _wire_ui() -> void:
	var sel := get_node_or_null("Species") as OptionButton
	if sel:
		for s in species_list():
			sel.add_item(s)
		sel.item_selected.connect(func(i: int): set_species(sel.get_item_text(i)))
	var idle := get_node_or_null("IdleButton") as Button
	if idle:
		idle.pressed.connect(func(): play("Idle"))
	var atk := get_node_or_null("AttackButton") as Button
	if atk:
		atk.pressed.connect(func(): play(resolve(ATTACK_CHAIN)))
