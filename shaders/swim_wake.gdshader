shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D source_tex : source_color, filter_nearest, repeat_disable;
uniform int frame = 0;
uniform float span = 1.0;
varying vec2 surface_uv;

void vertex() {
	// Explicit world-plane mapping: the top of the sheet points along local -Z.
	surface_uv = VERTEX.xz / span + vec2(0.5);
}

void fragment() {
	vec2 cell = vec2(float(frame % 3), float(frame / 3));
	vec4 c = texture(source_tex, (cell + surface_uv) / vec2(3.0, 2.0));
	ALBEDO = c.rgb;
	ALPHA = c.a * 0.85;
}
