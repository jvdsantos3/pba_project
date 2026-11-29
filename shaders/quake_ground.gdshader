shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
// Earthquake's heaved ground (docs/mockups/earthquake-ground.html, style C "Lastre sollevate"): a flat
// square quad on the ground centred on the user. A wave rolls out to radius_m in travel_s; behind it
// the earth is split into plates whose raised lips catch the light and then settle, dark cracks stay,
// a rubble crater marks the centre, and a dust-cream band rides the front. Per pixel of a world grid.

uniform float radius_m = 5.0;
uniform float quad_size = 10.4;
uniform float travel_s = 0.6;
uniform float stay_s = 4.0;
uniform float cracks = 0.7;
uniform float pixel_m = 0.04;
uniform float age_s = 0.0;
uniform float seed = 0.0;

float h2(vec2 p) {
	return fract(sin(p.x * 127.1 + p.y * 311.7) * 43758.5453);
}

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// returns (edge distance d2 - d1, cell id)
vec2 voro(vec2 p, float cs) {
	vec2 c = floor(p / cs);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = c + vec2(float(i), float(j));
			vec2 pt = (g + vec2(h2(vec2(g.x, g.y * 1.7)), h2(vec2(g.x * 2.3, g.y)))) * cs;
			float d = length(p - pt) / cs;
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h2(g);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

void fragment() {
	vec2 q = (UV - 0.5) * quad_size;
	q = (floor(q / pixel_m) + 0.5) * pixel_m;
	float r = length(q);
	float t = age_s;
	float p = clamp(t / travel_s, 0.0, 1.0);
	float rf = radius_m * (1.0 - pow(1.0 - p, 3.0));
	float fade = 1.0 - sm(stay_s, stay_s + 1.0, t);
	if (r > rf + 0.05 || r > radius_m + 0.1 || fade <= 0.0) {
		discard;
	}
	float pass_p = 1.0 - pow(1.0 - clamp(r / radius_m, 0.0, 1.0), 1.0 / 3.0);
	float age = t - pass_p * travel_s;
	float edge = sm(radius_m + 0.1, radius_m * 0.6, r);
	float ang = atan(q.y, q.x);
	vec3 base = vec3(0.55, 0.53, 0.5);
	float front = exp(-pow((rf - r) / 0.22, 2.0));
	vec2 vo = voro(q + vec2(seed, seed * 0.7), 0.5);
	float amp = exp(-age / 0.55) * (0.6 + 0.4 * h2(vec2(floor(vo.y * 97.0), 2.0))) * edge;
	float thin = 0.06 + 0.05 * (1.0 - clamp(r / radius_m, 0.0, 1.0));
	float crack = (1.0 - sm(thin * 0.4, thin, vo.x)) * edge;
	float lit = (1.0 - sm(0.0, thin * 3.2, vo.x)) * amp;
	vec3 col = mix(base, base * 0.76, (vo.y - 0.5) * 0.9 * edge);
	float side = sin(ang * 3.0 + vo.y * 6.0) > 0.0 ? 1.0 : 0.0;
	col = mix(col, side > 0.5 ? vec3(0.8, 0.737, 0.608) : vec3(0.275, 0.227, 0.188), lit * 0.9 * fade);
	col = mix(col, vec3(0.102, 0.078, 0.075), crack * 0.85 * fade * (0.45 + 0.55 * cracks / 0.7));
	float cr = sm(0.9, 0.2, r);
	col = mix(col, vec3(0.306, 0.251, 0.204), cr * 0.7 * fade);
	col = mix(col, vec3(0.871, 0.808, 0.667), front * 0.6);
	float a = max(max(edge * 0.3 * fade, crack * 0.95 * fade * cracks / 0.7), max(lit * 0.9 * fade, max(cr * 0.7 * fade, front * 0.6)));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
