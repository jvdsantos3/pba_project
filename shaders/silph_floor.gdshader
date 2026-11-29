shader_type spatial;
uniform sampler2D floor_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float ruined : hint_range(0.0, 1.0) = 0.0;
uniform int weather_kind = 0; // none, ice, storm, fire
uniform float weather_progress = 1.0;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	// Broad machined panels, restrained joints and local wear instead of hospital tiles.
	vec2 panel_uv = fract(p / vec2(2.0,2.0));
	vec2 seam = min(panel_uv,1.0-panel_uv);
	float joint = 1.0-smoothstep(0.005,0.018,min(seam.x,seam.y));
	float wear = fract(sin(dot(floor(p*8.0),vec2(12.9898,78.233)))*43758.5453);
	vec3 clean = mix(vec3(0.24,0.30,0.32),vec3(0.11,0.16,0.18),joint);
	clean *= 0.97+wear*0.06;
	float jag = sin(floor(p.y * 1.5) * 8.17) * 0.22;
	float fissure = min(abs(p.x + p.y * 0.45 + jag - 5.0), abs(p.x - p.y * 0.7 + jag + 4.0));
	float crack = 1.0 - smoothstep(0.015, 0.045, fissure);
	float chamber_distance = min(length(p-vec2(-8.0,-6.0)),min(length(p-vec2(0.0,-6.0)),length(p-vec2(8.0,-6.0))));
	float scorch = 1.0 - smoothstep(0.9,3.8,chamber_distance + (wear-0.5)*0.7);
	ALBEDO = floor(clean * 32.0 + 0.5) / 32.0;
	ALBEDO *= 1.0 - ruined * (crack * 0.7 + scorch * 0.78);
	METALLIC = 0.0;
	ROUGHNESS = mix(0.3, 0.92, ruined);
	// The attack pass paints a travelling front; only the roof receives the material.
	float front = smoothstep(13.0 - 26.0 * weather_progress - 1.8, 13.0 - 26.0 * weather_progress + 0.4, p.x);
	float bounds = (1.0 - smoothstep(10.5, 12.0, abs(p.x))) * (1.0 - smoothstep(6.5, 8.0, abs(p.y)));
	float coverage = front * bounds * step(0.5, float(weather_kind));
	float grain = fract(sin(dot(floor(p * 5.0), vec2(12.9898, 78.233))) * 43758.5453);
	if (weather_kind == 1) {
		float facets = floor(grain * 4.0) / 4.0;
		vec3 ice = mix(vec3(0.09, 0.30, 0.43), vec3(0.55, 0.84, 0.94), facets);
		float vein = 1.0 - smoothstep(0.015, 0.07, fissure);
		ice = mix(ice, vec3(0.8, 0.98, 1.0), vein);
		ALBEDO = mix(ALBEDO, ice, coverage * 0.9);
		ROUGHNESS = mix(ROUGHNESS, 0.22, coverage);
		METALLIC = coverage * 0.3;
		EMISSION = vec3(0.12,0.3,0.36) * vein * coverage * 0.4;
	} else if (weather_kind == 2) {
		ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.16,0.24,0.36), coverage * 0.88);
		ROUGHNESS = mix(ROUGHNESS, 0.14, coverage);
		METALLIC = coverage * 0.4;
		float charge = pow(max(0.0, sin(p.x * 3.0 + floor(p.y * 2.0) * 9.0 - TIME * 12.0)), 28.0);
		EMISSION = vec3(0.22,0.32,0.6) * charge * coverage * crack * 2.0;
	} else if (weather_kind == 3) {
		ALBEDO = mix(ALBEDO, vec3(0.035,0.023,0.018) + grain * 0.04, coverage * 0.85);
		float ember = (1.0 - smoothstep(0.02, 0.12, fissure)) * (0.7 + 0.3*sin(TIME*3.0+p.y));
		EMISSION = vec3(1.0,0.17,0.015) * ember * coverage * 2.3;
	}
}
