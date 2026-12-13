shader_type spatial;
// Basit ahşap parke zemin
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz * vec2(1.0, 5.0);
	float row = floor(uv.y);
	float off = hash(vec2(row, 1.0)) * 3.0;
	float plank = floor(uv.x / 1.4 + off);
	float id = hash(vec2(plank, row));
	vec3 base = mix(vec3(0.72, 0.5, 0.32), vec3(0.82, 0.6, 0.4), id);
	float grain = sin((uv.x + id * 10.0) * 22.0 + sin(uv.y * 6.0 + id * 5.0) * 1.5) * 0.5 + 0.5;
	base *= 0.92 + grain * 0.08;
	float gy = smoothstep(0.0, 0.03, fract(uv.y)) * smoothstep(0.0, 0.03, 1.0 - fract(uv.y));
	float gx = smoothstep(0.0, 0.01, fract(uv.x / 1.4 + off)) * smoothstep(0.0, 0.01, 1.0 - fract(uv.x / 1.4 + off));
	base *= mix(0.6, 1.0, gy * gx);
	ALBEDO = base;
	ROUGHNESS = 0.55;
}
