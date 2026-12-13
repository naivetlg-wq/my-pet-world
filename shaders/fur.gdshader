shader_type spatial;
// Stilize kedi tüyü: ana renk + açık bölge (göğüs/karın/pati) + desen (tekir, smokin, benekli)
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 main_color : source_color = vec3(0.88, 0.52, 0.22);
uniform vec3 second_color : source_color = vec3(0.98, 0.95, 0.9);
uniform int pattern = 1; // 0 düz, 1 tekir, 2 smokin, 3 benekli
instance uniform vec3 part_offset = vec3(0.0);

varying vec3 p;
varying float mask;

float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	p = VERTEX + part_offset;
	mask = COLOR.r;
}

void fragment() {
	float m = smoothstep(0.08, 0.6, mask);
	vec3 col = main_color;
	float fine = noise(p * 180.0) * 0.5 + noise(p * 420.0) * 0.5; // tüy dokusu
	if (pattern == 1) {
		float n = noise(p * 22.0);
		float s = sin(p.z * 70.0 + n * 5.0 + sin(p.x * 30.0) * 1.2);
		float stripe = smoothstep(0.35, 0.75, s) * (1.0 - m);
		col = mix(col, main_color * 0.55, stripe * 0.85);
	} else if (pattern == 2) {
		m = smoothstep(0.02, 0.3, mask * 1.4 + (noise(p * 14.0) - 0.5) * 0.25);
	} else if (pattern == 3) {
		float n = noise(p * 26.0 + vec3(3.1));
		float spot = smoothstep(0.62, 0.7, n) * (1.0 - m);
		col = mix(col, main_color * 0.45, spot);
	}
	col = mix(col, second_color, m);
	col *= 0.9 + fine * 0.18;
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * rim * 0.22;
}
