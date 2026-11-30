// Demo-only backdrop: a cedar plank wall and a stove with a pile of stones,
// drawn procedurally so the demo project needs no image files.
// MIT License, (c) 2026 DIVELUX Inc.
shader_type canvas_item;
render_mode unshaded;

uniform float aspect_ratio = 1.777;
uniform vec2 stove_center = vec2(0.5, 0.88);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect_ratio, UV.y);
	// Wall: horizontal planks with grain and dark seams.
	float plank = floor(p.y * 9.0);
	float inplank = fract(p.y * 9.0);
	float grain = value_noise(vec2(p.x * 3.0 + plank * 7.0, p.y * 90.0));
	grain = 0.75 + 0.25 * grain + 0.06 * sin(p.x * 40.0 + grain * 6.0);
	vec3 wood = mix(vec3(0.36, 0.20, 0.11), vec3(0.52, 0.31, 0.17), hash12(vec2(plank, 2.0))) * grain;
	wood *= smoothstep(0.0, 0.05, inplank) * smoothstep(1.0, 0.95, inplank) * 0.35 + 0.65;
	// Vignette, warmer near the stove.
	vec2 sc = vec2(stove_center.x * aspect_ratio, stove_center.y);
	float d = length(p - sc);
	vec3 col = wood * (0.3 + 0.6 * exp(-d * d * 2.5));

	// Stove body.
	vec2 s = p - sc;
	float body = step(abs(s.x), 0.26) * step(0.03, s.y);
	col = mix(col, vec3(0.08, 0.08, 0.09) * (0.8 + 0.4 * value_noise(p * 40.0)), body);

	// Stone pile: jittered circles in a few rows.
	float stone = 0.0;
	vec3 stone_col = vec3(0.0);
	for (int row = 0; row < 3; row++) {
		for (int i = 0; i < 9; i++) {
			float fr = float(row);
			float fi = float(i);
			float w = 0.27 - fr * 0.06;
			vec2 c = vec2(-w + (fi + 0.5) / 9.0 * 2.0 * w, 0.02 - fr * 0.045);
			c += (vec2(hash12(vec2(fi, fr)), hash12(vec2(fr, fi + 9.0))) - 0.5) * 0.02;
			float r = 0.032 + hash12(vec2(fi + 3.0, fr + 1.0)) * 0.012;
			vec2 q = s - c;
			q.x *= 0.85;
			float m = 1.0 - smoothstep(r - 0.003, r, length(q));
			if (m > 0.0) {
				float shade = 0.55 + 0.45 * clamp(-q.y / r * 0.8 - q.x / r * 0.3, -1.0, 1.0);
				vec3 g = mix(vec3(0.22, 0.22, 0.24), vec3(0.47, 0.46, 0.45), hash12(vec2(fi, fr + 5.0)));
				stone_col = mix(stone_col, g * shade * (0.85 + 0.3 * value_noise(q * 120.0)), m);
				stone = max(stone, m);
			}
		}
	}
	col = mix(col, stone_col, stone);
	COLOR = vec4(col, 1.0);
}
