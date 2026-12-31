shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fascia_atlas : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 fascia_uv;
void vertex() {
	bool north = VERTEX.z < -7.0;
	float xc = north ? -35.584044 : -35.8659;
	float spring = north ? -0.24899937 : -0.28414285;
	float dx = VERTEX.x - xc;
	float dy = max(0.0, VERTEX.y - spring);
	// Exactly 49 equal angular samples and two authored ring radii.
	float a = atan(dy / 1.69, dx / 1.84);
	float inner_r = length(vec2(1.72*cos(a),1.57*sin(a)));
	float outer_r = length(vec2(1.84*cos(a),1.69*sin(a)));
	float q = length(vec2(dx,dy));
	bool outer = abs(q-outer_r)<abs(q-inner_r);
	// Use appropriate ellipse, ensuring both boundaries have matching U.
	float theta = outer ? a : atan(dy/1.57,dx/1.72);
	fascia_uv = vec2(mix(0.002,0.998,theta / PI), ((north ? 256.0 : 0.0) + 32.0 + (outer ? 160.0 : 0.0))/512.0);
}
void fragment() {
	ALBEDO = COLOR.rgb * 1.16 * texture(fascia_atlas, fascia_uv).rgb;
	METALLIC = 0.42;
	ROUGHNESS = 0.53;
}
