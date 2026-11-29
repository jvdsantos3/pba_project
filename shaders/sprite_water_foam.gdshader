shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Sprite overlay. A broken waterline ON the current sprite silhouette (foam_amount), and a flat
// colour wash on it (tint_color). Both read source_tex = the sprite's current sheet.
uniform sampler2D source_tex : source_color, filter_nearest, repeat_disable;
uniform float water_y = 0.04;
uniform float pixel_size = 0.025;
uniform float phase = 0.0;
uniform int billboard_mode = 2;
uniform float foam_amount = 1.0;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 world_pos;

void vertex() {
	// Match Sprite3D's CAMERA BASIS, not a per-body look-at (which drifts off-centre).
	if (billboard_mode != 0) {
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		vec3 forward = INV_VIEW_MATRIX[2].xyz;
		if (billboard_mode == 2) {
			right = normalize(vec3(right.x, 0.0, right.z));
			up = vec3(0.0, 1.0, 0.0);
			forward = cross(right, up);
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(up * length(MODEL_MATRIX[1].xyz), 0.0),
			vec4(forward * length(MODEL_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
	}
	world_pos = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(source_tex, 0));
	float a = max(texture(source_tex, UV).a,
		max(texture(source_tex, UV + vec2(texel.x, 0.0)).a,
			texture(source_tex, UV - vec2(texel.x, 0.0)).a));
	float above = world_pos.y - water_y;
	float column = floor(UV.x * float(textureSize(source_tex, 0).x));
	float broken = mod(column + floor(phase * 8.0), 7.0) < 5.0 ? 1.0 : 0.35;
	float band = step(0.0, above) * (1.0 - step(pixel_size * 3.0, above));
	vec3 foam = mix(vec3(0.56, 0.84, 0.94), vec3(0.9, 0.99, 1.0), step(pixel_size, above));
	float foam_a = a * band * broken * 0.95 * foam_amount;
	// Flat colour wash on the exact sprite silhouette (hit flash, send-out, recall): replaces the
	// per-sheet white/red texture copies. tint_color.a is the strength; the tint sits on the foam.
	float tint_a = texture(source_tex, UV).a * tint_color.a;
	float out_a = tint_a + foam_a * (1.0 - tint_a);
	ALBEDO = out_a > 0.0001 ? (tint_color.rgb * tint_a + foam * foam_a * (1.0 - tint_a)) / out_a : foam;
	ALPHA = out_a;
}
