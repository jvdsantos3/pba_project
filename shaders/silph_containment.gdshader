shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.4,0.75,0.85,1.0);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL),normalize(VIEW))),2.8);
	float scan = pow(max(0.0,sin(world.y*1.1-TIME*0.6)),32.0);
	float grid = 1.0-smoothstep(0.0,0.045,abs(fract(world.y*1.2)-0.5));
	ALBEDO = mix(vec3(0.17,0.32,0.37),tint.rgb,0.28);
	ALPHA = 0.035+edge*0.26+scan*0.035;
	EMISSION = tint.rgb*(edge*0.12+scan*0.12+grid*0.03);
	ROUGHNESS = 0.16;
	METALLIC = 0.15;
}
