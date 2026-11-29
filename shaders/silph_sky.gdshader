shader_type sky;
// A static cloud deck: no TIME, so the sky's radiance map does not rebuild every frame.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x),
		mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float elevation = clamp(abs(EYEDIR.y), 0.0, 1.0);
	vec3 haze = vec3(0.20, 0.28, 0.37);
	vec3 zenith = vec3(0.055, 0.11, 0.23);
	vec3 base = mix(haze, zenith, pow(elevation, 0.45));
	vec2 p = EYEDIR.xz / (abs(EYEDIR.y) + 0.35) * vec2(2.4, 4.0);
	float cloud = noise(p) * 0.55 + noise(p * 2.1 + 17.0) * 0.3 + noise(p * 4.3) * 0.15;
	float cover = smoothstep(0.32, 0.67, cloud) * 0.9;
	vec3 cloud_color = mix(vec3(0.15, 0.21, 0.31), vec3(0.40,0.47,0.56), cloud);
	COLOR = mix(base, cloud_color, cover);
}
