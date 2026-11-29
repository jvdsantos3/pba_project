shader_type canvas_item;
render_mode unshaded;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 outline_color : source_color = vec4(1.0, 0.4, 0.7, 0.9);

float inside_frame(vec2 uv) {
    return float(uv.x >= frame_uv.x && uv.y >= frame_uv.y && uv.x < frame_uv.z && uv.y < frame_uv.w);
}

void fragment() {
    vec2 px = TEXTURE_PIXEL_SIZE;
    float center = texture(TEXTURE, UV).a * inside_frame(UV);
    float edge = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 at = UV + vec2(float(x), float(y)) * px;
            edge = max(edge, texture(TEXTURE, at).a * inside_frame(at));
        }
    }
    COLOR = vec4(outline_color.rgb, max(0.0, edge - center) * outline_color.a);
}
