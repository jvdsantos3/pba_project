extends Control


const DISCOVERY_SOUND: = "sfx/world/discovery"
const INK: = Color("f7efd5")
var pending_id: = ""
var pending_name: = ""
var elapsed: = -1.0
var title: Label
var region: Label


static func eligible(id: String) -> bool:
	return id == "cinnabar_island" or id.begins_with("route_") or id.ends_with("_town") or id.ends_with("_city")


func _ready() -> void :
	add_to_group("place_name_card")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title = _label(32)
	region = _label(14)
	region.text = "K A N T O"
	visible = false
	Audio.stream(DISCOVERY_SOUND)


func _label(font_size: int) -> Label:
	var label: = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiKit.pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_outline_color", Color("17232b"))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func request(id: String, place_name: String) -> void :
	pending_id = ""
	elapsed = -1.0
	visible = false
	if eligible(id) and not Game.flags.get("place_discovered_" + id, false):
		pending_id = id
		pending_name = place_name


func show_secret(place_name: String) -> void :
	pending_id = ""
	title.text = place_name.to_upper()
	region.text = "AREA SEGRETA"
	elapsed = 0.0


func _process(delta: float) -> void :
	var hud: = Game.get_hud()
	var interrupted: bool = Transitions.busy() or Battle.in_battle or (hud != null and hud.is_dialog_open())
	if interrupted:
		visible = false
		return
	if pending_id != "":
		Game.flags["place_discovered_" + pending_id] = true
		pending_id = ""
		region.text = "K A N T O"
		title.text = pending_name.to_upper()
		elapsed = 0.0
		Audio.play_exact(DISCOVERY_SOUND, -7.0)
	if elapsed < 0.0:
		return
	elapsed += delta
	visible = elapsed < 4.2
	if not visible:
		elapsed = -1.0
		return
	modulate.a = minf(clampf(elapsed / 0.8, 0.0, 1.0), clampf((4.2 - elapsed) / 1.0, 0.0, 1.0))
	var font_size: = mini(48, int(size.x * 0.86 / maxf(title.text.length(), 1)))
	title.add_theme_font_size_override("font_size", font_size)
	title.position = Vector2(0, size.y * 0.44 - 32)
	title.size = Vector2(size.x, 70)
	region.position = Vector2(0, size.y * 0.44 - 67)
	region.size = Vector2(size.x, 24)
	queue_redraw()


func _draw() -> void :

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.045, 0.065, 0.18))
	var center: = Vector2(floorf(size.x / 2), floorf(size.y * 0.44))
	_draw_lights(center)
	for y in [-94, 65]:
		var p: = center + Vector2(0, y)
		for side in [-1, 1]:
			for step in range(4):
				var x: = float(side * (24 + step * 24))
				draw_rect(Rect2(p + Vector2(minf(x, x + side * 21), step % 2 * 3), Vector2(21, 3)), INK)

			for step in range(3):
				draw_rect(Rect2(p + Vector2(side * (30 + step * 6), -6 - step * 3), Vector2(6, 3)), INK)
		for row in range(-4, 5):
			var width: = 12 if absi(row) > 2 else 18
			draw_rect(Rect2(p + Vector2( - width / 2.0, row * 3), Vector2(width, 3)), INK)
		draw_rect(Rect2(p + Vector2(-9, -1), Vector2(18, 3)), Color("26363c"))
		draw_rect(Rect2(p + Vector2(-3, -4), Vector2(6, 9)), Color("26363c"))
		draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 3)), INK)


func _draw_lights(center: Vector2) -> void :

	var reveal: = clampf(elapsed / 1.1, 0.0, 1.0)
	var width: = minf(size.x * 0.39, 410.0)
	for band in range(7, 0, -1):
		var extent: = Vector2(width + band * 12, 34 + band * 9)
		draw_rect(Rect2(center - extent, extent * 2), Color(1.0, 0.78, 0.38, 0.012 * reveal))

	var sweep: = clampf((elapsed - 0.15) / 1.3, 0.0, 1.0)
	var glint_alpha: = sin(sweep * PI) * 0.8
	for side in [-1, 1]:
		for y in [-94, 65]:
			var p: = center + Vector2(side * sweep * 120, y)
			draw_rect(Rect2(p - Vector2(9, 1), Vector2(18, 3)), Color(1, 1, 0.85, glint_alpha))
			draw_rect(Rect2(p - Vector2(1, 7), Vector2(3, 15)), Color(1, 1, 0.85, glint_alpha))

	for i in range(18):
		var phase: = fmod(float(i) * 0.618, 1.0)
		var life: = fmod(elapsed * 0.32 + phase, 1.0)
		var x: = sin(float(i) * 12.7) * width
		var p: = (center + Vector2(x, 100 - life * 210)).snapped(Vector2(3, 3))
		var alpha: = sin(life * PI) * 0.65 * reveal
		var color: = Color(1.0, 0.88, 0.57, alpha)
		draw_rect(Rect2(p, Vector2(3, 3)), color)
		if i % 4 == 0:
			draw_rect(Rect2(p + Vector2(-3, 0), Vector2(9, 3)), color)
			draw_rect(Rect2(p + Vector2(0, -3), Vector2(3, 9)), color)
