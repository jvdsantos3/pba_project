// Analytic normal map from authored volumes, independent of painted albedo brightness.
// xy = lobe centre, zw = radii, measured in trimmed sprite UVs. Depths use card-height units.
uniform vec4 tree_lobes[6];
uniform float tree_lobe_depths[6];
uniform float tree_card_aspect = 1.0;
uniform float tree_crown_bottom = 0.82;
uniform vec2 tree_trunk = vec2(0.5, 0.14); // centre / half-width

vec3 tree_lobe(vec2 uv, vec4 lobe, float depth) {
	vec2 p = (uv - lobe.xy) / max(lobe.zw, vec2(0.001));
	float z = sqrt(max(1.0 - dot(p, p), 0.0));
	if (z == 0.0) { return vec3(0.0); }
	return vec3(depth * z, -depth * p / (max(lobe.zw, vec2(0.001)) * max(z, 0.28)));
}

vec3 tree_normal(vec2 uv, vec3 albedo) {
	// Include pale birch bark; red apples and white blossom inside the crown stay leafy volumes.
	if (uv.y > tree_crown_bottom && albedo.g < albedo.r * 1.1) {
		float x = clamp((uv.x - tree_trunk.x) / tree_trunk.y, -0.85, 0.85);
		return normalize(vec3(x, 0.06, sqrt(1.0 - x * x)));
	}
	// Keep normal detail at the same coarse pixel scale as the art.
	vec2 grid = vec2(max(140.0 * tree_card_aspect, 1.0), 140.0);
	uv = (floor(uv * grid) + 0.5) / grid;
	vec3 surface = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (tree_lobe_depths[i] <= 0.0) { continue; }
		vec3 lobe = tree_lobe(uv, tree_lobes[i], tree_lobe_depths[i]);
		if (surface.x == 0.0) { surface = lobe; continue; }
		// Smooth union of both heights and derivatives avoids circular lighting seams.
		float blend = clamp(0.5 + 0.5 * (lobe.x - surface.x) / 0.09, 0.0, 1.0);
		surface = mix(surface, lobe, blend);
		surface.x += 0.09 * blend * (1.0 - blend);
	}
	// Account for the card's physical width: the same UV slope differs on a narrow poplar.
	return normalize(vec3(-surface.y / max(tree_card_aspect, 0.1), surface.z, 1.0));
}
