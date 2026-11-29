shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float wind_time;
global uniform float wind_strength;
global uniform float wind_gust;
uniform float phase = 0.0;
uniform vec3 cloth = vec3(0.13,0.28,0.065);   // Viridian green; Cerulean sets navy (street_banner.gd)
void vertex() {
    float pinned = UV.y * UV.y;
    VERTEX.z += sin(wind_time*2.0 + phase + UV.y*5.0 + UV.x*2.0)
        * (0.004 + wind_strength*0.012 + wind_gust*0.01) * pinned;
}
void fragment() {
    vec2 p = (UV - vec2(0.5,0.48)) * vec2(1.0,2.35);
    float r = length(p);
    bool ring = r < 0.29 && r > 0.20;
    bool button = r < 0.07;
    bool stripe = abs(p.y)<0.024 && abs(p.x)<0.29 && abs(p.x)>0.10;
    ALBEDO = (ring || button || stripe) ? vec3(0.91,0.88,0.68) : cloth;
    ROUGHNESS = 1.0;
}
