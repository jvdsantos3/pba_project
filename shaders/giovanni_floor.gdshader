shader_type spatial;
render_mode diffuse_lambert;
uniform bool stone = false;
uniform bool block = false;
varying vec2 at;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){at=VERTEX.xz;}
void fragment(){
 vec2 p=floor(at*32.0)/32.0;
 float coarse=noise(p*.65),grain=noise(p*11.0),wear=noise(p*2.4);
 vec3 c=mix(vec3(.16,.12,.075),vec3(.38,.285,.16),coarse*.5+wear*.3+grain*.2);
 if(stone){
  vec2 grid=p*vec2(.85,1.25);grid.x+=mod(floor(grid.y),2.0)*.5;
  vec2 f=fract(grid);float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
  float seam=smoothstep(.012,.04+wear*.025,edge);
  c=mix(vec3(.12,.125,.13),vec3(.28,.29,.30),noise(floor(grid)+.7)*.5+wear*.3+grain*.2)*mix(.45,1.0,seam);
  if(block)c=mix(vec3(.15,.16,.175),vec3(.30,.31,.325),coarse*.5+wear*.3+grain*.2);
 }else{
  float line=max(1.0-smoothstep(.025,.05,abs(p.x)),max((1.0-smoothstep(.025,.05,abs(abs(p.x)-1.2)))*step(abs(p.y),.85),(1.0-smoothstep(.025,.05,abs(abs(p.y)-.85)))*step(abs(p.x),1.2)));
  c=mix(c,vec3(.62,.59,.49),line*wear*.28);
 }
 ALBEDO=c;ROUGHNESS=.98;
}
