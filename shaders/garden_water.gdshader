shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float r = length(local_position.xz);
	float ring = pow(0.5 + 0.5 * sin(r * 95.0 - TIME * 3.5), 12.0);
	ALBEDO = mix(vec3(0.13, 0.59, 0.72), vec3(0.58, 0.88, 0.88), ring * 0.45);
	ROUGHNESS = 0.3;
}
