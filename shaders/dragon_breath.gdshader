shader_type canvas_item;
render_mode unshaded;
// Final v7 canvas constants; UV is axial/transverse distance in projected sprite heights.
uniform float length_h = 5.0;
uniform float head_h = 5.0;
uniform float tail_h = 0.0;
uniform float height_px = 76.0;
uniform float age = 0.0;
uniform bool retract = false;
void fragment() {
    float q = UV.x / max(length_h, 0.001);
    float wob = sin(UV.x * height_px * 0.05 - age * 14.0) * 0.045 * q;
    float d = abs(UV.y - wob);
    float edge = max(3.0 / height_px, 0.085) * 0.5;
    float rim = max(1.5 / height_px, 0.035) * 0.5;
    vec4 col = vec4(0.235, 0.306, 0.882, 0.62);
    if (d < 0.3 * 0.68) { col = vec4(0.490, 0.580, 1.0, 0.75); }
    if (d < 0.3 * 0.34) { col = vec4(0.894, 0.925, 1.0, 0.92); }
    // 18 flowing curved chevrons, clipped inside the .96-width core.
    float spacing_px = max(length_h * height_px / 18.0, 1.0);
    // Quadratic through (-.3*h2,-h2), control (+.35*h2,0), (-.3*h2,+h2).
    float curve_x = 0.27 * (0.025 - 0.325 * pow((UV.y - wob) / 0.27, 2.0));
    float band = fract(((UV.x - curve_x) * height_px - age * 340.0) / spacing_px);
    if (d < 0.288 && min(band, 1.0 - band) * spacing_px < max(1.5, height_px / 30.0) * 0.5) {
        col.rgb = mix(col.rgb, vec3(1.0), 0.55);
        col.a = max(col.a, 0.85);
    }
    if (abs(d - 0.204) < max(1.0 / height_px, 0.02) * 0.5) {
        col = mix(col, vec4(0.745, 0.804, 1.0, 0.85), 0.55);
    }
    if (d > 0.3 - edge) { col = vec4(0.078, 0.102, 0.408, 1.0); }
    if (abs(d - 0.3) < rim) { col = vec4(0.624, 0.863, 1.0, 1.0); }
    float mask = 1.0 - smoothstep(0.3 + edge - 0.01, 0.3 + edge, d);
    float fade_len = retract ? length_h * 0.4 : 0.8;
    mask *= clamp((UV.x - tail_h) / max(fade_len, 0.001), 0.0, 1.0);
    mask *= clamp((head_h - UV.x) / 0.8, 0.0, 1.0);
    COLOR = vec4(col.rgb, col.a * mask);
    // Same 16 motes as the canvas, in the beam's own bounded surface (no extra glow pass).
    for (int i = 0; i < 16; i++) {
        float f = float(i);
        float phase = fract(age * 3.0 + f * 0.0625);
        float u = mix(tail_h, head_h, phase);
        float rnd = fract(sin((f + 2.0) * 127.1 + 311.7) * 43758.5453);
        float off = (rnd - 0.5) * 0.3 * 1.4;
        float w = sin(u * height_px * 0.05 - age * 14.0) * 0.045 * u / max(length_h, 0.001);
        if (distance(UV, vec2(u, w + off)) < 0.045) {
            COLOR = vec4(i % 2 == 1 ? vec3(1.0) : vec3(0.784, 0.831, 1.0), 0.85 * (1.0 - phase * 0.4));
        }
    }
}
