shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Object-space, hand-sized pixel clusters. No time/no screen filter: patterns stay on the mesh.
uniform vec4 base_color : source_color = vec4(0.25,0.3,0.33,1.0);
uniform int surface_kind = 0; // steel, concrete, painted cladding, broken aggregate
instance uniform vec3 half_extents = vec3(1.0);
varying vec3 object_pos;
varying vec3 object_normal;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { object_pos=VERTEX; object_normal=NORMAL; }
void fragment() {
	vec3 n=abs(object_normal);
	vec2 p=object_pos.xy;
	vec2 bounds=half_extents.xy;
	if(n.y>max(n.x,n.z)) { p=object_pos.xz; bounds=half_extents.xz; }
	else if(n.x>n.z) { p=object_pos.zy; bounds=half_extents.zy; }
	vec2 cell=floor(p*14.0);
	vec2 group=floor(cell/vec2(4.0,3.0));
	float patch=hash(group);
	float chip=hash(floor(cell/2.0)+13.0);
	float grain=hash(cell);
	float edge=min(bounds.x-abs(p.x),bounds.y-abs(p.y));
	float rim=1.0-step(1.0,floor(max(edge,0.0)*14.0));
	vec3 col=base_color.rgb;
	if(surface_kind==0 || surface_kind==2) {
		// Broad plate joins, paired dark/light pixels, sparse rivets and horizontal scuffs.
		vec2 plate=mod(cell,vec2(18.0,22.0));
		float seam=1.0-step(1.0,min(plate.x,plate.y));
		float seam_lip=(1.0-step(2.0,min(plate.x,plate.y)))-seam;
		float bolt=(1.0-step(1.0,abs(plate.x-2.0)))*(1.0-step(1.0,abs(plate.y-2.0)));
		float scratch=step(0.86,patch)*(1.0-step(1.0,mod(cell.y,6.0)));
		col*=mix(0.88,1.08,floor(patch*3.0)/2.0);
		col*=1.0-seam*0.48;
		col+=vec3(0.025,0.038,0.045)*seam_lip;
		col+=vec3(0.055,0.065,0.068)*(scratch+bolt);
		float edge_wear=rim*step(0.22,chip);
		col=mix(col,vec3(0.27,0.32,0.34),edge_wear*(surface_kind==2?0.65:0.4));
		METALLIC=surface_kind==0?0.45:0.12;
		ROUGHNESS=0.8;
	} else {
		// Four discrete stone values; coarse aggregate clusters, not rainbow noise.
		float tone=floor(patch*4.0)/3.0;
		col*=mix(0.75,1.15,tone);
		float aggregate=step(0.82,chip);
		col=mix(col,base_color.rgb*1.3+vec3(0.035,0.027,0.017),aggregate*0.45);
		float pit=step(0.93,grain)*step(0.6,patch);
		col*=1.0-pit*0.28;
		float crack_x=mod(cell.x+floor(cell.y/4.0)*2.0,31.0);
		float crack=(1.0-step(1.0,crack_x))*step(0.28,hash(floor(cell.y/9.0)+vec2(4,8)));
		col*=1.0-crack*0.5;
		float broken=surface_kind==3?1.0:0.0;
		col+=vec3(0.065,0.06,0.048)*rim*step(0.3,chip)*(0.6+broken*0.4);
		METALLIC=0.0;
		ROUGHNESS=1.0;
	}
	ALBEDO=floor(max(col,vec3(0))*40.0+0.5)/40.0;
}
