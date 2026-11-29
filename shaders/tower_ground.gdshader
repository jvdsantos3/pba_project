shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Facility terrain: irregular sand/stone or forest floor, never a tiled training mat.
uniform sampler2D rock_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool forest = false;
varying vec3 wp;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p) {
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
 vec2 p=floor(wp.xz*32.0)/32.0;
 float patches=noise(p*.7)+noise(p*1.9)*.3;
 if(forest){
  vec3 base=texture(grass_tex,p*.6).rgb;
  vec3 green=mix(vec3(.27,.36,.18),vec3(.48,.58,.30),smoothstep(.3,.95,patches));
  ALBEDO=base*green*1.8;
 }else{
  vec3 stone=texture(rock_tex,p*.48).rgb*.95;
  vec3 sand=mix(vec3(.54,.45,.30),vec3(.72,.63,.46),noise(p*7.0));
  ALBEDO=mix(sand,stone,smoothstep(.48,.9,patches));
 }
 ROUGHNESS=1.0;
}
