shader_type spatial;
varying vec3 world;
varying vec3 world_normal;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec2 cell = vec2(world.x + world.z, world.y) * vec2(0.65, 0.55);
	vec2 window = fract(cell);
	float lit = step(0.65, window.x) * step(0.58, window.y);
	float hash = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
	lit *= step(0.4, hash) * (1.0 - step(0.4, abs(world_normal.y)));
	float band = step(0.94, fract(world.y * 0.55));
	ALBEDO = mix(vec3(0.13, 0.17, 0.23), vec3(0.22, 0.25, 0.29), band);
	vec3 window_color = mix(vec3(0.35, 0.49, 0.62), vec3(0.95, 0.65, 0.32), step(0.7, hash));
	EMISSION = window_color * lit * 0.9;
	ROUGHNESS = 0.85;
}
