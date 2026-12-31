shader_type spatial;
render_mode cull_disabled;
// Visual-only: exact authored inner profile applied to lighting on the existing
// smooth outer skin, without changing vertices, collision, or source GLB.
uniform sampler2D source_profile : filter_nearest, repeat_disable;
void vertex() {
	float t = clamp((-VERTEX.z - 5.0) / 4.0, 0.0, 1.0);
	float xc = mix(-35.8659, -35.584044, t);
	float spring = mix(-0.28414285, -0.24899937, t);
	float angle = atan(max(0.0, (VERTEX.y - spring) / 1.69), (VERTEX.x - xc) / 1.84);
	vec2 sample_uv = vec2((round(angle * 48.0 / PI) + 0.5) / 49.0,
		(round(t * 276.0) + 0.5) / 277.0);
	NORMAL = normalize(textureLod(source_profile, sample_uv, 0.0).rgb * 2.0 - 1.0);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = 0.52;
	ROUGHNESS = 0.48;
}
