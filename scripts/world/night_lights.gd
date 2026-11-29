extends Node3D




















const WINDOW_ENERGY: = 1.0


const WINDOW_DARK: = Color(0.16, 0.08, 0.02)

var light: OmniLight3D
var window_mats: Array = []
var lamp_mats: Array[ShaderMaterial] = []

var _light_base: = 0.0
var _lamps: = 0.0
var _windows: = 0.0
var _budget: = true


func _ready() -> void :
	add_to_group("night_lights")
	if light:
		_light_base = light.light_energy
	var tod: = get_tree().get_first_node_in_group("time_of_day")
	if tod and tod.has_method("night_mult"):
		var m: Dictionary = tod.night_mult()
		_lamps = float(m["lamps"])
		_windows = float(m["windows"])
	_apply()



func set_period_mult(lamps: float, windows: float) -> void :
	_lamps = lamps
	_windows = windows
	_apply()



func set_budget(on: bool) -> void :
	_budget = on
	_apply()


func _apply() -> void :
	var lit: = _lamps > 0.001 and _budget
	if light:
		light.light_energy = _light_base * _lamps * (1.0 if _budget else 0.0)
		light.visible = lit

	for m in lamp_mats:
		m.set_shader_parameter("lamp_energy", _lamps)
	for m in window_mats:
		m.emission_energy_multiplier = WINDOW_ENERGY * _windows
		var base: Color = m.get_meta("window_base", Color.WHITE)
		m.albedo_color = base.lerp(WINDOW_DARK, _windows)
