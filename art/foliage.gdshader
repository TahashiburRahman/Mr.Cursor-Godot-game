shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float wind_strength : hint_range(0.0, 0.3) = 0.075;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.4 + world.x * 0.65 + world.z * 0.39);
	float gust = sin(TIME * 0.41 + world.z * 0.12);
	VERTEX.x += (sway + gust * 0.5) * UV.y * UV.y * wind_strength;
	VERTEX.z += gust * UV.y * UV.y * wind_strength * 0.5;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.98;
	SPECULAR = 0.12;
}
