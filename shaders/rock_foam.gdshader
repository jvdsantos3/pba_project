shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Sea foam hugging a rock at the waterline: a soft, broken white skirt (no ring), fullest at the rock's foot.
uniform float strength = 0.7;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p) * 2.0;
	float t = TIME * 0.35;
	float lace = n(p * 14.0 + vec2(t, -t)) * 0.6 + n(p * 27.0 - vec2(t * 1.3, t)) * 0.4;
	float skirt = 1.0 - smoothstep(0.28, 0.95, d + (lace - 0.5) * 0.35);
	float broken = smoothstep(0.32, 0.62, lace + (1.0 - d) * 0.25);
	ALBEDO = vec3(0.95, 0.985, 1.0);
	ALPHA = clamp(skirt * broken * strength, 0.0, 1.0);
}
