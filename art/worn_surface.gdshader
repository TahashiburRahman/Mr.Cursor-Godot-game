shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Original world-space finish, shared across static architecture.
// No textures or external assets required; Compatibility renderer friendly.
uniform vec4 tint : source_color = vec4(0.36, 0.37, 0.36, 1.0);
uniform float wear_strength : hint_range(0.0, 1.0) = 0.5;
uniform float grain_scale : hint_range(1.0, 64.0) = 22.0;
varying vec3 world_pos;
varying vec3 world_normal;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x),
			mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x),
			mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float broad = noise3(world_pos * 0.65);
	float mid = noise3(world_pos * vec3(4.0, 1.7, 4.0));
	float fine = noise3(world_pos * grain_scale);
	float up = max(world_normal.y, 0.0);
	float damp = (1.0 - smoothstep(0.20, 0.56, broad)) * (0.35 + 0.65 * up);
	float stain = smoothstep(0.53, 0.82, broad * 0.72 + mid * 0.28);
	vec3 base = tint.rgb * (1.0 + (mid - 0.5) * 0.22 + (fine - 0.5) * 0.13);
	base = mix(base, base * vec3(0.61, 0.66, 0.62), damp * wear_strength * 0.65);
	base = mix(base, base * vec3(1.18, 0.86, 0.62), stain * wear_strength * 0.65);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(0.82 + (mid - 0.5) * 0.20 - damp * 0.14, 0.55, 0.98);
	SPECULAR = 0.25;
}
