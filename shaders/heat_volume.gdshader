shader_type canvas_item;
render_mode unshaded;
uniform vec2 mouth;
uniform vec2 axis;
uniform float head;
uniform float tail;
uniform float height_px;
varying vec2 point;
void vertex() { point = VERTEX; }
void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float along = dot(point - mouth, axis);
    float start = mix(.95, .8, clamp((along-tail)/(height_px*3.), 0., 1.));
    float front = clamp((head-along)/(height_px*1.2), 0., 1.);
    COLOR *= tex * vec4(vec3(1.), start*front);
}
