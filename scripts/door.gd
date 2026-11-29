extends Area3D


@export_file("*.tscn") var target_scene: = ""
@export var target_spawn: = ""


@export var requires_flag: = ""


@export var locked_lines: PackedStringArray = PackedStringArray()


@export var requires_item: = ""
@export var item_locked_lines: PackedStringArray = PackedStringArray()

@export var pass_flag: = ""

var _refusing: = false


func _ready() -> void :
	body_entered.connect(_on_body_entered)



func _refuse(lines: PackedStringArray) -> void :
	var h: = Game.get_hud()
	if h == null:
		return
	_refusing = true
	var p: = Dialogue.player()
	if p != null:
		p.controls_enabled = false
	h.open_dialog("", lines)
	await h.dialog_closed
	if p != null and is_instance_valid(p) and not Game.cutscene:
		p.controls_enabled = true
	_refusing = false



func _flags_met() -> bool:
	for f in requires_flag.split(",", false):
		if not Game.flags.get(f.strip_edges(), false):
			return false
	return true


func _on_body_entered(body: Node) -> void :
	if not body.is_in_group("player") or target_scene == "":
		return
	if not _flags_met():
		if locked_lines.is_empty() or _refusing or Game.is_busy():
			return
		await _refuse(locked_lines)
		return
	if requires_item != "" and not Game.flags.get(pass_flag, false) and Game.item_count(requires_item) <= 0:
		if item_locked_lines.is_empty() or _refusing or Game.is_busy():
			return
		await _refuse(item_locked_lines)
		return
	if pass_flag != "":
		Game.flags[pass_flag] = true
	Audio.play("sfx/world/door")
	Transitions.go_to(target_scene, target_spawn)
