shader_type spatial;
// D105 Hydro Pump water ribbon (docs/PMD_FX.md "Beams"). One stretched quad along the beam: the
// vertex stage waves it on a sine (so it is smooth and has no tile seams) and tapers the wave to
// zero at both ends; the fragment stage paints a white-hot core, light-blue -> blue edges and a
// soft cyan halo. The runtime fades `alpha_mul` in and out.
render_mode unshaded, cull_disabled;

uniform vec3 core_color : source_color = vec3(0.93, 0.99, 1.0);
uniform vec3 edge_color : source_color = vec3(0.16, 0.5, 1.0);
uniform vec3 glow_color : source_color = vec3(0.3, 0.85, 1.0);
uniform float length_m = 8.0;
uniform float wobble = 0.16;      // metres of sideways wave at mid-beam
uniform float wobble_len = 1.3;   // metres per wave
uniform float alpha_mul = 1.0;    // runtime fade
uniform float flow_speed = 7.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float env = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);  // 0 at the muzzle and the target
	float phase = UV.x * length_m / wobble_len * 6.2831853 + TIME * flow_speed;
	VERTEX.y += sin(phase) * wobble * env;
}

void fragment() {
	float d = abs(v_uv.y - 0.5) * 2.0;                 // 0 centre .. 1 edge
	// smoothstep with edge0 > edge1 is undefined in GLSL: written as 1 - smoothstep(lo, hi).
	float core = 1.0 - smoothstep(0.0, 0.5, d);
	float body = 1.0 - smoothstep(0.35, 1.05, d);
	float halo = (1.0 - smoothstep(0.0, 1.3, d)) * (1.0 - core);
	float ripple = 0.85 + 0.15 * sin(v_uv.x * length_m * 7.0 - TIME * 12.0);
	vec3 col = mix(edge_color, core_color, core);
	col = mix(col, glow_color, halo * 0.6);
	ALBEDO = col * ripple;
	ALPHA = clamp(body * 0.95 + halo * 0.35, 0.0, 1.0) * alpha_mul;
}
