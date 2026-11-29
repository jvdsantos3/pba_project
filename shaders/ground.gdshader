shader_type spatial;
// Pixel-art ground for the HD-2D overworld — the world's ground plane, a zone's own lawn and the
// round terrace rims (one shader; terrain_rim_blend.gdshader was a copy of this plus the rim
// looks). The tiling texture is sampled in world
// space (nearest), then tinted by two layers of soft noise so large fields don't
// look flat (lighter meadows, darker damp patches).
render_mode diffuse_lambert;
#include "res://shaders/weather_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float tiles_per_meter = 0.5;
uniform vec3 tint_a : source_color = vec3(1.0, 1.0, 0.92);
uniform vec3 tint_b : source_color = vec3(0.78, 0.9, 0.78);
uniform vec3 tint_c : source_color = vec3(1.06, 1.02, 0.8);
uniform float noise_scale = 0.045;
uniform float patch_strength = 0.0;
// Per-zone look: 0 = the green meadow, 1 = grey rock/stone ground (Pewter).
uniform float desaturate = 0.0;
uniform float biome_strength = 0.0;
uniform vec2 biome_z = vec2(-350.0, -383.0);
// The world axis biome_z runs along: (0, 1) = z (Route 2/3, north-south), (1, 0) = x (Route 4).
uniform vec2 biome_axis = vec2(0.0, 1.0);
// Round terrace rims (scripts/world/terrain/round_rim.gd) draw with this same shader: their mesh
// carries the bank in vertex COLOR (r = height up the bank, g = rim edge, 1 - a = "this is bank"),
// and the two looks below. A plain ground mesh has no colours (white), so none of it applies.
uniform float rock_cover = 0.0;
uniform bool fractured_rock = false;
// PF10: water holes are cut out of the ground MESH (scripts/world/ground_holes.gd) — no per-pixel
// hole test and no discard here, so this stays a plain opaque shader with early-Z.

varying vec3 world_pos;
varying float bank_mask;
varying float bank_height;
varying float rim_edge;
varying vec3 world_normal;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

vec2 rock_cell(vec2 p) {
	vec2 base=floor(p);vec2 local=fract(p);
	float first=10.0;float second=10.0;float tone=.5;
	for(int x=-1;x<=1;x++) {
		for(int y=-1;y<=1;y++) {
			vec2 offset=vec2(float(x),float(y));vec2 seed=base+offset;
			vec2 site=offset+vec2(hash(seed+17.0),hash(seed+41.0))*.7+vec2(.15);
			float d=length(site-local);
			if(d<first){second=first;first=d;tone=hash(seed+73.0);}
			else if(d<second){second=d;}
		}
	}
	return vec2(tone,smoothstep(.025,.075,second-first));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bank_mask = 1.0 - COLOR.a;
	bank_height = COLOR.r;
	rim_edge = COLOR.g;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 uv = world_pos.xz * tiles_per_meter;
	vec3 c = texture(albedo_tex, uv).rgb;
	c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), desaturate);
	float n1 = noise(world_pos.xz * noise_scale);
	float n2 = noise(world_pos.xz * noise_scale * 3.7 + 17.0);
	vec3 tint = mix(tint_b, tint_a, smoothstep(0.3, 0.7, n1));
	tint = mix(tint, tint_c, smoothstep(0.62, 0.85, n2) * 0.6);
	ALBEDO = c * tint;
	if (biome_strength > 0.0) {
		float biome = clamp((biome_z.x - dot(world_pos.xz, biome_axis)) / max(biome_z.x - biome_z.y, 0.01), 0.0, 1.0);
		biome = smoothstep(0.0, 1.0, biome) * biome_strength;
		vec3 dry = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), 0.62) * vec3(1.12, 1.0, 0.79);
		ALBEDO = mix(c, dry, biome) * tint;
		float gravel = smoothstep(0.54, 0.72, noise(world_pos.xz * 0.24 + 42.0)) * biome * 0.7;
		vec3 limestone_soil = vec3(0.48, 0.46, 0.39) * (0.85 + 0.25 * noise(world_pos.xz * 3.0));
		ALBEDO = mix(ALBEDO, limestone_soil, gravel);
	}
	if (patch_strength > 0.0) {
		vec2 pixel = floor(world_pos.xz * 16.0) / 16.0;
		float patches = floor(noise(pixel * 0.28 + 91.0) * 6.0) / 5.0;
		ALBEDO *= 1.0 + (patches - 0.5) * patch_strength;
	}
	// Turf continues onto the rounded shoulder and rises from the foot in irregular patches.
	// At both mesh joints this is EXACTLY the same world-projected grass as the flat lawn.
	if (bank_mask > 0.001) {
		vec2 pixel = floor(world_pos.xz*16.0)/16.0;
		float breakup = noise(pixel*4.5+31.0)-0.5;
		float fine = noise(pixel*11.0+7.0)-0.5;
		float edge = bank_height + breakup*0.18 + fine*0.08;
		float green = max(smoothstep(0.62,0.94,edge),1.0-smoothstep(0.03,0.34,edge));
		green = max(green,smoothstep(0.98,1.0,bank_height));
		green = max(green,1.0-smoothstep(0.0,0.025,bank_height));
		float earth_noise = noise(vec2(pixel.x*2.7+pixel.y*.6,world_pos.y*3.0)+8.0);
		vec3 earth = mix(vec3(0.42,0.26,0.17),vec3(0.70,0.47,0.30),earth_noise);
		earth = floor(earth*24.0+0.5)/24.0;
		ALBEDO = mix(earth,ALBEDO,green);
	}
	if (rock_cover > 0.0 && !fractured_rock) {
		vec2 pixel = floor(world_pos.xz*16.0)/16.0;
		float grain = floor(noise(pixel*.85+5.0)*6.0)/5.0;
		vec2 cell=rock_cell(pixel*.55);
		vec3 limestone = mix(vec3(.62,.57,.48),vec3(.79,.73,.62),cell.x);
		limestone *= mix(.78,1.0,cell.y)*(.96+.06*grain);
		float moss=smoothstep(.54,.77,noise(pixel*.33+81.0))*(1.0-cell.y)*.7;
		limestone=mix(limestone,vec3(.31,.39,.17),moss);
		float cover = smoothstep(.04,.7,world_pos.y)*rock_cover;
		ALBEDO = mix(ALBEDO,limestone,cover);
	}
	if (fractured_rock) {
		vec2 pixel=floor(world_pos.xz*16.0)/16.0;
		float side=1.0-smoothstep(.35,.85,abs(world_normal.y));
		vec2 stone_uv=mix(pixel,vec2(pixel.x+pixel.y*.61,world_pos.y*2.8),side);
		vec2 warp=vec2(noise(stone_uv*.47+13.0),noise(stone_uv*.63+49.0))-.5;
		vec2 warped=stone_uv+warp*1.6;
		float grain=floor(noise(warped*7.0+7.0)*5.0)/4.0;
		float patches=noise(warped*.8+27.0);
		float layers=floor(noise(warped*2.2+11.0)*5.0)/4.0;
		vec3 stone=mix(vec3(.48,.42,.33),vec3(.83,.76,.63),patches*.45+layers*.35+grain*.2);
		// Sparse interrupted fractures, rather than a closed network of paving joints.
		float seam=1.0-smoothstep(.012,.04,abs(noise(warped*.65+31.0)-.50));
		seam*=smoothstep(.42,.68,noise(warped*1.8+51.0));
		stone*=1.0-seam*.22;
		float edge_patches=smoothstep(.32,.64,noise(pixel*.85+19.0));
		float green=rim_edge*edge_patches*(1.0-side);
		green=max(green,seam*smoothstep(.55,.75,noise(pixel*.8+71.0))*.65);
		vec3 moss=mix(vec3(.24,.35,.08),vec3(.46,.56,.16),grain);
		ALBEDO=mix(stone,moss,green);
	}
	ROUGHNESS = 1.0;
	vec4 w = weather_at(world_pos);
	weather_surface(ALBEDO, ROUGHNESS, 1.0, w, 1.0);
	SPECULAR = 0.2 * w.r;
	// D77: the lawn gets only a faint darker wet patch — no mirror. Puddles belong on paths/dirt
	// (path_organic), not on grass terrain.
	float pud = weather_puddle(world_pos.xz, w.r);
	ALBEDO *= 1.0 - 0.18 * pud;
}
