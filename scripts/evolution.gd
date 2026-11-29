extends Node













const Visual: = preload("res://scripts/evolution_visual.gd")
const DexData: = preload("res://scripts/dex.gd")

signal finished(evolved: bool)

const DURATION: = Visual.DURATION

var creature: Node3D
var into: = ""
var from: = ""

var owned: = true

var cancellable: = true
var _assets_ready: = false
var _t: = 0.0
var _done: = false
var _layer: CanvasLayer
var _label: RichTextLabel
var _visual: Control
var _committed: = false
var _cried: = false
var _old_name: = ""
var _restored: = false


var _learned: Array = []

var debug_cancel_at: = -1.0





static func moonlight_target(evolution: Dictionary, period: String, in_grove: bool) -> String:
	if not in_grove or period != "night":
		return ""
	if String(evolution.get("method", "")) != "moonlight":
		return ""
	return String(evolution.get("into", ""))




static func begin(host: Node, c: Node3D, target: String, owned: = true, cancellable: = true) -> Node:
	var e: Node = load("res://scripts/evolution.gd").new()
	e.creature = c
	e.into = target
	e.owned = owned
	e.cancellable = cancellable
	host.add_child(e)
	return e


func _ready() -> void :
	from = creature.species
	_old_name = creature.mon.display_name
	add_to_group("evolution")
	Game._end_fetch()
	creature.evolving = true
	_build_ui()
	_say("What? [b]%s[/b] is evolving!" % _old_name, _stop_keys() if owned and cancellable else "")
	if not _visual.assets_ready:
		await _visual.prepared
	if not is_instance_valid(creature) or _done:
		return
	await preload("res://scripts/pokemon_sprites.gd").prepare_species(into)
	if not is_instance_valid(creature) or _done:
		return
	_visual.bind_world(creature)
	_assets_ready = true
	Audio.push_music("evolution", "music/evolution", 0.6)
	Audio.start_loop("evo_charge", "sfx/evolution/evo_charge")
	_update_visual()


func _build_ui() -> void :
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_visual = Visual.new()
	_visual.from_species = from
	_visual.into_species = into
	_layer.add_child(_visual)
	_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: = PanelContainer.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	sb.set_corner_radius_all(10)
	sb.border_color = Color(1, 0.95, 0.7, 0.8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_top = -150
	panel.offset_bottom = -96
	panel.offset_left = -330
	panel.offset_right = 330
	_layer.add_child(panel)
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.add_theme_font_size_override("normal_font_size", 22)
	_label.add_theme_font_size_override("bold_font_size", 22)
	panel.add_child(_label)


func _say(text: String, keys: = "") -> void :
	_label.text = "[center]%s%s[/center]" % [text, keys]


func _update_visual() -> void :
	_visual.seek(_t)



func _stop_keys() -> String:
	var caps: PackedStringArray = ControlsScreen.display_keys(["evo_cancel"])
	var key: = caps[0] if caps.size() > 0 else "B"
	return "\n[color=#ffd970][%s][/color] [color=#c9d3e0]Stop evolution[/color]" % key



func _continue_keys() -> String:
	var key: = Controls.key_label("confirm")
	if key == "":
		return "\n[color=#ffd970]continue[/color]"
	return "\n[color=#ffd970][%s][/color] [color=#c9d3e0]continue[/color]" % key


func _process(delta: float) -> void :
	if _done:
		return
	if not is_instance_valid(creature):
		_finish(false, "")
		return
	if not _assets_ready:
		return
	_t += delta
	if cancellable and owned and not _committed\
	and ((debug_cancel_at >= 0.0 and _t >= debug_cancel_at) or Input.is_action_pressed("evo_cancel")):
		_cancel()
		return
	if _t >= Visual.RELEASE and not _committed:
		_commit()
	if _t >= Visual.CRY_AT and not _cried:
		_cried = true
		Audio.jingle("music/evolution_done")
		Audio.cry(into)
	_update_visual()
	if _t >= DURATION:
		_complete()


func _cancel() -> void :
	if _done or _committed or not owned or not cancellable:
		return
	Audio.stop_loop("evo_charge")
	Audio.play("sfx/evolution/evo_cancel")
	creature.mon.evo_cancelled_level = creature.mon.level
	_visual.seek(0.0)
	_finish(false, "Huh? [b]%s[/b] stopped evolving!" % creature.mon.display_name)



func _commit() -> void :
	if _committed:
		return
	_committed = true
	Audio.stop_loop("evo_charge")
	Audio.play("sfx/evolution/evo_flash")
	_say("What? [b]%s[/b] is evolving!" % _old_name)
	var before: Array = creature.mon.moves.duplicate()
	var missed: Array = creature.mon.evolve(into)
	_learned = creature.mon.moves.filter( func(id): return not before.has(id))
	for id in missed:
		Progression.queue_move(creature.mon, id)
	creature.species = into
	creature.moves = []
	creature.apply_species(false)



func _complete() -> void :
	if _done:
		return
	_commit()
	_t = DURATION
	_update_visual()
	var congrats: = "Congratulations! Your [b]%s[/b] evolved into [b]%s[/b]!" % [_old_name, into]
	if not owned:
		congrats = "[b]%s[/b] evolved into [b]%s[/b]!" % [_old_name, into]
	_finish(true, congrats)


func _finish(evolved: bool, text: String) -> void :
	if _done:
		return
	_done = true

	if text != "":
		await _line(text)
	for id in _learned:
		var who: String = creature.mon.display_name if is_instance_valid(creature) else into
		await _line("%s learned %s!" % [who, String(DexData.move(id).get("name", id))])
	_restore()
	finished.emit(evolved)
	queue_free()


func _restore() -> void :
	if _restored:
		return
	_restored = true
	remove_from_group("evolution")
	if is_instance_valid(_visual):
		_visual.release_world()
	if is_instance_valid(Audio) and Audio.is_inside_tree():
		Audio.stop_loop("evo_charge")
		Audio.pop_music("evolution", 0.8)
	if is_instance_valid(creature):
		creature.evolving = false
		creature.sprite.modulate = creature.base_tint()
		if creature.is_inside_tree():
			creature.refresh_label()


func _exit_tree() -> void :
	_restore()




func _line(text: String) -> void :
	_say(text, _continue_keys())
	await Battle.wait_confirm()
