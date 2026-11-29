shader_type spatial;
render_mode unshaded,cull_disabled,depth_prepass_alpha;
varying vec2 uv;
void vertex(){uv=UV;VERTEX.x+=sin(TIME*4.0+UV.y*5.0)*.06*(1.0-UV.y);}
void fragment(){
 float height=1.0-uv.y;
 float width=.43*(1.0-height)+.04;
 float wave=sin(height*17.0-TIME*7.0)*.035;
 float edge=abs(uv.x-.5+wave)/width;
 float alpha=(1.0-smoothstep(.55,1.0,edge))*smoothstep(.02,.15,uv.y);
 if(alpha<.08)discard;
 ALBEDO=mix(vec3(1.0,.18,.025),vec3(1.0,.85,.3),uv.y);
 EMISSION=ALBEDO*2.0;ALPHA=alpha*.9;
}
