extends Node




signal changed(key: String)

const TEXT_SPEEDS: = ["Slow", "Mid", "Fast", "Instant"]
const TEXT_CPS: = [25.0, 45.0, 90.0, 0.0]
const WINDOW_MODES: = ["Windowed", "Fullscreen"]


const QUALITY_NAMES: = ["Low", "High"]

const LOW_RENDER_SCALE: = 0.75


const LOW_MAX_RENDER_HEIGHT: = 720.0



const HIGH_MAX_RENDER_HEIGHT: = 1080.0


const RESOLUTION_NAMES: = ["Auto", "720p", "1080p", "1440p", "Native"]
const RESOLUTION_HEIGHTS: = [0.0, 720.0, 1080.0, 1440.0, 100000.0]



const EXP_RATE_NAMES: = ["1x", "2x", "3x", "4x", "5x", "10x", "20x", "50x"]
const EXP_RATE_MULT: = [1, 2, 3, 4, 5, 10, 20, 50]
const BATTLE_SPEED_NAMES: = ["Slow", "Fast"]
const BATTLE_SPEED_MULT: = [0.8, 1.0]


const AI_DIFFICULTY_NAMES: = ["Easy", "Medium", "Hard"]
const AI_DIFFICULTY_MULT: = [1.6, 1.25, 1.0]

const ANALYTICS_MAX: = 2


const I18n: = preload("res://scripts/i18n.gd")
const LEGACY_PATH: = "user://settings.cfg"

var path: = LEGACY_PATH

var legacy_path: = ""
var text_speed: = 1
var window_mode: = 0
var battle_tips: = true
var discord: = true

var first_mon: = false

var zoom_battle: = true
var quality: = 1
var resolution: = 0
var battle_speed: = 0
var exp_rate: = 0
var ai_difficulty: = 1
var analytics: = 1
var language: = 0





const MOBILE_MAX_PHYSICS_STEPS: = 2



const MOBILE_PHYSICS_HZ: = 30


func _ready() -> void :
	if OS.has_feature("mobile") or "--mobile-physics-cap" in OS.get_cmdline_user_args():
		Engine.max_physics_steps_per_frame = MOBILE_MAX_PHYSICS_STEPS
	if mobile_physics():
		Engine.physics_ticks_per_second = MOBILE_PHYSICS_HZ




		get_tree().physics_interpolation = true
		get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	load_cfg()
	if "--zoom-battle" in OS.get_cmdline_user_args():
		zoom_battle = true
	apply_window_mode()

	get_tree().node_added.connect(_on_node_added)
	apply_quality.call_deferred()
	get_window().size_changed.connect(apply_render_scale)



func render_scale(short_edge: float) -> float:
	var edge: = maxf(short_edge, 1.0)
	if resolution > 0 and not OS.has_feature("mobile"):
		return minf(1.0, RESOLUTION_HEIGHTS[resolution] / edge)
	if is_high():
		return minf(1.0, HIGH_MAX_RENDER_HEIGHT / edge)
	return minf(LOW_RENDER_SCALE, LOW_MAX_RENDER_HEIGHT / edge)



func apply_render_scale() -> void :
	var vp: = get_viewport()
	if vp == null:
		return
	vp.scaling_3d_scale = render_scale(float(mini(get_window().size.x, get_window().size.y)))

	var fsr: = vp.scaling_3d_scale < 1.0 and RenderingServer.get_current_rendering_method() == "forward_plus"
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if fsr else Viewport.SCALING_3D_MODE_BILINEAR




func display_summary() -> String:
	var output: = get_window().size
	var scale: = get_viewport().scaling_3d_scale
	var rendered: = Vector2i(maxi(1, roundi(output.x * scale)), maxi(1, roundi(output.y * scale)))
	var mode: = DisplayServer.window_get_mode()
	var fullscreen: = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	return tr("3D: %d × %d · Output/UI: %d × %d\n%s · %s") % [rendered.x, rendered.y, output.x, output.y,
		tr("Fullscreen") if fullscreen else tr("Windowed"), tr("FSR upscale") if scale < 1.0 else tr("Native rendering")]




func mobile_physics() -> bool:
	return OS.has_feature("mobile") or "--physics-30" in OS.get_cmdline_user_args()


func _on_node_added(n: Node) -> void :
	if n is WorldEnvironment:
		_apply_env_node.call_deferred(n)




func _apply_env_node(n: Node) -> void :
	if is_instance_valid(n) and n is WorldEnvironment and (n as WorldEnvironment).environment:
		apply_quality_env((n as WorldEnvironment).environment)




func apply_quality_env(env: Environment) -> void :
	if env == null or not is_inside_tree():
		return
	SpikeLog.mark("apply_quality_env")
	var sun: = get_tree().get_first_node_in_group("sun")
	apply_quality_to(env, sun if sun != null else _sun_under(get_tree().root), _camera_attrs())



func text_cps() -> float:
	return TEXT_CPS[clampi(text_speed, 0, TEXT_CPS.size() - 1)]



func text_instant() -> bool:
	return text_cps() <= 0.0


func set_value(key: String, v) -> void :
	match key:
		"text_speed":
			text_speed = clampi(int(v), 0, TEXT_SPEEDS.size() - 1)
		"window_mode":
			window_mode = clampi(int(v), 0, WINDOW_MODES.size() - 1)
			apply_window_mode()
		"battle_tips":
			battle_tips = bool(v)
		"discord":
			discord = bool(v)
		"first_mon":
			first_mon = bool(v)
		"zoom_battle":
			zoom_battle = bool(v)
		"quality":
			quality = clampi(int(v), 0, QUALITY_NAMES.size() - 1)
			apply_quality()
		"resolution":
			resolution = clampi(int(v), 0, RESOLUTION_NAMES.size() - 1)
			apply_render_scale()
		"exp_rate":
			exp_rate = clampi(int(v), 0, EXP_RATE_MULT.size() - 1)
		"battle_speed":
			battle_speed = clampi(int(v), 0, BATTLE_SPEED_MULT.size() - 1)
		"ai_difficulty":
			ai_difficulty = clampi(int(v), 0, AI_DIFFICULTY_MULT.size() - 1)
			apply_ai_difficulty()
		"analytics":
			analytics = clampi(int(v), 0, ANALYTICS_MAX)
		"language":
			language = clampi(int(v), 0, I18n.LOCALES.size() - 1)
			I18n.apply(language)
		_:
			push_warning("[settings] unknown key '%s'" % key)
			return
	save_cfg()
	changed.emit(key)




func default_quality(is_mobile: = OS.has_feature("mobile")) -> int:
	return 0 if is_mobile else 1





func _resolve_path() -> void :
	if path != LEGACY_PATH:
		return
	var shared: = SharedPaths.for_user_path(LEGACY_PATH)
	if shared == "":
		return
	legacy_path = LEGACY_PATH
	path = shared




func read_path() -> String:
	if FileAccess.file_exists(path):
		return path
	if legacy_path != "" and FileAccess.file_exists(legacy_path):
		return legacy_path
	return path



func load_cfg() -> void :
	text_speed = 1
	window_mode = 0
	battle_tips = true
	discord = true
	first_mon = false
	zoom_battle = true


	quality = default_quality()
	resolution = 0
	battle_speed = 0
	exp_rate = 0
	ai_difficulty = 1
	analytics = 1
	language = I18n.default_index()
	_resolve_path()
	var cfg: = ConfigFile.new()
	if cfg.load(read_path()) != OK:
		apply_ai_difficulty()
		I18n.apply(language)
		return
	text_speed = clampi(int(cfg.get_value("options", "text_speed", 1)), 0, TEXT_SPEEDS.size() - 1)
	window_mode = clampi(int(cfg.get_value("options", "window_mode", 0)), 0, WINDOW_MODES.size() - 1)
	battle_tips = bool(cfg.get_value("options", "battle_tips", true))
	discord = bool(cfg.get_value("options", "discord", true))
	first_mon = bool(cfg.get_value("options", "first_mon", false))
	zoom_battle = bool(cfg.get_value("options", "zoom_battle", true))
	quality = clampi(int(cfg.get_value("options", "quality", quality)), 0, QUALITY_NAMES.size() - 1)
	resolution = clampi(int(cfg.get_value("options", "resolution", 0)), 0, RESOLUTION_NAMES.size() - 1)
	battle_speed = clampi(int(cfg.get_value("options", "battle_speed", 0)), 0, BATTLE_SPEED_MULT.size() - 1)
	exp_rate = clampi(int(cfg.get_value("options", "exp_rate", 0)), 0, EXP_RATE_MULT.size() - 1)
	ai_difficulty = clampi(int(cfg.get_value("options", "ai_difficulty", 1)), 0, AI_DIFFICULTY_MULT.size() - 1)
	apply_ai_difficulty()
	analytics = clampi(int(cfg.get_value("options", "analytics", 1)), 0, ANALYTICS_MAX)
	language = clampi(int(cfg.get_value("options", "language", language)), 0, I18n.LOCALES.size() - 1)
	I18n.apply(language)


func save_cfg() -> void :
	var cfg: = ConfigFile.new()
	cfg.set_value("options", "text_speed", text_speed)
	cfg.set_value("options", "window_mode", window_mode)
	cfg.set_value("options", "battle_tips", battle_tips)
	cfg.set_value("options", "discord", discord)
	cfg.set_value("options", "first_mon", first_mon)
	cfg.set_value("options", "zoom_battle", zoom_battle)
	cfg.set_value("options", "quality", quality)
	cfg.set_value("options", "resolution", resolution)
	cfg.set_value("options", "battle_speed", battle_speed)
	cfg.set_value("options", "exp_rate", exp_rate)
	cfg.set_value("options", "ai_difficulty", ai_difficulty)
	cfg.set_value("options", "analytics", analytics)
	cfg.set_value("options", "language", language)
	cfg.save(path)



# Multiplier for everything earned at the end of a battle (EXP, EVs, trainer EXP, prize money).
func exp_rate_value() -> int:
	return EXP_RATE_MULT[clampi(exp_rate, 0, EXP_RATE_MULT.size() - 1)]


func battle_speed_value() -> float:
	return BATTLE_SPEED_MULT[clampi(battle_speed, 0, BATTLE_SPEED_MULT.size() - 1)]


func apply_ai_difficulty() -> void :
	Combatant.ai_difficulty_mult = AI_DIFFICULTY_MULT[ai_difficulty]


func apply_window_mode() -> void :
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if window_mode == 1 else DisplayServer.WINDOW_MODE_WINDOWED)




func is_high() -> bool:
	return quality >= 1




func apply_quality_to(env: Environment, sun: Node = null, attrs: CameraAttributes = null) -> void :
	if env == null:
		return
	var high: = is_high()








	var method: = RenderingServer.get_current_rendering_method()
	var forward_plus: = method == "forward_plus"
	var rd: = method != "gl_compatibility"
	env.ssao_enabled = high and forward_plus
	env.ssil_enabled = high and forward_plus


	env.ssr_enabled = high and forward_plus
	if env.ssr_enabled:
		env.ssr_max_steps = 96
		env.ssr_fade_in = 0.1
		env.ssr_fade_out = 8.0
		env.ssr_depth_tolerance = 0.3
	env.glow_enabled = high and rd
	env.volumetric_fog_enabled = high and forward_plus
















	env.adjustment_enabled = rd

	if sun is Light3D:
		var l: = sun as Light3D


		if not l.has_meta("q_shadow"):
			l.set_meta("q_shadow", l.shadow_enabled)
		l.shadow_enabled = bool(l.get_meta("q_shadow")) and high
	if sun is DirectionalLight3D:
		var d: = sun as DirectionalLight3D






		d.directional_shadow_max_distance = 24.0
		d.shadow_blur = 0.25
		d.light_angular_distance = 0.05
	if attrs is CameraAttributesPractical:
		var a: = attrs as CameraAttributesPractical


		a.dof_blur_far_enabled = false
		a.dof_blur_near_enabled = false
	if sun is DirectionalLight3D and not high:


		(sun as DirectionalLight3D).directional_shadow_max_distance = 14.0



func apply_quality() -> void :
	SpikeLog.mark("apply_quality")
	if is_inside_tree():
		var vp: = get_viewport()
		if vp:
			apply_render_scale()
			vp.msaa_3d = Viewport.MSAA_2X if is_high() else Viewport.MSAA_DISABLED



			if is_high():
				vp.positional_shadow_atlas_size = int(ProjectSettings.get_setting_with_override(
					"rendering/lights_and_shadows/positional_shadow/atlas_size"))
			else:
				vp.positional_shadow_atlas_size = 1024
		_walk(get_tree().root)


func _walk(n: Node) -> void :
	if n is WorldEnvironment and n.environment:
		apply_quality_to(n.environment, _sun_under(get_tree().root), _camera_attrs())
	for c in n.get_children():
		_walk(c)


func _sun_under(root: Node) -> Node:
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		return n
	return null


func _camera_attrs() -> CameraAttributes:
	var cam: = get_tree().root.get_viewport().get_camera_3d() if get_tree() else null
	return cam.attributes if cam else null
