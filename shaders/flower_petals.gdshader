shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Shared grass/flower material: the root stays pinned while tips follow the world wind.
global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float wind_gust;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 petal_color : source_color = vec4(1.0, 0.8, 0.25, 1.0);
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool recolor_petals = false;
uniform vec2 height_range = vec2(0.0, 1.0);
uniform float sway_amount = 0.12;
uniform float sway_speed = 1.7;
// Pixel look: the texture is sampled on a grid `pixel_div` times coarser than its own texels,
// colours are posterised, and light falls in soft bands (same recipe as prop_stylize).
uniform float pixel_div = 6.0;
uniform float levels = 12.0;
uniform float bands = 3.0;
uniform float band_soft = 0.15;

float wind_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float wind_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(wind_hash(i), wind_hash(i + vec2(1.0, 0.0)), u.x),
		mix(wind_hash(i + vec2(0.0, 1.0)), wind_hash(i + vec2(1.0)), u.x), u.y);
}

void vertex() {
	vec2 base = MODEL_MATRIX[3].xz;
	vec2 direction = wind_dir / max(length(wind_dir), 0.001);
	float height = clamp((VERTEX.y - height_range.x) / max(height_range.y - height_range.x, 0.001), 0.0, 1.0);
	float tip = smoothstep(0.2, 1.0, height);
	tip *= tip;
	float phase = wind_noise(base * 0.57) * 6.283185;
	float traveling = wind_noise(base * 0.33 - direction * TIME * 0.22);
	float wave = sin(TIME * sway_speed + phase) * 0.75 + sin(TIME * sway_speed * 2.1 + phase) * 0.25;
	float amount = sway_amount * (height_range.y - height_range.x) * tip;
	amount *= (wind_strength + wind_gust) * mix(0.55, 1.0, traveling) * wave;
	// Project the world wind into each randomly rotated instance's own horizontal axes.
	vec2 local_direction = vec2(dot(direction, normalize(MODEL_MATRIX[0].xz)),
		dot(direction, normalize(MODEL_MATRIX[2].xz)));
	VERTEX.xz += local_direction * amount;
}

void fragment() {
	vec2 res = max(vec2(textureSize(albedo_tex, 0)) / pixel_div, vec2(4.0));
	vec2 puv = (floor(UV * res) + 0.5) / res;
	vec3 original = texture(albedo_tex, puv).rgb * albedo_color.rgb;
	// The supplied flower has yellow petals and green leaves: only warm pixels are petals.
	float warm = smoothstep(0.92, 1.08, original.r / max(original.g, 0.001));
	float yellow = smoothstep(0.08, 0.2, min(original.r, original.g) - original.b);
	vec3 recolored = petal_color.rgb * max(original.r, original.g);
	ALBEDO = mix(original, recolored, warm * yellow * float(recolor_petals));
	ALBEDO = floor(ALBEDO * levels + 0.5) / levels;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float x = ndl * bands;
	float stepped = (floor(x) + smoothstep(1.0 - band_soft, 1.0, fract(x))) / bands;
	DIFFUSE_LIGHT += LIGHT_COLOR * stepped / PI;
}
