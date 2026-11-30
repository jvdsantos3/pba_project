extends Control






const BreederLevel: = preload("res://scripts/stats/breeder_level.gd")
const UI: = preload("res://scripts/ui/ui_draw.gd")
const Herd: = preload("res://scripts/world/herd.gd")

const HEIGHT: = 34.0
const MAX_DISTANCE: = 22.0
const GENDER_PAD: = 6.0
const ICON: = 16.0
const ICON_PAD: = 6.0
const GOLD: = Color("f8c838")


const POTENTIAL_ICONS: = {
	"common": preload("res://assets/ui/breeder/potential_common.png"), 
	"good": preload("res://assets/ui/breeder/potential_good.png"), 
	"great": preload("res://assets/ui/breeder/potential_great.png"), 
	"excellent": preload("res://assets/ui/breeder/potential_excellent.png"), 
	"perfect": preload("res://assets/ui/breeder/potential_perfect.png"), 
}

var body: Node3D
var requested: = false
var _title: = ""
var _level: = 0
var _gender: = ""
var _show_sex: = false
var _band: = ""
var _shiny: = false
var _caught: = false
var _herd_pips: Array = []
var _breeder_lv: = -1
var _width: = 120.0
var _plate: = StyleBoxFlat.new()


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_plate.bg_color = Color("0f172a", 0.96)
	_plate.border_color = Color("64748b")
	_plate.set_border_width_all(2)
	_plate.set_corner_radius_all(8)
	_plate.shadow_color = Color(0, 0, 0, 0.3)
	_plate.shadow_size = 3


func update_mon(mon: RefCounted) -> void :
	var title: String = str(mon.species).to_upper()
	var level: int = mon.level

	var lv: int = Game.state.breeder_level()
	var sex: bool = BreederLevel.sex_visible(lv)
	var gender: String = str(mon.gender) if sex else ""
	var band: String = BreederLevel.icon_band(BreederLevel.total_ivs(mon.ivs), lv)
	var caught: bool = Game.state.dex_caught.has(mon.species)
	var shiny: bool = bool(mon.shiny)
	if title == _title and level == _level and gender == _gender and sex == _show_sex and band == _band and caught == _caught and shiny == _shiny:
		return
	_shiny = shiny
	_plate.border_color = GOLD if shiny else Color("64748b")
	_plate.bg_color = Color("2a1f05", 0.96) if shiny else Color("0f172a", 0.96)
	_caught = caught
	_title = title
	_level = level
	_gender = gender
	_show_sex = sex
	_band = band
	_relayout()


func _relayout() -> void :
	var name_width: = UiKit.header_font().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var level_width: = UiKit.body_font().get_string_size(TranslationServer.translate("Lv. %d") % _level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_width = name_width + level_width + 34.0
	if _gender != "":
		_width += UiKit.body_font().get_string_size("♀", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + GENDER_PAD
	if _band != "":
		_width += ICON + ICON_PAD
	if _caught:
		_width += ICON + ICON_PAD
	size = Vector2(_width, HEIGHT + 8.0)
	queue_redraw()


func _process(_delta: float) -> void :
	visible = false
	if Game.night_prologue_active():
		return
	if not requested or not is_instance_valid(body) or not body.is_visible_in_tree():
		return
	if not body.is_wild or body.trainer_owned or body.mode not in [body.Mode.WANDER, body.Mode.IDLE]:
		return
	var lv: int = Game.state.breeder_level()
	if lv != _breeder_lv and body.mon != null:
		update_mon(body.mon)
	_breeder_lv = lv
	if body.mon != null and Game.state.dex_caught.has(body.mon.species) != _caught:
		update_mon(body.mon)
	var pips: = Herd.pips(body)
	if pips != _herd_pips:
		_herd_pips = pips
		queue_redraw()
	var camera: = get_viewport().get_camera_3d()
	if camera == null:
		return
	var anchor: Vector3 = body.head_pos(0.25)
	if camera.is_position_behind(anchor) or camera.global_position.distance_to(anchor) > MAX_DISTANCE:
		return
	position = camera.unproject_position(anchor) - Vector2(_width * 0.5, HEIGHT + 8.0)
	visible = get_viewport_rect().intersects(Rect2(position, size))


func _draw() -> void :
	draw_style_box(_plate, Rect2(0, 0, _width, HEIGHT))
	UI.herd_pips(self, Vector2(_width * 0.5 - (_herd_pips.size() - 1) * 4.0, 0.0), _herd_pips)
	var f: = UiKit.header_font()
	var x: = 12.0
	if _caught:
		UI.ball_icon(self, Rect2(x - 1.0, (HEIGHT - ICON) * 0.5 - 1.0, ICON + 2.0, ICON + 2.0))
		x += ICON + ICON_PAD

	if _band != "" and POTENTIAL_ICONS.has(_band):
		draw_texture_rect(POTENTIAL_ICONS[_band], Rect2(x, (HEIGHT - ICON) * 0.5, ICON, ICON), false)
		x += ICON + ICON_PAD
	var shown: = _title
	draw_string(f, Vector2(x, 23), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD if _shiny else UiKit.WHITE)
	var name_width: = f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x

	if _gender != "":
		var male: = _gender == "male"
		draw_string(UiKit.body_font(), Vector2(x + name_width + GENDER_PAD, 22), "♂" if male else "♀", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.BLUE if male else Color("fb7185"))
	var level_text: = TranslationServer.translate("Lv. %d") % _level
	var level_width: = UiKit.body_font().get_string_size(level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(UiKit.body_font(), Vector2(_width - level_width - 12, 23), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.SLATE_300)
	draw_colored_polygon(PackedVector2Array([Vector2(_width * 0.5 - 6, HEIGHT + 3), Vector2(_width * 0.5 + 6, HEIGHT + 3), Vector2(_width * 0.5, HEIGHT + 9)]), UiKit.SLATE_200)
