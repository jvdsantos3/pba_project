shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
// Hyper Beam's scorched groove ("Fessura di lava", docs/mockups/hyper-beam-groove.html): a flat quad
// lying on the ground along the beam. A narrow fissure with a jagged edge opens behind the head of the
// beam, glows yellow -> orange -> red as it cools, leaves a dark crust and cracks, and fades out.
// Everything is computed per pixel of a world-space grid (pixel_m), so it stays pixel-art crisp.

uniform float length_m = 5.0;      // groove length; the quad reaches 0.3 m past both ends
uniform float quad_len = 5.6;
uniform float quad_w = 2.8;
uniform float width_m = 0.4;
uniform float jag = 1.0;
uniform float cracks = 0.6;
uniform float cool_s = 2.0;
uniform float stay_s = 5.0;
uniform float glow = 1.0;
uniform float pixel_m = 0.045;
uniform float age_s = 0.0;         // seconds since the beam fired
uniform float travel_s = 0.18;     // seconds for the beam's head to run the whole length
uniform float seed = 0.0;
uniform float impact_u = 5.4;      // where the beam lands (the foe's feet), along the groove
uniform float impact_r = 0.7;      // the crater radius (m)
uniform float fan = 1.0;           // the groove widens toward the foe (Overheat's fan): width x fan at the far end
uniform float fan_root = 1.0;      // ... and x fan_root at the user's feet

float h2(vec2 p) {
	return fract(sin(p.x * 127.1 + p.y * 311.7) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	return h2(i) * (1.0 - u.x) * (1.0 - u.y) + h2(i + vec2(1.0, 0.0)) * u.x * (1.0 - u.y)
		+ h2(i + vec2(0.0, 1.0)) * (1.0 - u.x) * u.y + h2(i + vec2(1.0, 1.0)) * u.x * u.y;
}

float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + vec2(7.0, 3.0)) * 0.3 + vn(p * 4.3 + vec2(1.0, 9.0)) * 0.15;
}

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

vec4 over(vec4 dst, vec4 src) {
	float a = src.a + dst.a * (1.0 - src.a);
	if (a <= 0.0001) {
		return vec4(0.0);
	}
	return vec4((src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / a, a);
}

void fragment() {
	vec2 q = vec2(UV.x * quad_len - 0.3, (UV.y - 0.5) * quad_w);
	q = (floor(q / pixel_m) + 0.5) * pixel_m;
	float u = q.x;
	float v = q.y;
	float W = width_m * mix(fan_root, fan, clamp(u / max(length_m, 0.001), 0.0, 1.0));
	vec4 c = vec4(0.0);
	float edge = sm(quad_w * 0.5, quad_w * 0.32, abs(v)) * sm(quad_len - 0.3, quad_len - 0.9, u + 0.3);

	// ---- the groove: opens behind the head of the beam ----
	float rev = (u / length_m) * travel_s;
	float age = age_s - rev;
	if (age >= 0.0 && u >= -0.2 && u <= length_m + 0.3) {
		float heat = pow(clamp(1.0 - age / cool_s, 0.0, 1.0), 1.4);
		float fade = 1.0 - sm(stay_s, stay_s + 1.0, age);
		float tap = sm(-0.2, 0.5, u) * sm(length_m + 0.3, length_m - 0.5, u);
		float wob = (fbm(vec2(u * 2.2 + seed, 3.1)) - 0.5) * jag * W * 1.4;
		float w = W * (0.7 + 0.5 * fbm(vec2(u * 1.3 + seed, 8.7))) * tap;
		float av = abs(v + wob * 0.5);
		float d = av - w * 0.42 * (0.8 + 0.4 * fbm(vec2(u * 5.0 + seed, 2.0)));
		// the scorched ground around the fissure
		float halo = exp(-max(d, 0.0) / (W * 0.9));
		c = over(c, vec4(0.0, 0.0, 0.0, 0.62 * halo * 0.85 * fade * edge));
		// the heat glow spilling onto the ground
		if (d < W * 1.4) {
			c = over(c, vec4(1.0, 0.43, 0.08, clamp(heat * glow * 0.5 * exp(-max(d, 0.0) / (W * 0.55)) * edge, 0.0, 1.0)));
		}
		// cracks around it: dark, glowing while hot
		float cn = abs(fbm(vec2(u * 3.4 + 5.0 + seed, v * 3.4 + 1.0)) - 0.5);
		float cm = (1.0 - sm(0.0, 0.035, cn)) * sm(W * 3.2, W * 0.5, av) * cracks * edge;
		c = over(c, vec4(0.11, 0.086, 0.078, cm * 0.75 * fade));
		c = over(c, vec4(1.0, 0.47, 0.12, clamp(cm * heat * 0.8 * glow, 0.0, 1.0)));
		if (d < 0.0) {
			// the molten core
			float e = clamp(-d / (w * 0.42), 0.0, 1.0);
			float hh = clamp(heat * (0.55 + 0.6 * e) + (fbm(vec2(u * 9.0 + seed, v * 9.0)) - 0.5) * 0.35, 0.0, 1.0);
			vec3 m = vec3(0.133, 0.094, 0.086) * (0.7 + 0.6 * fbm(vec2(u * 7.0 + seed, v * 7.0 + 2.0)));
			if (hh > 0.7) {
				m = vec3(1.0, 0.93, 0.63);
			} else if (hh > 0.42) {
				m = vec3(1.0, 0.59, 0.157);
			} else if (hh > 0.2) {
				m = vec3(0.78, 0.235, 0.086);
			}
			c = over(c, vec4(m, fade));
		} else if (d < W * 0.12) {
			c = over(c, vec4(0.094, 0.07, 0.067, 0.7 * fade));
		}
	}

	// ---- the impact point: a scorched crater where the beam lands on the foe ----
	float ia = age_s - travel_s;
	if (ia >= 0.0 && impact_r > 0.0) {   // impact_r 0: no crater (Overheat)
		vec2 pi_ = vec2(u - impact_u, v);
		float di = length(pi_);
		float ang = atan(pi_.y, pi_.x);
		float ifade = 1.0 - sm(stay_s, stay_s + 1.0, ia);
		float ih = pow(clamp(1.0 - ia / (cool_s * 1.2), 0.0, 1.0), 1.4);
		float open = sm(0.0, 0.14, ia);
		float R = impact_r * open * (0.78 + 0.4 * fbm(vec2(ang * 1.6 + seed, 4.0)));
		// scorched disc fading out around the rim
		c = over(c, vec4(0.0, 0.0, 0.0, 0.62 * 0.85 * exp(-max(di - R, 0.0) / (impact_r * 0.55)) * ifade * open * edge));
		// heat glow spilling out of the crater
		c = over(c, vec4(1.0, 0.43, 0.08, clamp(ih * glow * 0.5 * exp(-max(di - R * 0.55, 0.0) / (impact_r * 0.5)) * edge, 0.0, 1.0)));
		// radial cracks
		float rn = abs(fbm(vec2(ang * 3.2 + seed + 11.0, di * 2.6)) - 0.5);
		float rm = (1.0 - sm(0.0, 0.04, rn)) * sm(R * 2.6, R * 0.8, di) * cracks * open * edge;
		c = over(c, vec4(0.11, 0.086, 0.078, rm * 0.75 * ifade));
		c = over(c, vec4(1.0, 0.47, 0.12, clamp(rm * ih * 0.85 * glow, 0.0, 1.0)));
		// the crater itself: dark rim, then a molten floor that cools
		if (di < R) {
			float e2 = clamp(1.0 - di / max(R, 0.001), 0.0, 1.0);
			float hh2 = clamp(ih * (0.5 + 0.7 * e2) + (fbm(vec2(u * 9.0 + seed, v * 9.0)) - 0.5) * 0.35, 0.0, 1.0);
			vec3 m2 = vec3(0.133, 0.094, 0.086) * (0.65 + 0.7 * fbm(vec2(u * 6.0 + seed, v * 6.0 + 5.0)));
			if (hh2 > 0.7) {
				m2 = vec3(1.0, 0.93, 0.63);
			} else if (hh2 > 0.42) {
				m2 = vec3(1.0, 0.59, 0.157);
			} else if (hh2 > 0.2) {
				m2 = vec3(0.78, 0.235, 0.086);
			}
			if (di > R * 0.72) {
				m2 = mix(m2, vec3(0.094, 0.07, 0.067), 0.75);  // the dark lip of the crater
			}
			c = over(c, vec4(m2, ifade));
		}
	}

	if (c.a < 0.03) {
		discard;
	}
	ALBEDO = pow(c.rgb, vec3(2.2));  // the colours above are sRGB-style values
	ALPHA = c.a;
}
