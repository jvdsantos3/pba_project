extends Control




signal chosen(id: String)



const LINK_ITEMS: = [{"id": "devlog", "label": "DEVLOG (PATREON)"}, 
	{"id": "community", "label": "COMMUNITY (DISCORD)"}, {"id": "credits", "label": "CREDITS"}]

var list: PkMenuList
var card: PkInfoCard
var _win: PkWindow
var _root_items: Array = []
var _in_links: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win = PkWindow.new()
	_win.position = Vector2(90, 330)
	_win.custom_minimum_size = Vector2(320, 0)
	add_child(_win)
	list = PkMenuList.new()
	list.cancellable = false
	list.chosen.connect(_on_list_chosen)
	list.cancelled.connect(_close_links)
	_win.add_child(list)
	card = PkInfoCard.new()
	card.title = "CONTINUE"
	card.position = Vector2(440, 330)
	card.custom_minimum_size = Vector2(380, 0)
	card.visible = false
	add_child(card)
	visible = false


func _on_list_chosen(id: String) -> void :
	if id == "links":
		_open_links()
		return
	if _in_links:
		_close_links()
	chosen.emit(id)


func _open_links() -> void :
	_in_links = true
	card.visible = false
	list.cancellable = true
	list.set_items(LINK_ITEMS)
	list.active = true


func _close_links() -> void :
	if not _in_links:
		return
	_in_links = false
	list.cancellable = false
	list.set_items(_root_items)
	card.visible = _root_items.size() > 0 and String(_root_items[0].get("id", "")) == "continue"
	list.active = true


func open(save: Dictionary) -> void :
	var items: = []
	if not save.is_empty():
		items.append({"id": "continue", "label": "CONTINUE"})
	items += [{"id": "new_game", "label": "NEW GAME"}, {"id": "options", "label": "OPTIONS"}, 
		{"id": "links", "label": "LINKS"}]
	if not OS.has_feature("web"):
		items.append({"id": "quit", "label": "QUIT"})
	_root_items = items
	_in_links = false
	list.cancellable = false
	list.set_items(items)
	card.visible = not save.is_empty()
	if card.visible:
		card.set_rows(SaveGame.summary_rows(save))
	visible = true
	UiKit.pop_in(_win)
	if card.visible:
		UiKit.pop_in(card)
	list.active = true
