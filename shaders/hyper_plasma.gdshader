shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
// Hyper Beam's charge sphere, beam and impact (docs/mockups/hyper-beam-charge-beam.html): pixel plasma
// with a heat ramp (white core -> yellow -> orange -> deep red), drawn on 3D quads so the sprites occlude it.
// mode 0 = sphere (billboard quad, size_m square), 1 = beam (strip: UV.x along it, UV.y across), 2 = impact.

uniform int mode = 0;
uniform vec2 size_m = vec2(1.0, 1.0);   // the quad in metres
uniform float pixel_m = 0.045;
uniform float t = 0.0;
uniform float turb = 1.0;
uniform float charge = 1.0;     // sphere: 0..1 growth; beam: unused
uniform float streaks = 1.0;    // sphere: energy being pulled in (0 once the beam fires)
uniform float head = 1.0;       // beam: 0..1 front
uniform float tail = 0.0;       // beam: 0..1 back
uniform float beam_w = 0.7;     // beam width (m)
uniform float fan = 1.0;        // beam: width multiplier at the far end (Overheat opens like Heat Wave); 1 = straight
uniform float fan_root = 1.0;   // beam: width multiplier at the mouth
uniform float sparks = 0.6;
uniform float age = 0.0;        // impact: seconds since contact
uniform float fade = 1.0;
uniform float seed = 0.0;
// palette (raw colour values, no sRGB hint: the shader linearises at the end). The defaults are Hyper Beam's
// white-hot gold; a move recolours it through the `palette` of its stream_art (Solar Beam: green -> gold -> white).
uniform vec3 col_hot = vec3(1.0, 1.0, 0.98);     // the hottest core
uniform vec3 col_warm = vec3(1.0, 0.97, 0.78);
uniform vec3 col_mid = vec3(1.0, 0.89, 0.55);
uniform vec3 col_edge = vec3(0.96, 0.76, 0.38);  // the coolest visible step
uniform vec3 col_glow = vec3(1.0, 0.9, 0.6);     // the soft halos
uniform vec3 col_spark = vec3(1.0, 0.96, 0.78);  // streaks, sparks and the impact ring

float h2(vec2 p) { return fract(sin(p.x * 127.1 + p.y * 311.7) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	return h2(i) * (1.0 - u.x) * (1.0 - u.y) + h2(i + vec2(1.0, 0.0)) * u.x * (1.0 - u.y)
		+ h2(i + vec2(0.0, 1.0)) * (1.0 - u.x) * u.y + h2(i + vec2(1.0, 1.0)) * u.x * u.y;
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + vec2(7.0, 3.0)) * 0.3 + vn(p * 4.3 + vec2(1.0, 9.0)) * 0.15; }
float sm(float a, float b, float x) { float k = clamp((x - a) / (b - a), 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }

// heat 0..1 -> colour; alpha 0 below the dimmest step
vec4 ramp(float h) {
	// white-hot plasma: white -> pale yellow -> light amber -> soft gold (no deep reds: it must not read as fire)
	if (h > 0.85) return vec4(col_hot, 1.0);
	if (h > 0.62) return vec4(col_warm, 1.0);
	if (h > 0.4) return vec4(col_mid, 1.0);
	if (h > 0.2) return vec4(col_edge, 1.0);
	return vec4(0.0);
}

vec4 over(vec4 dst, vec4 src) {
	float a = src.a + dst.a * (1.0 - src.a);
	if (a <= 0.0001) return vec4(0.0);
	return vec4((src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / a, a);
}

void fragment() {
	vec2 p = (UV - 0.5) * size_m;
	if (mode == 1) {
		p = vec2(UV.x * size_m.x, (UV.y - 0.5) * size_m.y);
	}
	p = (floor(p / pixel_m) + 0.5) * pixel_m;
	vec4 c = vec4(0.0);

	if (mode == 0) {
		float R = size_m.x * 0.25;
		float rr = R * (0.12 + 0.88 * charge * charge);
		float d = length(p);
		float ang = atan(p.y, p.x);
		float edge = rr * (0.9 + 0.22 * fbm(vec2(cos(ang) * 1.6 + t * 3.0, sin(ang) * 1.6 + t * 2.4)) * turb);
		float inq = 1.0 - sm(0.55, 1.0, d / (size_m.x * 0.5));  // the halo dies out before the quad's edge
		c = over(c, vec4(col_glow, exp(-max(d - edge, 0.0) / (rr * 0.5)) * 0.5 * charge * inq));
		if (d < edge) {
			float k = 1.0 - d / edge;
			float h = clamp(k * 0.9 + (fbm(p / rr * 1.4 * 3.0 + vec2(t * 2.2, -t * 1.4) + seed)
				+ fbm(p / rr * 1.4 * 6.0 + vec2(-t * 3.0, t * 2.0)) * 0.5 - 0.45) * turb * 0.9, 0.0, 1.0);
			c = over(c, ramp(h));
		} else if (streaks > 0.0 && d < rr * 2.6) {
			float cell = floor((ang + 3.1416) / 6.2832 * 18.0);
			float st = h2(vec2(cell, 7.0));
			float run = fract(t * 2.4 + st * 3.0);
			float rad = edge + (rr * 2.6 - edge) * (1.0 - run);
			if (abs(d - rad) < pixel_m * 1.6 && st > 0.4) {
				c = over(c, vec4(col_spark, 0.8 * (1.0 - run) * streaks));
			}
		}
	} else if (mode == 1) {
		float L = size_m.x;
		float u = p.x;
		float v = p.y;
		float hu = head * L;
		float tu = tail * L;
		if (u > tu - 0.04 && u < hu) {
			float flick = 1.0 + 0.07 * sin(t * 70.0);
			// the width along the beam: constant, or a fan that flares from the mouth (computed here in metres on a
			// rectangular strip, so the pixel grid and the noise never shear the way a trapezoid's UVs would)
			float wk = mix(fan_root, fan, pow(clamp(u / max(L, 0.001), 0.0, 1.0), 0.75));
			float hw = beam_w * 0.5 * flick * wk;
			float dv = abs(v) / hw;
			// a fan's far end burns out ragged instead of stopping on a straight cut
			float fanned = max(fan - 1.0, 0.0) / max(fan, 1.0);
			float rag = (fbm(vec2(v * 3.0 + seed, t * 9.0)) - 0.5) * 0.6 * fanned;
			float taper = sm(0.0, 0.35, u - tu) * sm(0.0, 0.08 + 0.3 * fanned, hu - u + 0.02 + rag);
			// flame tongues: the wider the fan, the more the edge licks in and out
			float j = (fbm(vec2(u * 2.2 - t * 14.0, v * 2.6 / wk + 3.0)) - 0.5) * (0.35 + 0.25 * max(wk - 1.0, 0.0) / max(fan, 1.0));
			float dd = dv + j;
			float core = clamp(1.0 - dd * 1.15 + (fbm(vec2(u * 0.9 - t * 9.0, v * 1.8) + seed) - 0.45) * 0.45 * turb, 0.0, 1.0);
			vec4 r = ramp(clamp(core * 1.05, 0.0, 1.0));
			if (r.a > 0.0 && dd < 1.05) {
				c = over(c, vec4(r.rgb, taper));
			} else if (dd < 1.35) {
				c = over(c, vec4(col_glow, 0.28 * (1.35 - dd) / 0.3 * taper * (1.0 - sm(0.7, 1.0, abs(v) / (size_m.y * 0.5)))));
			}
			if (sparks > 0.0 && abs(v) < hw * 1.3 && h2(floor(vec2(u / pixel_m / 2.0, (v / pixel_m + t * 40.0) / 2.0))) > 1.0 - 0.03 * sparks) {
				c = over(c, vec4(col_spark, 0.9));
			}
		}
	} else {
		float q = clamp(age / 0.7, 0.0, 1.0);
		float RR = size_m.x * 0.5 * (0.18 + 0.82 * sqrt(q));
		float d = length(p);
		float ang = atan(p.y, p.x);
		float ring = abs(d - RR * 1.1);
		float ra = size_m.x * 0.5;
		if (d < RR) {
			float h = clamp((1.0 - d / RR) * 1.1 - q * 0.5 + (fbm(p * 5.0 / max(size_m.x, 0.1) * 6.0 + vec2(5.0, age * 6.0)) - 0.5) * 0.4, 0.0, 1.0);
			vec4 r = ramp(h);
			c = over(c, vec4(r.rgb, r.a * clamp(1.0 - q * 0.5, 0.0, 1.0)));
		}
		if (ring < pixel_m * 1.3) {
			c = over(c, vec4(col_spark, 0.8 * (1.0 - q)));
		}
	}
	if (c.a < 0.03) discard;
	ALBEDO = pow(c.rgb, vec3(2.2));
	ALPHA = c.a * fade;
}
