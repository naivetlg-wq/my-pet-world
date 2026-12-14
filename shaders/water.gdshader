shader_type spatial;
// Kaptaki su: hafif dalgalanan, ışığı yansıtan yarı saydam yüzey
render_mode blend_mix, specular_schlick_ggx, cull_disabled;
void fragment() {
	vec2 p = UV * 12.0;
	float w = sin(p.x + TIME * 1.7) * sin(p.y * 1.3 - TIME * 1.3) * 0.5 + 0.5;
	ALBEDO = mix(vec3(0.42, 0.68, 0.9), vec3(0.75, 0.9, 1.0), w * 0.35);
	ALPHA = 0.72;
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	NORMAL_MAP = normalize(vec3(sin(p.x * 1.3 + TIME * 2.0) * 0.12 + 0.5, cos(p.y * 1.1 - TIME * 1.6) * 0.12 + 0.5, 1.0));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.55, 0.75, 0.95) * rim * 0.4;
}
