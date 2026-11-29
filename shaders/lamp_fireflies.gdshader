shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

// Vivace: 14 points, ~0.9 m radius, independent 12–20 second orbits. No trails or lights.
uniform float strength = 0.0;
uniform float radius = 0.9;
uniform float speed = 1.1;
varying float blink;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float angle = seed.x * 6.2831853 + TIME * speed * (0.28 + seed.y * 0.21) * (seed.z < 0.33 ? -1.0 : 1.0);
	float r = radius * (0.48 + seed.z * 0.55) * (1.0 + 0.14 * sin(TIME * 0.5 + seed.x * 50.0));
	vec3 orbit = vec3(cos(angle) * r, sin(TIME * 0.73 + seed.y * 50.0) * 0.13, sin(angle) * r);
	orbit.x += sin(TIME * 0.37 + seed.z * 50.0) * 0.07;
	vec4 center = MODEL_MATRIX * vec4(orbit, 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], center);
	blink = strength * (0.22 + 0.78 * pow(0.5 + 0.5 * sin(TIME * (0.85 + seed.w) + seed.x * 50.0), 1.6));
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float halo = pow(max(0.0, 1.0 - d), 3.0);
	float core = 1.0 - smoothstep(0.06, 0.22, d);
	float b = (halo * 0.35 + core) * blink;
	ALBEDO = vec3(0.72, 0.95, 0.35) * b;
	EMISSION = vec3(0.88, 1.0, 0.5) * b * 2.0;
	ALPHA = clamp(b, 0.0, 1.0);
}
