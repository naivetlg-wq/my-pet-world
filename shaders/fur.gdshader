shader_type spatial;
// Gerçek ırk renkleri için tüy/tüy shader'ı.
// Tepe rengi maskeleri: R = açık bölge, G = koyu bölge (sırt / kanat), B = uç bölge (maske, kulak, kuyruk, yanak)
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 main_color : source_color = vec3(0.56, 0.47, 0.36);
uniform vec3 light_color : source_color = vec3(0.86, 0.8, 0.7);
uniform vec3 dark_color : source_color = vec3(0.36, 0.28, 0.2);
uniform vec3 points_color : source_color = vec3(0.2, 0.15, 0.1);
uniform vec3 bar_color : source_color = vec3(0.16, 0.12, 0.09);
uniform float light_amt = 0.85;
uniform float dark_amt = 0.4;
uniform float points_amt = 0.0;
uniform int pattern = 1;       // 0 düz, 1 tekir, 2 benekli, 3 kuş kanadı
uniform float fur_scale = 1.0; // dokunun hayvan boyuna göre ölçeği
uniform float feather = 0.0;   // 1 = kuş tüyü (daha az kıl dokusu, biraz parlak)
instance uniform vec3 part_offset = vec3(0.0);
instance uniform float points_mul = 1.0;

varying vec3 p;
varying vec3 mask;

float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	p = (VERTEX + part_offset) / fur_scale;
	mask = COLOR.rgb;
}

void fragment() {
	float r = smoothstep(0.05, 0.6, mask.r);
	float g = smoothstep(0.05, 0.6, mask.g);
	float b = smoothstep(0.05, 0.6, mask.b) * points_mul;
	vec3 col = main_color;
	// koyu bölge (sırt eyeri / kanat), kenarı tüylü geçişli
	float gn = g * smoothstep(0.25, 0.75, g + (noise(p * 40.0) - 0.5) * 0.5);
	col = mix(col, dark_color, gn * dark_amt);
	if (pattern == 1) {
		float n = noise(p * 22.0);
		float s = sin(p.z * 75.0 + n * 6.0 + sin(p.x * 30.0) * 1.5);
		float stripe = smoothstep(0.3, 0.8, s) * (1.0 - r);
		col = mix(col, bar_color, stripe * 0.75);
	} else if (pattern == 2) {
		float spot = smoothstep(0.62, 0.7, noise(p * 26.0 + vec3(3.1))) * (1.0 - r);
		col = mix(col, bar_color, spot);
	} else if (pattern == 3) {
		// muhabbet kuşu kanadı: dalgalı siyah çizgiler
		float s = sin(p.z * 420.0 + sin(p.x * 300.0) * 1.2);
		col = mix(col, bar_color, smoothstep(0.55, 0.85, s) * g);
	}
	col = mix(col, points_color, b * points_amt);
	col = mix(col, light_color, r * light_amt * (1.0 - b * points_amt));
	// kıl / tüy dokusu
	float fine = noise(p * 260.0) * 0.6 + noise(p * vec3(90.0, 700.0, 90.0)) * 0.4;
	col *= mix(0.86 + fine * 0.26, 0.95 + fine * 0.1, feather);
	ALBEDO = col;
	ROUGHNESS = mix(0.9, 0.55, feather);
	SPECULAR = mix(0.2, 0.4, feather);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = col * rim * 0.3;   // tüylerin kenarda ışığı yakalaması
}
