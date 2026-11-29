extends Sprite3D


const MATERIALS: = {
	"Articuno": preload("res://resources/look/articuno_aura.tres"), 
	"Zapdos": preload("res://resources/look/zapdos_aura.tres"), 
	"Moltres": preload("res://resources/look/moltres_aura.tres"), 
	"Mewtwo": preload("res://resources/look/mewtwo_aura.tres"), 
	"_decoy": preload("res://resources/look/decoy_aura.tres"), 
	"_psychic_light": preload("res://resources/look/psychic_light_aura.tres"), 
	"_endeavor": preload("res://resources/look/endeavor_aura.tres"), 
	"_normal": preload("res://resources/look/normal_aura.tres"), 
	"_dragon": preload("res://resources/look/dragon_aura.tres"), 
	"_gold": preload("res://resources/look/gold_aura.tres"), 
	"_stockpile": preload("res://resources/look/stockpile_aura.tres"), 
}
const SYNC: = ["texture", "pixel_size", "billboard", "centered", "offset", "flip_h", "flip_v", 
	"hframes", "vframes", "frame", "region_enabled", "region_rect"]
var source: Sprite3D
var aura_material: ShaderMaterial

var power: = 1.0

var pulse: = 0.0


static func setup(target: Sprite3D, species: String) -> void :
	var old: = target.get_node_or_null("LegendaryAura")
	if old != null:
		target.remove_child(old)
		old.queue_free()
	if not MATERIALS.has(species):
		return
	var effect: = new()
	effect.name = "LegendaryAura"
	effect.source = target
	effect.aura_material = MATERIALS[species].duplicate() as ShaderMaterial
	effect.material_override = effect.aura_material
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(effect)
	effect.sync()


func _ready() -> void :

	process_priority = 100

	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void :
	sync()


func sync() -> void :
	if not is_instance_valid(source) or source.texture == null:
		visible = false
		return
	for property in SYNC:
		set(property, source.get(property))
	visible = source.modulate.a > 0.01 and source.transparency < 0.99
	transparency = source.transparency
	var breath: = 1.0 + pulse * sin(Time.get_ticks_msec() / 1000.0 * TAU * 0.6)
	aura_material.set_shader_parameter("strength", source.modulate.a * power * breath)
	aura_material.set_shader_parameter("source_tex", texture)
	aura_material.set_shader_parameter("billboard_mode", billboard)
	var size: = Vector2(texture.get_size())
	var frame_size: = (region_rect.size if region_enabled else size) / Vector2(hframes, vframes)
	var origin: = region_rect.position if region_enabled else Vector2.ZERO
	origin += Vector2(frame % hframes, frame / hframes) * frame_size
	aura_material.set_shader_parameter("frame_rect", Vector4(origin.x / size.x, origin.y / size.y, 
		frame_size.x / size.x, frame_size.y / size.y))
