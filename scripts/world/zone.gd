extends Node3D












signal built
signal decorated

@export var zone_id: = ""
@export var display_name: = ""

var is_built: = false
var is_decorated: = false
var _backdrop_tween: Tween


func _ready() -> void :
	var w: = get_node_or_null("World")
	if w == null:
		_on_built()
		_on_decorated()
		return

	if w.is_built:
		_on_built()
	else:
		w.built.connect(_on_built, CONNECT_ONE_SHOT)
	if w.is_decorated:
		_on_decorated()
	else:
		w.decorated.connect(_on_decorated, CONNECT_ONE_SHOT)


func _on_built() -> void :
	is_built = true
	built.emit()


func _on_decorated() -> void :
	is_decorated = true
	decorated.emit()






func set_canopy_visible(show_canopy: bool) -> void :
	var w: = get_node_or_null("World")
	if w == null or w.canopy == null:
		return
	w.canopy.visible = show_canopy
	var spawns: = get_node_or_null("SpawnZones")
	if spawns:
		spawns.visible = not show_canopy





func set_backdrop_visible(show_backdrop: bool) -> void :
	var w: = get_node_or_null("World")
	if w == null or w.backdrop == null:
		return
	var mi: = w.backdrop as MeshInstance3D
	var mat: = mi.material_override as StandardMaterial3D if mi != null else null
	if mat == null:
		return
	var target: = 1.0 if show_backdrop else 0.0
	if _backdrop_tween != null and _backdrop_tween.is_valid():
		_backdrop_tween.kill()
	if is_equal_approx(mat.albedo_color.a, target):
		mi.visible = show_backdrop
		return
	mi.visible = true
	_backdrop_tween = create_tween()
	_backdrop_tween.tween_property(mat, "albedo_color:a", target, 0.5)
	if not show_backdrop:
		_backdrop_tween.tween_callback( func() -> void : mi.visible = false)
