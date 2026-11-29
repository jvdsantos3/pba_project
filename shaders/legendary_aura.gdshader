shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Separate sprite pass: the original lit body, alpha cut and combat flashes stay intact.
uniform sampler2D source_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 aura_color : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform int element = 0; // ice, electricity, fire, psychic
uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float radius_px : hint_range(1.0, 8.0) = 4.0;
uniform vec4 frame_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform int billboard_mode = 2;

void vertex() {
	if (billboard_mode != 0) {
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		vec3 forward = INV_VIEW_MATRIX[2].xyz;
		if (billboard_mode == 2) {
			right = normalize(vec3(right.x, 0.0, right.z));
			up = vec3(0.0, 1.0, 0.0);
			forward = cross(right, up);
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(up * length(MODEL_MATRIX[1].xyz), 0.0),
			vec4(forward * length(MODEL_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
	}
}

float mask_at(vec2 uv) {
	// Never pull pixels from a neighbouring animation frame or facing row.
	vec2 hi = frame_rect.xy + frame_rect.zw;
	if (any(lessThan(uv, frame_rect.xy)) || any(greaterThanEqual(uv, hi))) {
		return 0.0;
	}
	return texture(source_tex, uv).a;
}

void fragment() {
	vec2 px = 1.0 / vec2(textureSize(source_tex, 0));
	vec2 local = (UV - frame_rect.xy) / frame_rect.zw;
	vec2 cell = floor(local * frame_rect.zw / px);
	float clock = TIME;
	float radius = radius_px;
	float pattern = 1.0;
	vec2 drift = vec2(0.0);
	if (element == 0) {
		// Slow crystalline facets and cold glints.
		radius *= 0.8 + 0.15 * sin(clock * 1.8);
		pattern = 0.35 + 0.65 * pow(max(0.0, sin(cell.x * 1.7 + cell.y * 0.9 - clock * 2.0)), 8.0);
	} else if (element == 1) {
		// Stepped, angular arcs change at 12 Hz instead of smooth flame noise.
		float tick = floor(clock * 12.0);
		float zig = abs(fract(cell.y * 0.13 + tick * 0.17) * 2.0 - 1.0);
		pattern = 0.2 + 0.8 * step(0.65, sin(cell.x * 0.8 + zig * 12.0 + tick));
		radius *= 0.7 + pattern * 0.5;
	} else if (element == 3) {
		// Psychic: a breathing halo with ripples that travel up the silhouette.
		radius *= 0.85 + 0.15 * sin(clock * 2.2);
		pattern = 0.45 + 0.55 * (0.5 + 0.5 * sin(cell.y * 0.35 - clock * 3.0 + sin(cell.x * 0.5 + clock)));
		drift.y = (1.0 + sin(cell.x * 0.4 - clock * 2.0)) * px.y;
	} else {
		// Sample the silhouette below each pixel so tongues rise above the wings.
		drift.y = (2.0 + 2.0 * sin(cell.x * 0.65 - clock * 6.0)) * px.y;
		radius *= 0.8 + 0.2 * sin(cell.x * 0.8 - clock * 7.0);
		pattern = 0.4 + 0.6 * pow(0.5 + 0.5 * sin(cell.y * 0.5 + clock * 7.0 + sin(cell.x)), 2.0);
	}
	float halo = 0.0;
	float inner = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 direction = vec2(cos(a), sin(a));
		halo = max(halo, mask_at(UV + direction * px * radius + drift));
		inner = max(inner, mask_at(UV + direction * px * 1.2));
	}
	float body = mask_at(UV);
	float edge = max(halo * pattern * 0.65, inner * 0.7) * (1.0 - body);
	ALBEDO = mix(aura_color.rgb, vec3(1.0), inner * 0.45);
	ALPHA = edge * strength * aura_color.a;
}
