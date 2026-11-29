extends Node3D

const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
var panel: Control
var frame: Control
var challenge_buttons: Array[Button] = []
var difficulty_buttons: = {}
var difficulty_label: Label
var period_buttons: = {}
var details: Label
var board_title: Label
var board_rows: VBoxContainer
var reset_label: Label
var status: Label
var ranked_button: Button
var practice_button: Button
var navigation_help: PkHintBar
var selected: = {}
var period: = "day"
var entered: = false
var busy: = false
var ranked: = false
var last_attempt: = {}
var _all_buttons: Array[Button] = []
var _load_version: = 0
var _resets_at: = 0.0
var columns: HBoxContainer
var picker: Control
var mode_label: Label
var mode: = "underdog"
var mode_subtitle: Label
var board_subtitle: Label
var metric_label: Label
var brief_title: Label
var opponents: HBoxContainer
var trainer_label: Label
var _category_selection: = {}
var _board_available: = false

class ChallengeButton extends Button:
	var definition: = {}
	var portrait: Texture2D
	var cleared: Array[bool] = []
	func _init() -> void :
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw() -> void :
		var rental: bool = definition.mode == "rental"
		if portrait:
			var available: = Vector2(34, 40)
			var fitted: = portrait.get_size() * minf(available.x / portrait.get_width(), available.y / portrait.get_height())
			draw_texture_rect(portrait, Rect2(Vector2(14, (size.y - fitted.y) * 0.5), fitted), false)
		var title: String = definition.name if rental else "%s → %s" % [definition.rental.species, definition.opponent.species]
		draw_string(UiKit.header_font(), Vector2(60, 20), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 128, 17, UiKit.accent_dark() if button_pressed else UiKit.INK)
		var subtitle: String = {"water": "Water arena", "rock": "Rock arena", "grass": "Forest arena", "neutral": "Neutral arena"}[definition.get("arena_id", "neutral")] if rental else "Fixed rental duel"
		draw_string(UiKit.small_font(), Vector2(60, 35), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - 128, 10, UiKit.SLATE_500)
		for i in 3:
			draw_circle(Vector2(size.x - 56 + i * 11, size.y * 0.5), 3, UiKit.accent() if i < cleared.size() and cleared[i] else UiKit.SLATE_200)
		draw_string(UiKit.header_font(), Vector2(size.x - 18, size.y * 0.5 + 6), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.accent() if button_pressed else UiKit.SLATE_300)


func _ready() -> void :
	add_to_group("battle_tower_room")
	UiKit.setup_input()
	var layer: = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	panel = Control.new()
	panel.theme = UiKit.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)
	var shade: = ColorRect.new()
	shade.color = UiKit.SLATE_950
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(shade)
	frame = Panel.new()
	frame.add_theme_stylebox_override("panel", UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_700, 16))
	frame.clip_contents = true
	panel.add_child(frame)
	var header: = PkHeaderBar.new()
	_place(header, frame, Rect2(0, 0, 1152, 52))
	header.screen_title = "BATTLE TOWER"
	var location: = label(frame, "VERMILION", 10, UiKit.pixel_font())
	location.position = Vector2(300, 20)
	location.add_theme_color_override("font_color", UiKit.SLATE_300)
	trainer_label = label(frame, "", 16, UiKit.header_font())
	trainer_label.position = Vector2(912, 16)
	trainer_label.size = Vector2(216, 24)
	trainer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	trainer_label.add_theme_color_override("font_color", UiKit.WHITE)
	columns = HBoxContainer.new()
	_place(columns, frame, Rect2(16, 68, 1120, 454))
	columns.add_theme_constant_override("separation", 16)
	var left: = VBoxContainer.new()
	left.custom_minimum_size.x = 420
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	var category: = HBoxContainer.new()
	category.custom_minimum_size.y = 36
	left.add_child(category)
	button(category, "‹", _cycle_mode).custom_minimum_size = Vector2(36, 36)
	var category_title: = VBoxContainer.new()
	category_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category_title.add_theme_constant_override("separation", 0)
	category.add_child(category_title)
	mode_label = label(category_title, "", 18, UiKit.header_font())
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_subtitle = label(category_title, "", 11, UiKit.small_font())
	mode_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_subtitle.add_theme_color_override("font_color", UiKit.SLATE_500)
	button(category, "›", _cycle_mode).custom_minimum_size = Vector2(36, 36)
	var choices: = VBoxContainer.new()
	choices.custom_minimum_size.y = 254
	choices.add_theme_constant_override("separation", 5)
	left.add_child(choices)
	var challenge_group: = ButtonGroup.new()
	for d in BattleTower.challenges:
		var b: = ChallengeButton.new()
		b.definition = d
		b.portrait = load("res://assets/ui/portraits/trainers/" + String(d.trainer_class) + "_1.png") if BattleTower.is_rental(d) else PokemonSprites.icon_fitted(String(d.rental.species), 40)
		b.custom_minimum_size.y = 46
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = challenge_group
		b.pressed.connect(_select.bind(d))
		b.focus_entered.connect(_focus_challenge.bind(d))
		choices.add_child(b)
		_style_button(b)
		b.add_theme_stylebox_override("pressed", UiKit.pill(UiKit.card_highlight(), UiKit.accent(), 10))
		_all_buttons.append(b)
		challenge_buttons.append(b)
	var brief: = _card(left, 12)
	brief.custom_minimum_size.y = 144
	var brief_body: = VBoxContainer.new()
	brief_body.add_theme_constant_override("separation", 4)
	brief.add_child(brief_body)
	var brief_header: = HBoxContainer.new()
	brief_body.add_child(brief_header)
	brief_title = label(brief_header, "OPPONENT TEAM", 10, UiKit.pixel_font())
	brief_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(brief_header, "LEVEL 20", 11, UiKit.header_font()).add_theme_color_override("font_color", UiKit.SLATE_500)
	opponents = HBoxContainer.new()
	opponents.custom_minimum_size.y = 62
	opponents.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brief_body.add_child(opponents)
	brief_body.add_child(HSeparator.new())
	details = label(brief_body, "", 12, UiKit.small_font())
	details.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var board: = _card(columns, 12)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right: = VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	board.add_child(right)
	var board_header: = HBoxContainer.new()
	board_header.custom_minimum_size.y = 46
	board_header.add_theme_constant_override("separation", 8)
	right.add_child(board_header)
	var headings: = VBoxContainer.new()
	headings.add_theme_constant_override("separation", 0)
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_header.add_child(headings)
	board_title = label(headings, "", 21, UiKit.header_font())
	board_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	board_subtitle = label(headings, "", 11, UiKit.small_font())
	board_subtitle.add_theme_color_override("font_color", UiKit.SLATE_500)
	board_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for direction in [-1, 1]:
		if direction == 1:
			difficulty_label = label(board_header, "EASY", 14, UiKit.header_font())
			difficulty_label.custom_minimum_size.x = 68
			difficulty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b: = button(board_header, "‹" if direction == -1 else "›", _cycle_difficulty.bind(direction))
		b.custom_minimum_size = Vector2(32, 32)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = "Previous difficulty" if direction == -1 else "Next difficulty"
		difficulty_buttons["previous" if direction == -1 else "next"] = b
	var periods: = HBoxContainer.new()
	periods.add_theme_constant_override("separation", 4)
	right.add_child(periods)
	var period_group: = ButtonGroup.new()
	for key in ["day", "week"]:
		var b: = button(periods, "TODAY" if key == "day" else "THIS WEEK", _set_period.bind(key))
		b.custom_minimum_size.y = 34
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = period_group
		b.add_theme_stylebox_override("pressed", UiKit.pill(UiKit.accent(), UiKit.accent(), 7))
		period_buttons[key] = b
	var table_header: = HBoxContainer.new()
	right.add_child(table_header)
	label(table_header, "RANK", 9, UiKit.pixel_font()).custom_minimum_size.x = 48
	label(table_header, "TRAINER", 9, UiKit.pixel_font()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metric_label = label(table_header, "TIME", 9, UiKit.pixel_font())
	metric_label.custom_minimum_size.x = 96
	metric_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var scroll: = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	board_rows = VBoxContainer.new()
	board_rows.add_theme_constant_override("separation", 1)
	board_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(board_rows)
	reset_label = label(right, "", 10, UiKit.small_font())
	reset_label.add_theme_color_override("font_color", UiKit.SLATE_500)
	var action_strip: = Panel.new()
	action_strip.add_theme_stylebox_override("panel", UiKit.pill(UiKit.WHITE, UiKit.SLATE_200, 0))
	_place(action_strip, frame, Rect2(0, 538, 1152, 64))
	var actions: = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_place(actions, action_strip, Rect2(16, 10, 1120, 44))
	button(actions, "‹ RETURN TO LOBBY", close)
	status = label(actions, "", 11, UiKit.small_font())
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.custom_minimum_size.x = 300
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	practice_button = button(actions, "PRACTICE", _fight_pressed.bind(false))
	practice_button.custom_minimum_size.x = 126
	ranked_button = button(actions, "RANKED · CHOOSE TEAM →", _fight_pressed.bind(true))
	ranked_button.custom_minimum_size.x = 232
	ranked_button.add_theme_stylebox_override("normal", UiKit.pill(UiKit.accent(), UiKit.accent(), 8))
	ranked_button.add_theme_stylebox_override("hover", UiKit.pill(UiKit.accent_dark(), UiKit.accent(), 8))
	ranked_button.add_theme_color_override("font_color", UiKit.WHITE)
	ranked_button.add_theme_color_override("font_hover_color", UiKit.WHITE)
	ranked_button.add_theme_color_override("font_focus_color", UiKit.WHITE)
	var footer: = Panel.new()
	footer.add_theme_stylebox_override("panel", UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_700, 0))
	_place(footer, frame, Rect2(0, 602, 1152, 46))
	navigation_help = PkHintBar.new()
	navigation_help.show_background = false
	_place(navigation_help, footer, Rect2(14, 9, 1120, 28))
	_navigation_hints()
	picker = preload("res://scripts/ui/pc_panel.gd").new()
	layer.add_child(picker)
	picker.selection_confirmed.connect(_team_confirmed)
	picker.selection_cancelled.connect(_cancel_picker)
	panel.resized.connect(_layout)
	_layout()
	panel.hide()

func _place(node: Control, parent: Node, rect: Rect2) -> void :
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _layout() -> void :
	var view: = get_viewport().get_visible_rect().size
	var fit: = minf(1.0, minf((view.x - 32) / 1152.0, (view.y - 32) / 648.0))
	frame.size = Vector2(1152, 648)
	frame.scale = Vector2.ONE * fit
	frame.position = (view - frame.size * fit) * 0.5

func _card(parent: Node, margin: int) -> PanelContainer:
	var card: = PanelContainer.new()
	var style: = UiKit.pill(UiKit.WHITE, UiKit.SLATE_200, 12)
	style.set_content_margin_all(margin)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	return card

func label(parent: Node, value: String, font_size: int, font: Font = null) -> Label:
	var l: = Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_font_override("font", font if font != null else UiKit.body_font())
	parent.add_child(l)
	return l

func _style_button(b: Button) -> void :
	b.add_theme_font_size_override("font_size", 15)
	for kind in ["normal", "hover", "pressed", "disabled"]:
		var fill: Color = {"normal": UiKit.WHITE, "hover": UiKit.SLATE_100, "pressed": UiKit.accent_dark(), "disabled": UiKit.SLATE_100}[kind]
		var style: = UiKit.pill(fill, UiKit.SLATE_200, 8)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		b.add_theme_stylebox_override(kind, style)
	var focus_style: = UiKit.pill(Color.TRANSPARENT, UiKit.accent(), 8)
	focus_style.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", focus_style)
	b.add_theme_color_override("font_focus_color", UiKit.INK)

func button(parent: Node, value: String, action: Callable) -> Button:
	var b: = Button.new()
	b.text = value
	b.custom_minimum_size.y = 36
	b.pressed.connect(action)
	parent.add_child(b)
	_style_button(b)
	_all_buttons.append(b)
	return b

func _navigation_hints() -> void :
	navigation_help.set_hints([
		[["pk_up", "pk_down"], "Challenge"], [["pk_left", "pk_right"], "Type"], 
		[["pk_prev", "pk_next"], "Difficulty"], ["pk_start", "Period"], 
		["pk_ok", "Select"], ["pk_back", "Back"]])

func _process(_delta: float) -> void :
	var p: = Game.get_player()
	if p == null:
		return
	var at: = to_local(p.global_position)
	var inside: = absf(at.x) < 14.0 and absf(at.z) < 12.0
	if inside and not entered:
		entered = true
		var first: bool = not Game.flags.get("tower_visited", false)
		Game.flags["tower_visited"] = true
		Analytics.track("tower_entered", {"first_visit": first})
	elif not inside:
		entered = false
	if panel.visible and _resets_at > 0:
		var remaining: = maxi(0, int(_resets_at - Time.get_unix_time_from_system()))
		reset_label.text = "Resets in %dh %dm • UTC • %s speed" % [int(remaining / 3600), int(remaining / 60) % 60, "Fast" if Settings.battle_speed == 1 else "Slow"]

func _input(event: InputEvent) -> void :
	if not panel.visible or busy or picker.visible:
		return

	if event.is_action_pressed("pk_prev"):
		_cycle_difficulty(-1)
	elif event.is_action_pressed("pk_next"):
		_cycle_difficulty(1)
	elif event.is_action_pressed("pk_start"):
		_set_period("week" if period == "day" else "day")
	elif event.is_action_pressed("pk_left") or event.is_action_pressed("pk_right"):
		var focused: = get_viewport().gui_get_focus_owner()
		if focused in challenge_buttons:
			_cycle_mode()
		elif focused != null:
			var next: = focused.find_valid_focus_neighbor(SIDE_LEFT if event.is_action_pressed("pk_left") else SIDE_RIGHT)
			if next != null:
				next.grab_focus()
	elif event.is_action_pressed("pk_up") or event.is_action_pressed("pk_down"):
		var focused: = get_viewport().gui_get_focus_owner()
		if focused != null:
			var next: = focused.find_valid_focus_neighbor(SIDE_TOP if event.is_action_pressed("pk_up") else SIDE_BOTTOM)
			if next != null:
				next.grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void :
	if not panel.visible or busy:
		return
	if event.is_action_pressed("pk_back"):
		get_viewport().set_input_as_handled()
		if picker.visible:
			_cancel_picker()
		else:
			close()
	elif event.is_action_pressed("pk_ok"):
		var focused: = get_viewport().gui_get_focus_owner() as Button
		if focused != null and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()

func open() -> void :
	if busy or BattleTower.running:
		return
	Game.menu_open = true
	Game.get_player().controls_enabled = false
	panel.show()
	BattleTower.restore_team_preference()
	if selected.is_empty():
		selected = BattleTower.challenges[0]
	_refresh_selection()
	load_board()
	challenge_buttons[BattleTower.challenges.find(selected)].grab_focus()

func _focus_challenge(def: Dictionary) -> void :
	if not busy and selected.get("id", "") != def.id:
		_select(def)

func _select(def: Dictionary) -> void :
	if busy or selected.get("id", "") == def.id:
		return
	if not last_attempt.is_empty():
		Analytics.track("challenge_result_action", BattleTower.props().merged({"action": "change_challenge"}))
	last_attempt = {}
	selected = def
	mode = String(def.mode)
	status.text = ""
	_refresh_selection()
	load_board()
	Analytics.track("challenge_viewed", {"challenge_id": def.id, "challenge_revision": def.revision, "difficulty": BattleTower.difficulty, "mode": def.mode, "arena_id": def.get("arena_id", "neutral"), "arena_revision": def.get("arena_revision", 1)})

func _cycle_mode() -> void :
	if busy:
		return
	var next_mode: = "rental" if mode == "underdog" else "underdog"
	for d in BattleTower.challenges:
		if d == _category_selection.get(next_mode, {}) or (d.mode == next_mode and not _category_selection.has(next_mode)):
			_select(d)
			challenge_buttons[BattleTower.challenges.find(d)].grab_focus()
			return

func _refresh_selection() -> void :
	mode = String(selected.mode)
	_category_selection[mode] = selected
	var rental: bool = BattleTower.is_rental(selected)
	mode_label.text = "TOWER CLASH" if rental else "UNDERDOG"
	mode_subtitle.text = "3 vs 3 · Pick your team" if rental else "1 vs 1 · Beat your evolution"
	trainer_label.text = BattleTower.public_name().to_upper()
	for i in challenge_buttons.size():
		var d: Dictionary = BattleTower.challenges[i]
		var b: = challenge_buttons[i] as ChallengeButton
		b.cleared.clear()
		for tier in BattleTower.DIFFICULTIES:
			b.cleared.append(int(BattleTower.records(d, tier).get("wins", 0)) > 0)
		b.visible = d.mode == mode
		b.set_pressed_no_signal(d.id == selected.id)
		b.queue_redraw()
	var visible_buttons: Array[Button] = []
	for b in challenge_buttons:
		if b.visible:
			visible_buttons.append(b)
	for i in visible_buttons.size():
		visible_buttons[i].focus_neighbor_bottom = visible_buttons[i].get_path_to(visible_buttons[i + 1] if i + 1 < visible_buttons.size() else practice_button)
		if i > 0:
			visible_buttons[i].focus_neighbor_top = visible_buttons[i].get_path_to(visible_buttons[i - 1])
	practice_button.focus_neighbor_top = practice_button.get_path_to(visible_buttons.back())
	ranked_button.focus_neighbor_top = ranked_button.get_path_to(visible_buttons.back())
	difficulty_label.text = BattleTower.difficulty.to_upper()
	for key in period_buttons:
		period_buttons[key].set_pressed_no_signal(key == period)
		period_buttons[key].add_theme_color_override("font_focus_color", UiKit.WHITE if key == period else UiKit.INK)
	ranked_button.text = "RANKED · CHOOSE TEAM →" if rental else "RANKED · START DUEL →"
	board_title.text = String(selected.name)
	board_subtitle.text = "Most ranked wins · Each victory adds one" if rental else "Fastest winning time · Lower is better"
	metric_label.text = "WINS" if rental else "TIME"
	brief_title.text = "OPPONENT TEAM" if rental else "YOUR RENTAL / OPPONENT"
	for child in opponents.get_children():
		opponents.remove_child(child)
		child.queue_free()
	var team: Array = selected.teams[BattleTower.difficulty] if rental else [selected.rental, selected.opponent]
	for i in team.size():
		if not rental and i == 1:
			var vs: = label(opponents, "VS", 12, UiKit.header_font())
			vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			vs.add_theme_color_override("font_color", UiKit.DIM)
		var mon: = VBoxContainer.new()
		mon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mon.add_theme_constant_override("separation", 0)
		opponents.add_child(mon)
		var icon: = TextureRect.new()
		icon.texture = PokemonSprites.icon_fitted(String(team[i].species), 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size.y = 40
		mon.add_child(icon)
		var name_label: = label(mon, String(team[i].species), 12, UiKit.header_font())
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var effects: = {"water": "Water arena · Water & platforms", "rock": "Rock arena · Rock / Ground ×1.3", 
		"grass": "Forest arena · Grass / Bug ×1.3", "neutral": "Neutral arena · No terrain bonus"}
	details.text = effects[selected.get("arena_id", "neutral")]
	if status.text == "":
		status.text = "Choose 3 from 30 rentals\nSame pool on every difficulty" if rental else "One fixed matchup. Your best time counts.\nRental provided · Level 20"

func _cycle_difficulty(direction: int) -> void :
	var tiers: Array = BattleTower.DIFFICULTIES.keys()
	var index: = tiers.find(BattleTower.difficulty)
	_set_difficulty(String(tiers[posmod(index + direction, tiers.size())]))

func _set_difficulty(tier: String) -> void :
	if busy:
		return
	last_attempt = {}
	BattleTower.difficulty = tier
	status.text = ""
	_refresh_selection()
	load_board()
	Analytics.track("challenge_difficulty_selected", {"challenge_id": selected.id, "challenge_revision": selected.revision, "difficulty": tier})

func _set_period(key: String) -> void :
	if busy:
		return
	period = key
	_refresh_selection()
	load_board()

func _clear_rows() -> void :
	for child in board_rows.get_children():
		board_rows.remove_child(child)
		child.queue_free()

func load_board() -> void :
	_load_version += 1
	var version: = _load_version
	_resets_at = 0.0
	_board_available = false
	ranked_button.disabled = true
	reset_label.text = "Daily: 00:00 UTC • Weekly: Monday 00:00 UTC"
	_clear_rows()
	label(board_rows, "Loading leaderboard…", 14, UiKit.small_font())
	await get_tree().create_timer(0.15).timeout
	if version != _load_version or not panel.visible:
		return
	var board: Dictionary = await BattleTower.board(selected, period)
	if version != _load_version or not panel.visible:
		return
	render_board(board)
	Analytics.track("challenge_leaderboard_viewed", {"challenge_id": selected.id, "challenge_revision": selected.revision, "difficulty": BattleTower.difficulty, "period": period, "loaded": not board.is_empty(), "mode": selected.mode, "metric": "wins" if BattleTower.is_rental(selected) else "time", "arena_id": selected.get("arena_id", "neutral"), "arena_revision": selected.get("arena_revision", 1)})

func _board_message(title: String, body: String) -> void :
	var box: = VBoxContainer.new()
	box.custom_minimum_size.y = 250
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	board_rows.add_child(box)
	var heading: = label(box, title, 20, UiKit.header_font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var description: = label(box, body, 13, UiKit.small_font())
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", UiKit.SLATE_500)

func render_board(board: Dictionary) -> void :
	_clear_rows()
	_board_available = not board.is_empty()
	ranked_button.disabled = not _board_available
	if board.is_empty():
		_board_message("Leaderboard unavailable", "You can still play Practice.\nYour local records will be saved.")
		return
	_resets_at = float(board.get("resets_at", 0))
	var entries: Array = board.get("entries", [])
	if entries.is_empty():
		_board_message("Be the first to clear it", "No ranked wins for this challenge yet.\nPlay a ranked match to join the board.")
		return
	label(board_rows, "TOP 5", 10, UiKit.pixel_font()).custom_minimum_size.y = 20
	var shown: Array = []
	for entry in entries.slice(0, 5):
		add_time(entry)
		shown.append(entry.player_id)
	if board.get("personal") is Dictionary:
		var nearby: Array = board.get("nearby", []).filter( func(e): return not shown.has(e.player_id))
		if not nearby.is_empty():
			var divider: = label(board_rows, "···  YOUR POSITION  ···", 11, UiKit.header_font())
			divider.custom_minimum_size.y = 23
			divider.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			divider.add_theme_color_override("font_color", UiKit.SLATE_500)
			for entry in nearby:
				add_time(entry)
	else:
		label(board_rows, "Win a ranked attempt to see your position.", 12, UiKit.small_font())

func add_time(entry: Dictionary) -> void :
	var me: bool = String(entry.player_id) == BattleTower.player_id
	var row: = PanelContainer.new()
	row.custom_minimum_size.y = 25
	var row_style: = UiKit.pill(UiKit.card_highlight() if me else Color.TRANSPARENT, Color.TRANSPARENT, 4)
	row_style.content_margin_left = 6
	row_style.content_margin_right = 6
	row_style.content_margin_top = 0
	row_style.content_margin_bottom = 0
	if me:
		row_style.border_width_left = 3
		row_style.border_color = UiKit.accent()
	row.add_theme_stylebox_override("panel", row_style)
	board_rows.add_child(row)
	var row_columns: = HBoxContainer.new()
	row_columns.add_theme_constant_override("separation", 4)
	row.add_child(row_columns)
	var rank: = label(row_columns, "#%d" % int(entry.rank), 14, UiKit.header_font())
	rank.custom_minimum_size.x = 42
	rank.add_theme_color_override("font_color", UiKit.accent_dark() if me else UiKit.SLATE_500)
	var name_label: = label(row_columns, String(entry.name) + (" (YOU)" if me else ""), 13, UiKit.small_font())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var metric: = str(int(entry.get("wins", 0))) if BattleTower.is_rental(selected) else BattleTower.format_time(float(entry.time_ms))
	var value: = label(row_columns, metric, 16, UiKit.header_font())
	value.custom_minimum_size.x = 92
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if me:
		value.add_theme_color_override("font_color", UiKit.accent_dark())

func _fight_pressed(is_ranked: bool) -> void :
	ranked = is_ranked
	if not last_attempt.is_empty():
		Analytics.track("challenge_result_action", BattleTower.props().merged({"action": "retry"}))
	if BattleTower.is_rental(selected):
		_open_picker()
	else:
		await fight("retry" if not last_attempt.is_empty() else "selection")

func _open_picker() -> void :
	if busy or not BattleTower.is_rental(selected):
		return
	_load_version += 1
	panel.hide()
	var pool: Array = BattleTower.rental_pool.map( func(d): return BattleTower.make_mon(d, 20))
	var team: Array = []
	for id in BattleTower.rental_team:
		var index: int = BattleTower.rental_pool.find(BattleTower.rental_def(id))
		if index >= 0:
			team.append(pool[index])
	picker.open_selection(pool, team, "RENTAL TEAM")
	ranked_button.disabled = true
	practice_button.disabled = true
	navigation_help.set_hints([["pk_ok", "Pick / inspect"], ["pk_back", "Back to challenges"]])

func _cancel_picker() -> void :
	picker.set("_open", false)
	picker.hide()
	panel.show()
	Game.menu_open = true
	ranked_button.disabled = not _board_available
	practice_button.disabled = false
	_refresh_selection()
	_navigation_hints()
	practice_button.grab_focus()
	load_board()

func _team_confirmed(team: Array) -> void :
	BattleTower.rental_team.clear()
	for mon in team:
		for d in BattleTower.rental_pool:
			if d.species == mon.species:
				BattleTower.rental_team.append(String(d.id))
	Game.flags["tower_rental_team"] = BattleTower.rental_team.duplicate()
	_cancel_picker()
	await fight("retry" if not last_attempt.is_empty() else "selection")

func fight(source: String) -> void :
	if busy:
		return
	busy = true
	_load_version += 1
	for b in _all_buttons:
		b.disabled = true
	status.text = "Preparing your rental…"
	Game.menu_open = false
	var trainer: Node3D = get_parent().get_node("NPC_TowerTrainer")
	BattleTower.prepared.connect(panel.hide, CONNECT_ONE_SHOT)
	last_attempt = await BattleTower.run(selected, trainer, get_parent().global_position + Vector3(0, 0, -2), ranked, source)
	if BattleTower.prepared.is_connected(panel.hide):
		BattleTower.prepared.disconnect(panel.hide)
	busy = false
	for b in _all_buttons:
		b.disabled = false
	if last_attempt.is_empty():
		close()
		return
	Game.menu_open = true
	Game.get_player().controls_enabled = false
	trainer.position = Vector3(9, 0, -2)
	panel.show()
	var submission: = String(last_attempt.get("submission_state", "practice"))
	var summary: = {"practice": "Practice · Local result saved", "confirmed": "Ranked result confirmed", "not_submitted": "Submission unconfirmed · Local result saved"}
	status.text = "%s%s\n%s" % [String(last_attempt.result).to_upper(), " · NEW BEST" if last_attempt.new_best else "", 
		summary.get(submission, "Choose Practice · Leaderboard unavailable") if last_attempt.result != "unavailable" else "Choose Practice · Leaderboard unavailable"]
	status.tooltip_text = String(last_attempt.ranking_status)
	_refresh_selection()
	load_board()
	practice_button.grab_focus()

func close() -> void :
	if picker.visible:
		_cancel_picker()
		return
	if busy:
		return
	if not last_attempt.is_empty():
		Analytics.track("challenge_result_action", BattleTower.props().merged({"action": "lobby"}))
	last_attempt = {}
	_load_version += 1
	panel.hide()
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Battle.in_battle:
		p.controls_enabled = true
	SaveGame.autosave()
