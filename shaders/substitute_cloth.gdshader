shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D source_tex : source_color, filter_nearest, repeat_disable;
uniform int billboard_mode = 2;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fade = 1.0;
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
        MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * length(MODEL_MATRIX[0].xyz), 0.0), vec4(up * length(MODEL_MATRIX[1].xyz), 0.0), vec4(forward * length(MODEL_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
    }
}
// The picked HTML blends in sRGB. Spatial shader colour literals are linear;
// convert explicitly so the cloth is sage green instead of washed-out cream.
vec3 to_srgb(vec3 c) {
    return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
vec3 to_linear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void fragment() {
    vec4 tex = texture(source_tex, UV);
    vec2 p = (UV - frame_uv.xy) / frame_uv.zw;
    vec3 cloth = mix(to_srgb(tex.rgb), vec3(165.0, 184.0, 125.0) / 255.0, 0.85);
    // Exact placement of the mockup's 96px seam: (33,22) to (39,76).
    float seam_x = (33.0 + (p.y * 96.0 - 22.0) / 9.0) / 96.0;
    float seam = 1.0 - step(1.0 / 96.0, abs(p.x - seam_x));
    // 2px cross stitches, 12px long, every 9px; the previous phase was subpixel-thin.
    float phase = fract((p.y * 96.0 - 30.0 + (p.x - seam_x) * 32.0) / 9.0);
    float stitch = (1.0 - step(6.0 / 96.0, abs(p.x - seam_x))) * (1.0 - step(1.0 / 9.0, abs(phase - 0.5)));
    float seam_band = step(22.0 / 96.0, p.y) * (1.0 - step(76.0 / 96.0, p.y));
    float stitch_band = step(30.0 / 96.0, p.y) * (1.0 - step(74.0 / 96.0, p.y));
    cloth = mix(cloth, vec3(68.0, 86.0, 66.0) / 255.0, max(seam * seam_band, stitch * stitch_band));
    ALBEDO = to_linear(cloth);
    ALPHA = tex.a * fade;
    ALPHA_SCISSOR_THRESHOLD = 0.1;
}
