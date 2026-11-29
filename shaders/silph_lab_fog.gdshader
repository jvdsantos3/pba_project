shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Opaque unexplored-space cover. Fading its surface exposes the real room underneath.
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
varying vec3 world;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
		mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
		mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 p = world * 0.34 + vec3(TIME * 0.035, 0.0, TIME * 0.018);
	float cloud = noise(p) * 0.65 + noise(p * 2.1) * 0.35;
	ALBEDO = mix(vec3(0.008, 0.014, 0.027), vec3(0.05, 0.075, 0.115), cloud);
	ALPHA = 1.0 - reveal;
}
