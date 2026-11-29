shader_type spatial;
// Picked stat mask: blue/down or red/up, 650 ms lifetime and the 900 ms mockup's scroll speed.
// Overlay the existing sprite geometry so its current frame, anchor and scaling stay exact.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D mask_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 frame_px = vec2(32.0);
uniform vec2 anchor_px = vec2(0.0);
uniform float visible_px = 32.0;
uniform float half_stroke = 0.025;
uniform int billboard_mode = 2;
uniform float age = 0.0;
uniform float opacity = 0.0;
uniform float wet_strength = 0.0;
uniform vec3 wet_color : source_color = vec3(0.4196, 0.7686, 0.9294);
uniform vec3 wet_highlight : source_color = vec3(0.8784, 0.9765, 1.0);
uniform float direction = 1.0; // +1: blue/down, -1: red/up
uniform vec3 base_color : source_color = vec3(0.196078, 0.388235, 0.850980); // #3263d9
uniform vec3 arrow_color : source_color = vec3(0.607843, 0.862745, 1.0); // #9bdcff

void vertex() {
    // Match BaseMaterial3D's fixed-Y billboard, including the body's non-uniform scale.
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz));
    vec3 up = vec3(0.0, 1.0, 0.0);
    vec3 back = normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, up));
    if (billboard_mode == 1) {
        right = MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
        up = MAIN_CAM_INV_VIEW_MATRIX[1].xyz;
        back = MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
    }
    if (billboard_mode != 0) {
        MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
            vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
            vec4(up * length(MODEL_MATRIX[1].xyz), 0.0),
            vec4(back * length(MODEL_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
    }
}

void fragment() {
    vec2 local_uv = (UV - frame_uv.xy) / frame_uv.zw;
    vec2 p = ((local_uv - 0.5) * frame_px + vec2(anchor_px.x, -anchor_px.y)) / visible_px;
    float x = abs(mod(p.x, 0.30) - 0.15);
    // Independent of lifetime: a 650 ms effect shows only part of the slower 900 ms sweep.
    float y = p.y * direction - age * (1.15 / 0.90);
    float v = abs(mod(y - (0.025 - x * (0.095 / 0.09)) + 0.14, 0.28) - 0.14);
    float arrow = (1.0 - step(0.09, x)) * (1.0 - step(half_stroke, v));
    float drip = step(0.82, fract(p.x * 11.0 + sin(floor(p.x * 11.0)) * 3.0)) * step(0.35, fract(p.y * 3.0 - TIME * 0.8 + p.x * 5.0));
    vec4 source = texture(mask_tex, UV);
    // Wet fabric/skin keeps its own colour and receives the scene's night lighting.
    vec3 wet = mix(source.rgb * 0.9, mix(wet_color, wet_highlight, drip), 0.12 + drip * 0.12);
    float status = step(0.001, opacity);
    ALBEDO = wet * (1.0 - status);
    // Only the brief stat arrows retain the approved unlit colours.
    EMISSION = mix(base_color, arrow_color, arrow) * status;
    ALPHA = source.a * COLOR.a * mix(wet_strength * (0.15 + drip * 0.65), opacity, status);
}
