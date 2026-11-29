shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float phase = 0.0;
void vertex() {
	// Camera-facing flame cards retain their world anchors and individual scales.
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.0),vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.0),vec4(INV_VIEW_MATRIX[2].xyz*length(MODEL_MATRIX[2].xyz),0.0),MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv=floor(UV*vec2(18.0,36.0))/vec2(18.0,36.0);
	float y=1.0-uv.y;
	float flicker=sin(y*15.0-TIME*9.0+phase)*0.07+sin(y*23.0-TIME*14.0-phase)*0.035;
	float width=(1.0-y)*(0.43+0.08*sin(TIME*7.0+phase));
	float taper=abs(uv.x-0.5-flicker*y);
	float edge=1.0-step(width,taper);
	float lobes=step(y,0.65+0.3*sin(uv.x*18.0+TIME*8.0+phase));
	vec3 col=vec3(0.88,0.16,0.025);
	col=mix(col,vec3(1.0,0.52,0.055),step(taper,width*0.7));
	col=mix(col,vec3(1.0,0.84,0.35),step(taper,width*0.38)*step(y,0.55));
	ALBEDO=col;
	EMISSION=col*0.1;
	ALPHA=edge*lobes*smoothstep(0.0,0.07,y);
}
