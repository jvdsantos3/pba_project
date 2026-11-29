extends RefCounted








static func setup(sprite: Sprite3D) -> void :
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.material_overlay = null








const FACING_MARGIN: = 1.25


static func facing_row(dir: Vector2, prev_row: int) -> int:
	var dx: = absf(dir.x)
	var dy: = absf(dir.y)
	if prev_row == 1 or prev_row == 2:
		if dy > dx * FACING_MARGIN:
			return 0 if dir.y > 0.0 else 3
		return 1 if dir.x < 0.0 else 2
	if dx > dy * FACING_MARGIN:
		return 1 if dir.x < 0.0 else 2
	return 0 if dir.y > 0.0 else 3
