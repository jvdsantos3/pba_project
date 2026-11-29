extends SpotLight3D








const ITEM: = "flashlight"

const FLAG: = "rt_flashlit"
const LIT_ENV: = "res://resources/look/rock_tunnel_lit_env.tres"



static func owned() -> bool:
	return Game.item_count(ITEM) > 0



static func lit() -> bool:
	return bool(Game.flags.get(FLAG, false))



static func use(scene: Node) -> bool:
	if lit() or not owned():
		return false
	Game.flags[FLAG] = true


	var we: = scene.get_node_or_null("WorldEnvironment")
	if we != null and we.has_method("force"):
		we.force()
	return true
