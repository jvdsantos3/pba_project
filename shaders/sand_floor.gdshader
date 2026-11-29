shader_type spatial;
// Beach sand (HD-2D): a DS-density sand tile laid over a rect with a SOFT, ragged edge, so the
// grass, the road end and the beach melt into each other instead of meeting on a crisp line.
// Same weather include as paving.gdshader, so rain darkens it and drops puddles.
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled;
#include "res://shaders/weather_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float tex_scale = 0.625;
uniform vec2 rect_size = vec2(10.0, 10.0);   // m, the plane's size (UV 0..1 spans it)
uniform float soft = 2.0;                    // m: the width of the ragged fade at every edge
uniform vec4 fade_sides = vec4(1.0);         // w, e, n, s: 0 keeps that edge crisp-open (no fade)

varying vec3 world_pos;
varying vec2 local_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_uv = UV;
}

void fragment() {
	vec3 c = texture(albedo_tex, world_pos.xz * tex_scale).rgb;
	// distance to each edge in metres (a side with fade 0 never fades)
	float dw = mix(1e3, local_uv.x * rect_size.x, fade_sides.x);
	float de = mix(1e3, (1.0 - local_uv.x) * rect_size.x, fade_sides.y);
	float dn = mix(1e3, local_uv.y * rect_size.y, fade_sides.z);
	float ds = mix(1e3, (1.0 - local_uv.y) * rect_size.y, fade_sides.w);
	float d = min(min(dw, de), min(dn, ds));
	float ragged = vnoise(world_pos.xz * 0.9) * 0.65 + vnoise(world_pos.xz * 3.1) * 0.35;
	float a = smoothstep(0.0, soft, d - (ragged - 0.35) * soft * 1.1);
	// a pale dry rim and wetter grain towards the water is the water shader's job; here only a
	// slight lightening where the sand thins out, like wind-blown grains on the grass.
	c = mix(c, c * 1.07, 1.0 - a);
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = 1.0;
	vec4 w = weather_at(world_pos);
	weather_surface(ALBEDO, ROUGHNESS, 1.0, w, 1.0);
	SPECULAR = 0.1 * w.r;
}
