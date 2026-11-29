shader_type spatial;
// Organic dirt paths (HD-2D terrain): a per-level mask (PathMask) says where the road is; the
// dirt thins out through a blade-shaped noise threshold so grass seems to grow over its edge.
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/dirt.gdshaderinc"
#include "res://shaders/weather_common.gdshaderinc"

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec2 mask_origin;   // world (x, z) of the mask's first pixel corner
uniform vec2 mask_size;     // metres covered (x, z)
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform float tex_scale = 0.5;
uniform vec3 path_tint : source_color = vec3(1.0, 1.0, 1.0);
// 0 = keep the dirt colour, 1 = use path_tint outright (Pewter's grey stone streets).
uniform float path_mix = 0.0;
uniform float biome_strength = 0.0;
uniform vec2 biome_z = vec2(-350.0, -383.0);
uniform vec2 biome_axis = vec2(0.0, 1.0);   // ground.gdshader: (0, 1) = along z, (1, 0) = along x
uniform float edge_depth = 0.0;
uniform float edge_warp = 0.0;
uniform bool baked_contour = false;
uniform int end_count = 0;
uniform vec4 path_ends[8]; // centre xz, outward direction xz
uniform vec2 path_end_sizes[8]; // half width, fade length
uniform int join_count = 0;
uniform vec4 path_joins[8]; // world xz origin and size

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float road_mask(vec2 p) {
	if (baked_contour) {
		return texture(mask_tex, (p - mask_origin) / mask_size).r;
	}
	vec2 pixel = floor(p * 16.0) / 16.0;
	vec2 warp = vec2(dirt_noise(pixel * 1.15), dirt_noise(pixel * 1.15 + 31.0)) - vec2(0.5);
	warp += (vec2(dirt_noise(pixel * 3.8 + 7.0), dirt_noise(pixel * 3.8 + 17.0)) - vec2(0.5)) * 0.4;
	float result = texture(mask_tex, (p + warp * edge_warp - mask_origin) / mask_size).r;
	for (int i = 0; i < 8; i++) {
		if (i >= join_count) { break; }
		vec4 r = path_joins[i];
		if (p.y >= r.y && p.y <= r.y + r.w) {
			float side = abs(p.x - r.x - r.z * 0.5);
			result = max(result, 1.0 - smoothstep(r.z * 0.5 - 0.05, r.z * 0.5 + 0.05, side));
		}
	}
	return result;
}

void fragment() {
	float m = road_mask(world_pos.xz);
	float end_fade = 1.0;
	for (int i = 0; i < 8; i++) {
		if (i >= end_count) { break; }
		vec2 delta = world_pos.xz - path_ends[i].xy;
		vec2 direction = path_ends[i].zw;
		float across = abs(dot(delta, vec2(-direction.y, direction.x)));
		if (across < path_end_sizes[i].x + 0.55) {
			float remaining = -dot(delta, direction);
			end_fade = min(end_fade, smoothstep(-0.1, path_end_sizes[i].y, remaining));
		}
	}
	// Pixel-sized coverage blends the dirt into the real lawn without a transparent plane.
	if (dirt_hash(floor(world_pos.xz * 16.0) + 47.0) > end_fade) { discard; }
	// Blade tips: thin in x, long in z (the camera looks north) -> ragged grass over the edge.
	float blade = dirt_hash(floor(world_pos.xz * vec2(24.0, 8.0)));
	if (m < 0.25 + blade * 0.5) {
		discard;
	}
	vec3 c = mix(dirt_color(world_pos.xz), path_tint, path_mix);
	if (use_tex) {
		c *= texture(albedo_tex, world_pos.xz * tex_scale).rgb * 1.6;
	}
	if (biome_strength > 0.0) {
		float biome = smoothstep(0.0, 1.0, clamp((biome_z.x - dot(world_pos.xz, biome_axis)) / max(biome_z.x - biome_z.y, 0.01), 0.0, 1.0)) * biome_strength;
		c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))) * vec3(1.08, 1.04, 0.96), biome * 0.8);
	}
	ALBEDO = c * mix(0.85, 1.0, smoothstep(0.3, 0.8, m));
	if (edge_depth > 0.0) {
		float connected = 0.0;
		for (int i = 0; i < 8; i++) {
			if (i >= join_count) { break; }
			vec4 r = path_joins[i];
			if (world_pos.z > r.y - 0.3 && world_pos.z < r.y + r.w + 0.3 &&
				abs(world_pos.x - r.x - r.z * 0.5) < r.z * 0.5 - 0.08) {
				connected = 1.0;
			}
		}
		// A recessed inner rim: ambient shadow under the grass, then a soft recovery inward.
		float inner = min(min(road_mask(world_pos.xz + vec2(0.24, 0.0)), road_mask(world_pos.xz - vec2(0.24, 0.0))),
			min(road_mask(world_pos.xz + vec2(0.0, 0.24)), road_mask(world_pos.xz - vec2(0.0, 0.24))));
		float recess = (1.0 - smoothstep(0.25, 0.96, inner)) * smoothstep(0.3, 0.8, m);
		ALBEDO *= 1.0 - recess * edge_depth * 0.55 * end_fade * (1.0 - connected);
		float lip = (1.0 - smoothstep(0.36, 0.68, m)) * 0.07;
		ALBEDO += vec3(0.20, 0.25, 0.09) * lip;
	}
	ROUGHNESS = 1.0;
	vec4 w = weather_at(world_pos);
	weather_surface(ALBEDO, ROUGHNESS, 1.0, w, 1.0);
	SPECULAR = 0.2 * w.r;
	// D77 puddles on paths/dirt: darker than the wet path, a subtle capped sky fresnel (never
	// near white at the 32 deg camera) and ripple rings. The high specular picks up the sun by day
	// and lamps/windows at night.
	float pud = weather_puddle(world_pos.xz, w.r);
	if (pud > 0.0) {
		ALBEDO *= 1.0 - 0.6 * pud;
		ROUGHNESS = mix(ROUGHNESS, 0.06, pud);
		SPECULAR = mix(SPECULAR, 0.9, pud);
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		ALBEDO = mix(ALBEDO, vec3(0.16, 0.22, 0.32), pud * min(0.4, 0.10 + 0.30 * fres));
		float rip = weather_ripple(world_pos.xz, TIME) * pud;
		ALBEDO += vec3(0.30, 0.38, 0.50) * rip * 0.5;
		SPECULAR = max(SPECULAR, rip);
	}
}
