extends Control



const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const W: = 864
const H: = 1080
const RED: = Color("dc2626")
const PAPER: = Color("faf8f3")


func build(data: Dictionary) -> void :
	theme = UiKit.theme()
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: = Panel.new()
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", UiKit.pill(PAPER, UiKit.SLATE_200, 20))
	add_child(bg)
	_rule(Vector2(32, 30), Vector2(W - 64, 6), RED)
	_label("POKÉMON", 86, UiKit.header_font(), Rect2(40, 53, W - 80, 105), UiKit.INK)
	_label("BATTLE ADVANCED", 47, UiKit.header_font(), Rect2(40, 150, W - 80, 62), RED)
	_label("@daigangames", 24, UiKit.small_font(), Rect2(40, 220, W - 80, 38), UiKit.INK)
	_label("DAILY CHALLENGE", 23, UiKit.small_font(), Rect2(40, 292, W - 80, 36), UiKit.SLATE_500)
	_label(String(data.get("day", "")), 28, UiKit.header_font(), Rect2(40, 333, W - 80, 40), UiKit.INK)
	var outcome: = String(data.get("result", ""))
	var title: = "CHALLENGE CLEARED" if outcome == "won" else "CHALLENGE ATTEMPTED"
	if outcome == "unavailable":
		title = "CHALLENGE UNAVAILABLE"
	_label(title, 30, UiKit.header_font(), Rect2(30, 392, W - 60, 48), RED)
	var team: Array = data.get("team", [])
	var slot: = 248.0
	var start: = (W - slot * mini(team.size(), 3)) * 0.5
	for i in mini(team.size(), 3):
		var species: = String(team[i])
		var x: = start + slot * i

		var texture: = PokemonSprites.front(species)
		var atlas: = AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(texture.get_image().get_used_rect())
		var sprite: = TextureRect.new()
		sprite.name = "Pokemon%d" % i
		sprite.texture = atlas
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.position = Vector2(x + 12, 478)
		sprite.size = Vector2(slot - 24, 254)
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sprite)
		_label(species.to_upper(), 24, UiKit.header_font(), Rect2(x, 750, slot, 44), UiKit.INK)
	_rule(Vector2(52, 824), Vector2(W - 104, 2), UiKit.SLATE_300)
	_rule(Vector2(W / 2, 860), Vector2(2, 102), UiKit.SLATE_300)
	_label("TIME", 22, UiKit.small_font(), Rect2(40, 851, W / 2 - 60, 36), UiKit.SLATE_500)
	_label(BattleTower.format_time(float(data.get("time_ms", 0))), 49, UiKit.header_font(), Rect2(40, 899, W / 2 - 60, 66), UiKit.INK)
	_label("DIFFICULTY", 22, UiKit.small_font(), Rect2(W / 2 + 20, 851, W / 2 - 60, 36), UiKit.SLATE_500)
	_label(String(data.get("difficulty", "")).to_upper(), 49, UiKit.header_font(), Rect2(W / 2 + 20, 899, W / 2 - 60, 66), RED)
	_rule(Vector2(52, 994), Vector2(W - 104, 2), RED)
	_label("POKEBA.NET", 21, UiKit.small_font(), Rect2(40, 1010, W - 80, 40), UiKit.SLATE_500)


func _rule(at: Vector2, dimensions: Vector2, color: Color) -> void :
	var line: = ColorRect.new()
	line.position = at
	line.size = dimensions
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)


func _label(text: String, font_size: int, font: Font, rect: Rect2, color: Color) -> void :
	var label: = Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)



static func capture(host: Node, data: Dictionary) -> Image:
	var viewport: = SubViewport.new()
	viewport.size = Vector2i(W, H)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	var card: Control = (load("res://scripts/ui/daily_share_card.gd") as GDScript).new()
	viewport.add_child(card)
	card.build(data)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport):
		return null
	var img: = viewport.get_texture().get_image()
	viewport.queue_free()
	return img



static func prepare_web(png: PackedByteArray) -> void :
	JavaScriptBridge.eval("""
window.dailyTowerShare = {status: 'ready'};
(function () {
  const bytes = Uint8Array.from(atob('%s'), c => c.charCodeAt(0));
  window.dailyTowerShare.file = new File([bytes], 'daily-challenge.png', {type: 'image/png'});
})();
""" %Marshalls.raw_to_base64(png), true)



static func share_web() -> void :
	JavaScriptBridge.eval("""
(function () {
  const state = window.dailyTowerShare;
  if (!state || state.status === 'sharing') return;
  function download() {
    const url = URL.createObjectURL(state.file);
    const a = document.createElement('a');
    a.href = url; a.download = state.file.name;
    document.body.appendChild(a); a.click(); a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 30000);
    state.status = 'downloaded';
  }
  try {
    if (navigator.share && navigator.canShare && navigator.canShare({files: [state.file]})) {
      state.status = 'sharing';
      navigator.share({files: [state.file]}).then(
        () => { state.status = 'shared'; },
        error => { state.status = error.name === 'AbortError' ? 'cancelled' : 'error'; }
      );
    } else { download(); }
  } catch (error) { state.status = 'error'; }
})();
""", true)


static func web_status() -> String:
	return String(JavaScriptBridge.eval("window.dailyTowerShare ? window.dailyTowerShare.status : 'error'", true))
