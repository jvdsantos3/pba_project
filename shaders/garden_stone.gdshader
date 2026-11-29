shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 position_world;
varying vec3 stone_color;
void vertex() {
    position_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    stone_color = COLOR.rgb;
}
void fragment() {
    // Subtle material grain, no baked light: the actual coursed blocks provide the joints.
    vec3 cell = floor(position_world*32.0);
    float grain = fract(sin(dot(cell,vec3(12.9898,78.233,37.719)))*43758.5453);
    ALBEDO = stone_color*(0.97+grain*0.05);
    ROUGHNESS = .96;
}
