shader_type spatial;
// Existing K33 author's terrain texture blend, adapted for Godot GL compatibility.
// Geometry and physical height remain the P01 verified-DTM grid.
uniform sampler2D evidence_mask : filter_linear, repeat_disable;
uniform vec2 mask_min = vec2(-400.0,-392.0);
uniform vec2 mask_size = vec2(961.0,993.0);
// Optional P05 exact mapped asphalt footprint; no physical surface geometry.
uniform bool arrival_asphalt_enabled = false;
// Optional 2023 aerial-derived carpark paint. Shares original arrival sampler.
uniform bool arrival_markings_atlas_enabled = false;
uniform sampler2D arrival_asphalt_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 arrival_min = vec2(0.0);
uniform vec2 arrival_span = vec2(1.0);
// Optional P06 mapped grass-class extension only where original authored mask has no coverage.
uniform bool mapped_grass_enabled = false;
uniform sampler2D mapped_grass_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 mapped_grass_min = vec2(0.0);
uniform vec2 mapped_grass_size = vec2(1.0);
// P32 observed Rhino grassland interior; no surface geometry.
uniform bool zoo_rhino_grass_enabled = false;
uniform sampler2D zoo_rhino_grass_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 zoo_rhino_grass_min = vec2(0.0);
uniform vec2 zoo_rhino_grass_size = vec2(1.0);
// P33 observed Addax grassland interior; no surface geometry.
uniform bool zoo_addax_grass_enabled = false;
uniform sampler2D zoo_addax_grass_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 zoo_addax_grass_min = vec2(0.0);
uniform vec2 zoo_addax_grass_size = vec2(1.0);
// P13 source-tagged paved enclosure; fractional coverage remains local.
uniform bool pterodactyl_paving_enabled = false;
uniform sampler2D pterodactyl_paving_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 pterodactyl_min = vec2(80.0,78.0);
uniform vec2 pterodactyl_span = vec2(32.0);
// Optional P21 Swoosh Air photo-backed warm hardstanding class, exact mapped fenced footprint.
uniform bool swoosh_paving_enabled = false;
// P41 shares existing Swoosh sampler to avoid exceeding mobile texture units.
uniform bool velocity_surface_atlas_enabled = false;
uniform bool velocity_north_enabled = false;
uniform bool broad_paths_enabled = false;
uniform bool p49_promenade_enabled = false;
uniform bool p50_forecourt_enabled = false;
uniform bool p51_path_patches_enabled = false;
uniform bool p57_west_hardstanding_enabled = false;
uniform bool p60_azur_south_gap_enabled = false;
uniform bool p61_west_link_hardstanding_enabled = false;
uniform bool p62_dino_apron_enabled = false;
uniform bool p63_west_exposed_enabled = false;
uniform bool p67_picnic_seam_enabled = false;
uniform bool p71_metropolis_hub_enabled = false;
uniform bool west_plaza_exposed_enabled = false;
uniform bool ornamental_bed_enabled = false;
uniform vec2 velocity_atlas_size = vec2(96.0,56.0);
uniform sampler2D swoosh_paving_mask : hint_default_black, filter_nearest, repeat_disable;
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
// Godot adaptation of the existing K33 K10 tarmac-like authored material.
// Source ramp endpoints, scales and multiply factor retained. Noise function
// is the existing lightweight Godot equivalent, not exact Blender Perlin.
float tarmac_fbm(vec2 p) {
	return (noise2(p)*0.5+noise2(p*2.0)*0.25+noise2(p*4.0)*0.125+noise2(p*8.0)*0.0625+noise2(p*16.0)*0.03125)/0.96875;
}
float tarmac_fine(vec2 p) {
	return (noise2(p)*0.5+noise2(p*2.0)*0.25+noise2(p*4.0)*0.125+noise2(p*8.0)*0.03125)/0.90625;
}
void vertex(){
	vec4 world=MODEL_MATRIX*vec4(VERTEX,1.0);
	world_xz=world.xz;
}
void fragment(){
	vec2 mask_uv=(world_xz-mask_min+vec2(0.5))/mask_size;
	vec3 mask=texture(evidence_mask,clamp(mask_uv,vec2(0.0),vec2(1.0))).rgb;
	vec2 grass_uv=(world_xz-mapped_grass_min+vec2(0.5))/mapped_grass_size;
	if(mapped_grass_enabled && all(greaterThanEqual(grass_uv,vec2(0.0))) && all(lessThanEqual(grass_uv,vec2(1.0)))) {
		// Preserve existing authored coverage; fill unclassified fraction only.
		mask.b=max(mask.b,texture(mapped_grass_mask,grass_uv).r);
	}
	vec2 zoo_rhino_uv=(world_xz-zoo_rhino_grass_min+vec2(0.5))/zoo_rhino_grass_size;
	if(zoo_rhino_grass_enabled && all(greaterThanEqual(zoo_rhino_uv,vec2(0.0))) && all(lessThanEqual(zoo_rhino_uv,vec2(1.0)))) {
		// Exact previously unclassified nodes only; never replace authored coverage.
		mask.b=max(mask.b,texture(zoo_rhino_grass_mask,zoo_rhino_uv).r);
	}
	vec2 zoo_addax_uv=(world_xz-zoo_addax_grass_min+vec2(0.5))/zoo_addax_grass_size;
	if(zoo_addax_grass_enabled && all(greaterThanEqual(zoo_addax_uv,vec2(0.0))) && all(lessThanEqual(zoo_addax_uv,vec2(1.0)))) {
		// Exact previously unclassified nodes only; never replace authored coverage.
		mask.b=max(mask.b,texture(zoo_addax_grass_mask,zoo_addax_uv).r);
	}
	vec2 pterodactyl_uv=(world_xz-pterodactyl_min)/pterodactyl_span;
	if(pterodactyl_paving_enabled && all(greaterThanEqual(pterodactyl_uv,vec2(0.0))) && all(lessThanEqual(pterodactyl_uv,vec2(1.0)))) {
		// Use existing PBR concrete material and existing surveyed ground.
		mask=mix(mask,vec3(1.0,0.0,1.0),texture(pterodactyl_paving_mask,pterodactyl_uv).r);
	}
	float swoosh_weight=0.0;
	vec2 swoosh_uv=(world_xz-vec2(91.0,6.0))/vec2(14.0,14.0);
	if(swoosh_paving_enabled && all(greaterThanEqual(swoosh_uv,vec2(0.0))) && all(lessThan(swoosh_uv,vec2(1.0)))) {
		vec2 swoosh_sample=velocity_surface_atlas_enabled?swoosh_uv*vec2(56.0)/velocity_atlas_size:swoosh_uv;
		swoosh_weight=texture(swoosh_paving_mask,swoosh_sample).r;
		mask=mix(mask,vec3(1.0,0.0,1.0),swoosh_weight);
	}
	vec2 velocity_north_uv=(world_xz-vec2(-49.0,-32.0))/vec2(10.0,14.0);
	if(velocity_north_enabled && all(greaterThanEqual(velocity_north_uv,vec2(0.0))) && all(lessThan(velocity_north_uv,vec2(1.0)))) {
		float north_weight=texture(swoosh_paving_mask,(vec2(56.0,0.0)+velocity_north_uv*vec2(40.0,56.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),north_weight);
	}
	if(broad_paths_enabled) {
		vec2 navigator_apron_uv=(world_xz-vec2(-58.0,-53.0))/vec2(14.0,26.0);
		if(all(greaterThanEqual(navigator_apron_uv,vec2(0.0))) && all(lessThan(navigator_apron_uv,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(0.0,56.0)+navigator_apron_uv*vec2(28.0,52.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
		vec2 velocity_east_plaza_uv=(world_xz-vec2(5.0,-17.0))/vec2(13.0,32.0);
		if(all(greaterThanEqual(velocity_east_plaza_uv,vec2(0.0))) && all(lessThan(velocity_east_plaza_uv,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(28.0,56.0)+velocity_east_plaza_uv*vec2(26.0,64.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
		vec2 inner_plaza_uv=(world_xz-vec2(-43.0,44.0))/vec2(34.0,11.0);
		if(all(greaterThanEqual(inner_plaza_uv,vec2(0.0))) && all(lessThan(inner_plaza_uv,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(56.0,56.0)+inner_plaza_uv*vec2(68.0,22.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
	}
	vec2 p49_uv=(world_xz-vec2(-13.0,15.0))/vec2(31.0,28.5);
	if(p49_promenade_enabled && all(greaterThanEqual(p49_uv,vec2(0.0))) && all(lessThan(p49_uv,vec2(1.0)))) {
		float p49_weight=texture(swoosh_paving_mask,(vec2(0.0,120.0)+p49_uv*vec2(62.0,57.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),p49_weight);
	}
	vec2 p50_uv=(world_xz-vec2(-36.5,-34.5))/vec2(51.5,17.0);
	if(p50_forecourt_enabled && all(greaterThanEqual(p50_uv,vec2(0.0))) && all(lessThan(p50_uv,vec2(1.0)))) {
		float p50_weight=texture(swoosh_paving_mask,(vec2(0.0,177.0)+p50_uv*vec2(103.0,34.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),p50_weight);
	}
	if(p51_path_patches_enabled) {
		vec2 p51_a=(world_xz-vec2(-57.0,-66.0))/vec2(8.5,13.0);
		if(all(greaterThanEqual(p51_a,vec2(0.0))) && all(lessThan(p51_a,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(0.0,211.0)+p51_a*vec2(17.0,26.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
		vec2 p51_b=(world_xz-vec2(13.5,43.5))/vec2(7.5,12.0);
		if(all(greaterThanEqual(p51_b,vec2(0.0))) && all(lessThan(p51_b,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(17.0,211.0)+p51_b*vec2(15.0,24.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
	}
	vec2 p57_uv=(world_xz-vec2(-7.5,12.0))/vec2(21.0,32.0);
	if(p57_west_hardstanding_enabled && all(greaterThanEqual(p57_uv,vec2(0.0))) && all(lessThan(p57_uv,vec2(1.0)))) {
		float p57_weight=texture(swoosh_paving_mask,(vec2(0.0,237.0)+p57_uv*vec2(42.0,64.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),p57_weight);
	}
	vec2 p60_uv=(world_xz-vec2(-7.5,43.5))/vec2(10.0,5.0);
	if(p60_azur_south_gap_enabled && all(greaterThanEqual(p60_uv,vec2(0.0))) && all(lessThan(p60_uv,vec2(1.0)))) {
		float p60_weight=texture(swoosh_paving_mask,(vec2(0.0,301.0)+p60_uv*vec2(20.0,10.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),p60_weight);
	}
	vec2 p61_uv=(world_xz-vec2(-12.5,50.5))/vec2(6.0,5.3);
	if(p61_west_link_hardstanding_enabled && all(greaterThanEqual(p61_uv,vec2(0.0))) && all(lessThan(p61_uv,vec2(1.0)))) {
		float p61_weight=texture(swoosh_paving_mask,(vec2(0.0,311.0)+p61_uv*vec2(60.0,53.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),p61_weight);
	}
	vec2 p62_uv=(world_xz-vec2(56.5,137.5))/vec2(13.5,12.5);
	if(p62_dino_apron_enabled && all(greaterThanEqual(p62_uv,vec2(0.0))) && all(lessThan(p62_uv,vec2(1.0)))) {
		// Intentional scoped correction of known gravel: coverage B stays exactly the same.
		float p62_weight=texture(swoosh_paving_mask,(vec2(0.0,364.0)+p62_uv*vec2(27.0,25.0))/velocity_atlas_size).r;
		mask.rg=mix(mask.rg,vec2(1.0,0.0),p62_weight);
	}
	vec2 p63_south_uv=(world_xz-vec2(-8.5,42.5))/vec2(3.3,7.0);
	if(p63_west_exposed_enabled && all(greaterThanEqual(p63_south_uv,vec2(0.0))) && all(lessThan(p63_south_uv,vec2(1.0)))) {
		float w63s=texture(swoosh_paving_mask,(vec2(0.0,389.0)+p63_south_uv*vec2(33.0,70.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),w63s);
	}
	vec2 p63_middle_uv=(world_xz-vec2(-1.0,15.5))/vec2(7.8,11.0);
	if(p63_west_exposed_enabled && all(greaterThanEqual(p63_middle_uv,vec2(0.0))) && all(lessThan(p63_middle_uv,vec2(1.0)))) {
		float w63m=texture(swoosh_paving_mask,(vec2(33.0,389.0)+p63_middle_uv*vec2(78.0,110.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),w63m);
	}
	// Only exact covered source-facing buried cells; preserve base coverage B, reuse existing paving PBR.
	vec2 p67_picnic_uv=(world_xz-vec2(18.975,352.975))/vec2(2.05);
	if(p67_picnic_seam_enabled && all(greaterThanEqual(p67_picnic_uv,vec2(0.0))) && all(lessThan(p67_picnic_uv,vec2(1.0)))) {
		float w67=texture(swoosh_paving_mask,(vec2(0.0,499.0)+p67_picnic_uv*vec2(41.0))/velocity_atlas_size).r;
		mask.rg=mix(mask.rg,vec2(mask.b,0.0),w67);
	}
	// P71 source-exposed Metropolis-Hub local visual hardstanding, no new sampler or collision.
	if(p71_metropolis_hub_enabled) {
		vec2 p71a=(world_xz-vec2(-8.5,-22.5))/vec2(21.5,12.5);
		if(all(greaterThanEqual(p71a,vec2(0.0))) && all(lessThan(p71a,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(0.0,540.0)+p71a*vec2(86.0,50.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
		vec2 p71b=(world_xz-vec2(-19.0,-65.0))/vec2(8.5,36.0);
		if(all(greaterThanEqual(p71b,vec2(0.0))) && all(lessThan(p71b,vec2(1.0)))) {
			float p=texture(swoosh_paving_mask,(vec2(86.0,540.0)+p71b*vec2(34.0,144.0))/velocity_atlas_size).r*(1.0-mask.b);
			mask=mix(mask,vec3(1.0,0.0,1.0),p);
		}
	}
	// Source-relative approximate pale west hardstanding: same PBR and atlas, no geometry.
	vec2 west_plaza_uv=(world_xz-vec2(-21.75,37.5))/vec2(8.75,6.5);
	if(west_plaza_exposed_enabled && all(greaterThanEqual(west_plaza_uv,vec2(0.0))) && all(lessThan(west_plaza_uv,vec2(1.0)))) {
		float west_weight=texture(swoosh_paving_mask,(vec2(0.0,684.0)+west_plaza_uv*vec2(35.0,26.0))/velocity_atlas_size).r*(1.0-mask.b);
		mask=mix(mask,vec3(1.0,0.0,1.0),west_weight);
	}
	float coverage=mask.b;
	vec2 arrival_uv=(world_xz-arrival_min)/arrival_span;
	float asphalt_weight=0.0;
	float parking_paint_weight=0.0;
	if(arrival_asphalt_enabled && all(greaterThanEqual(arrival_uv,vec2(0.0))) && all(lessThanEqual(arrival_uv,vec2(1.0)))) {
		if(arrival_markings_atlas_enabled) {
			// Exact old 202×354 R8 mask in atlas slot, replicated gutters keep original filter.
			asphalt_weight=texture(arrival_asphalt_mask,(vec2(1.0)+arrival_uv*vec2(202.0,354.0))/vec2(1014.0,1418.0)).r;
			parking_paint_weight=texture(arrival_asphalt_mask,(vec2(205.0,1.0)+arrival_uv*vec2(808.0,1416.0))/vec2(1014.0,1418.0)).r;
		} else {
			asphalt_weight=texture(arrival_asphalt_mask,arrival_uv).r;
		}
	}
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
	if (coverage>0.001 && asphalt_weight<0.999) {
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
			// Visual approximation of warm, darker weathered hardstanding.
			vec3 paved_tint=mix(vec3(3.35,3.14,2.80),vec3(1.84,1.38,1.03),swoosh_weight);
			vec3 pc=mix(vec3(0.12477,0.11697,0.10702),textureGrad(paving_color,a,ux/3.4,uy/3.4).rgb,0.65);
			mixed += wp*sat_color(pc,0.78,paved_tint);
			float r=0.75346026;vec3 n=vec3(0.0,0.0,1.0);
			if(detail_weight>0.001){r=mix(r,mix(textureGrad(paving_rough,a,ux/3.4,uy/3.4).r,0.80,0.35),detail_weight);n=mix(n,tangent_normal(textureGrad(paving_normal,a,ux/3.4,uy/3.4).rgb,0.25),detail_weight);}
			rr += wp*r;nn += wp*n;
		}
		float n0=noise2(coord*0.075)*0.67+noise2(coord*0.15)*0.33;
		vec3 variation=mix(vec3(0.76,0.78,0.70),vec3(1.11,1.07,0.97),clamp((n0-0.12)/0.78,0.0,1.0));
		mixed*=mix(vec3(1.0),variation,0.75);
		col=mix(col,clamp(mixed,vec3(0.0),vec3(1.0)),coverage);
		roughness=mix(roughness,clamp(rr,0.0,1.0),coverage);
		normal_map=normalize(mix(normal_map,normalize(nn),coverage));
	}
	// Dark warm aggregate from K33 authored ramp (roughness 0.94).
	// The full mapped polygon is a material class, not an as-built texture.
	vec2 asphalt_meter=vec2(world_xz.x,-world_xz.y);
	float asphalt_pixel=max(length(dFdx(asphalt_meter)),length(dFdy(asphalt_meter)));
	if(asphalt_weight>0.001) {
		float broad=tarmac_fbm(asphalt_meter*2.8);
		float fine_visibility=1.0-smoothstep(0.004,0.020,asphalt_pixel);
		float fine=0.5;
		if(fine_visibility>0.001) {
			fine=mix(0.5,tarmac_fine(asphalt_meter*78.0),fine_visibility);
		}
		vec3 asphalt_col=mix(vec3(0.1434982,0.1266091,0.1160292),vec3(0.2299903,0.2029214,0.1859645),broad);
		asphalt_col*=mix(vec3(1.0),mix(vec3(0.70,0.71,0.72),vec3(1.20,1.19,1.17),fine),0.58);
		vec3 asphalt_n=vec3(0.0,0.0,1.0);
		if(fine_visibility>0.01){
			// Same authored 0.44 bump strength and 0.025m source node distance;
			// visual normal only, never displacement or physics.
			float h0=tarmac_fine(asphalt_meter*78.0);
			float hy=tarmac_fine((asphalt_meter+vec2(0.0,0.004))*78.0);
			float hx=tarmac_fine((asphalt_meter+vec2(0.004,0.0))*78.0);
			vec2 slope=(vec2(hx,hy)-h0)*(0.44*0.025/0.004)*fine_visibility*0.30;
			asphalt_n=normalize(vec3(-slope,1.0));
		}
		col=mix(col,asphalt_col,asphalt_weight);
		roughness=mix(roughness,0.94,asphalt_weight);
		normal_map=normalize(mix(normal_map,asphalt_n,asphalt_weight));
	}
	// Weathered narrow paint on existing asphalt; no actual claim about current bay count or access.
	if(parking_paint_weight>0.001 && asphalt_weight>0.001) {
		float paint=parking_paint_weight*asphalt_weight*(1.0-smoothstep(0.25,0.85,asphalt_pixel));
		float wear=mix(0.75,1.0,noise2(asphalt_meter*7.0));
		col=mix(col,vec3(0.48,0.46,0.40),clamp(paint*wear,0.0,1.0));
		roughness=mix(roughness,0.89,paint);
	}
	if(ornamental_bed_enabled) {
		vec2 bed_uv=(world_xz-vec2(-74.5,-26.5))/vec2(35.0,18.0);
		if(all(greaterThanEqual(bed_uv,vec2(0.0))) && all(lessThan(bed_uv,vec2(1.0)))) {
			float bed=texture(swoosh_paving_mask,(vec2(56.0,78.0)+bed_uv*vec2(35.0,18.0))/velocity_atlas_size).r;
			float mottled=noise2(world_xz*vec2(19.0,11.0));
			col=mix(col,mix(vec3(.065,.034,.020),vec3(.17,.095,.055),mottled),bed);
			roughness=mix(roughness,.96,bed);
		}
	}
	ALBEDO=col;ROUGHNESS=roughness;NORMAL_MAP=normal_map*0.5+0.5;NORMAL_MAP_DEPTH=1.0;METALLIC=0.0;
}
