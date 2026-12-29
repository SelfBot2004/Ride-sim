shader_type spatial;
// Existing K33 author's terrain texture blend, adapted for Godot GL compatibility.
// Geometry and physical height remain the P01 verified-DTM grid.
uniform sampler2D evidence_mask : filter_linear, repeat_disable;
uniform vec2 mask_min = vec2(-400.0,-392.0);
uniform vec2 mask_size = vec2(961.0,993.0);
uniform sampler2D grass_color : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grass_rough : filter_linear_mipmap,repeat_enable;
uniform sampler2D grass_normal : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel_color : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel_rough : filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel_normal : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D paving_color : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D paving_rough : filter_linear_mipmap,repeat_enable;
uniform sampler2D paving_normal : hint_normal,filter_linear_mipmap,repeat_enable;
varying vec2 world_xz;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx)*0.1031);
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),f.x),f.y);
}
vec3 sat_color(vec3 c,float s,vec3 tint) {
	float g=dot(c,vec3(0.2126,0.7152,0.0722));
	return mix(vec3(g),c,s)*tint;
}
vec3 tangent_normal(vec3 n,float strength) {
	vec2 xy=(n.xy*2.0-1.0)*strength;
	return normalize(vec3(xy,sqrt(max(1.0-dot(xy,xy),0.001))));
}
void vertex(){
	vec4 world=MODEL_MATRIX*vec4(VERTEX,1.0);
	world_xz=world.xz;
}
void fragment(){
	vec2 mask_uv=(world_xz-mask_min+vec2(0.5))/mask_size;
	vec3 mask=texture(evidence_mask,clamp(mask_uv,vec2(0.0),vec2(1.0))).rgb;
	float coverage=mask.b;
	// Native source color remains at all ranges; fade microscopic normals and use
	// measured source roughness averages in far terrain to reduce fragment sampling.
	float detail_weight=1.0-smoothstep(80.0,100.0,distance(world_xz,CAMERA_POSITION_WORLD.xz));
	// Neutral unclassified ground outside original authored source coverage.
	vec3 col=vec3(0.32,0.32,0.30);
	float roughness=0.98;
	vec3 normal_map=vec3(0.0,0.0,1.0);
	// K33 authored 0.65m low-frequency UV warp, with an equivalent lightweight
	// Godot value-noise implementation (not a new invented terrain classification).
	vec2 coord=vec2(world_xz.x,-world_xz.y);
	coord += 0.65*vec2(noise2(coord*0.065),noise2(coord*0.065+vec2(31.0,17.0)));
	// Godot image origin top-left, source Blender north-oriented UV origin bottom-left.
	vec2 uv=vec2(coord.x,-coord.y);
	vec2 ux=dFdx(uv),uy=dFdy(uv);
	if (coverage>0.001) {
		float gp=clamp(mask.r/max(coverage,0.001),0.0,1.0);
		float rg=clamp(mask.g/max(coverage,0.001),0.0,1.0);
		float wg=(1.0-gp)*(1.0-rg); float wr=(1.0-gp)*rg; float wp=gp;

		vec3 mixed=vec3(0.0);float rr=0.0;vec3 nn=vec3(0.0);
		// Skip unused strata on the common fully grass/concrete pixels. Explicit
		// gradients preserve mip selection across mixed shader branches.
		if (wg>0.001) {
			vec2 a=uv*0.5;
			mixed += wg*sat_color(textureGrad(grass_color,a,ux*0.5,uy*0.5).rgb,0.9,vec3(0.92,0.97,0.89));
			float r=0.26306826;vec3 n=vec3(0.0,0.0,1.0);
			if(detail_weight>0.001){r=mix(r,textureGrad(grass_rough,a,ux*0.5,uy*0.5).r,detail_weight);n=mix(n,tangent_normal(textureGrad(grass_normal,a,ux*0.5,uy*0.5).rgb,0.55),detail_weight);}
			rr += wg*r;nn += wg*n;
		}
		if (wr>0.001) {
			vec2 a=uv*(2.0/3.0);
			mixed += wr*sat_color(textureGrad(gravel_color,a,ux*(2.0/3.0),uy*(2.0/3.0)).rgb,0.2,vec3(1.7,1.55,1.2));
			float r=0.6616356;vec3 n=vec3(0.0,0.0,1.0);
			if(detail_weight>0.001){r=mix(r,textureGrad(gravel_rough,a,ux*(2.0/3.0),uy*(2.0/3.0)).r,detail_weight);n=mix(n,tangent_normal(textureGrad(gravel_normal,a,ux*(2.0/3.0),uy*(2.0/3.0)).rgb,0.72),detail_weight);}
			rr += wr*r;nn += wr*n;
		}
		if (wp>0.001) {
			vec2 a=uv/3.4;
			mixed += wp*sat_color(textureGrad(paving_color,a,ux/3.4,uy/3.4).rgb,0.78,vec3(3.35,3.14,2.80));
			float r=0.7284004;vec3 n=vec3(0.0,0.0,1.0);
			if(detail_weight>0.001){r=mix(r,textureGrad(paving_rough,a,ux/3.4,uy/3.4).r,detail_weight);n=mix(n,tangent_normal(textureGrad(paving_normal,a,ux/3.4,uy/3.4).rgb,0.37),detail_weight);}
			rr += wp*r;nn += wp*n;
		}
		float n0=noise2(coord*0.075)*0.67+noise2(coord*0.15)*0.33;
		vec3 variation=mix(vec3(0.76,0.78,0.70),vec3(1.11,1.07,0.97),clamp((n0-0.12)/0.78,0.0,1.0));
		mixed*=mix(vec3(1.0),variation,0.75);
		col=mix(col,clamp(mixed,vec3(0.0),vec3(1.0)),coverage);
		roughness=mix(roughness,clamp(rr,0.0,1.0),coverage);
		normal_map=normalize(mix(normal_map,normalize(nn),coverage));
	}
	ALBEDO=col;ROUGHNESS=roughness;NORMAL_MAP=normal_map*0.5+0.5;NORMAL_MAP_DEPTH=1.0;METALLIC=0.0;
}
