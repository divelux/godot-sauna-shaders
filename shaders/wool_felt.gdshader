// Wool Felt: a procedural texture of pressed wool felt.
// Godot 4 canvas_item shader. Put it on a ColorRect, Panel, Sprite2D or
// TextureRect. No textures are needed; everything is generated from noise.
//
// How it works
//   1. Mottling: low-frequency FBM noise gives the uneven, cloudy density of
//      hand-felted wool.
//   2. Fibres: several layers of stretched value noise, each rotated to a
//      random angle, are turned into thin ridges. Overlapping layers look like
//      short fibres matted together in every direction.
//   3. Pills: sparse round bumps for the small balls of fibre on worn felt.
//   4. The result is treated as a height map; a normal from finite differences
//      gives soft lighting from `light_direction`, so the surface looks fuzzy.
//
// MIT License, (c) 2026 DIVELUX Inc. https://github.com/divelux/godot-sauna-shaders
shader_type canvas_item;
render_mode unshaded;

group_uniforms Colour;
// Main felt colour.
uniform vec4 base_color : source_color = vec4(0.56, 0.55, 0.53, 1.0);
// Colour of lighter fibres on top.
uniform vec4 fiber_color : source_color = vec4(0.80, 0.79, 0.76, 1.0);
// Colour of the darker, denser patches.
uniform vec4 shadow_color : source_color = vec4(0.33, 0.32, 0.31, 1.0);
// How strongly the mottled density shows.
uniform float mottling : hint_range(0.0, 1.0, 0.01) = 0.7;

group_uniforms Fibres;
// Overall texture scale (higher = finer felt).
uniform float scale : hint_range(1.0, 60.0, 0.5) = 22.0;
// How long the fibres are compared to their width.
uniform float fiber_length : hint_range(1.0, 12.0, 0.1) = 5.0;
// Thickness of each fibre ridge (lower = finer hair).
uniform float fiber_thickness : hint_range(0.01, 0.5, 0.005) = 0.08;
// How many fibres show on top.
uniform float fiber_amount : hint_range(0.0, 1.0, 0.01) = 0.6;
// Number of fibre layers (more = denser, slower).
uniform int fiber_layers : hint_range(1, 8) = 6;

group_uniforms Surface;
// Amount of pills (small fibre balls).
uniform float pilling : hint_range(0.0, 1.0, 0.01) = 0.1;
// Pill size in texture cells.
uniform float pill_size : hint_range(0.05, 0.5, 0.01) = 0.22;
// Strength of the fake relief lighting.
uniform float relief : hint_range(0.0, 3.0, 0.01) = 1.2;
// Light direction for the relief (x, y on screen, z towards the viewer).
uniform vec3 light_direction = vec3(-0.5, -0.6, 0.8);
// Use the CanvasItem texture as a mask (e.g. a hat silhouette): alpha is kept.
uniform bool use_texture_alpha = false;
// Width / height of the node, so fibres are not stretched on wide rects.
uniform float aspect_ratio = 1.0;
// Change to get a different piece of felt with the same settings.
uniform float seed = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	const mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * value_noise(p);
		p = rot * p * 2.07 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return s / 0.9375;
}

// Sum of rotated, stretched ridges: the matted fibres.
float fibers(vec2 p) {
	float acc = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= fiber_layers) {
			break;
		}
		float fi = float(i) + seed * 1.37;
		float ang = hash12(vec2(fi, 4.2)) * 3.14159265;
		vec2 dir = vec2(cos(ang), sin(ang));
		// Rotate into the fibre direction and stretch along it.
		vec2 r = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x)));
		r.x /= fiber_length;
		r *= 1.0 + 0.35 * float(i);
		r += hash22(vec2(fi, 1.7)) * 50.0;
		float v = value_noise(r * 3.0);
		// A ridge where the noise crosses 0.5: thin lines that start and stop.
		float ridge = 1.0 - smoothstep(0.0, fiber_thickness, abs(v - 0.5));
		// Break each fibre into short segments.
		ridge *= smoothstep(0.35, 0.65, value_noise(r * vec2(0.7, 1.4) + 11.0));
		acc = max(acc, ridge * (1.0 - 0.06 * float(i)));
	}
	return acc;
}

// Small round bumps scattered on a grid with random offsets.
float pills(vec2 p) {
	vec2 cell = floor(p * 0.5);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 h = hash22(c + seed);
			if (h.x > pilling) {
				continue;
			}
			vec2 centre = (c + h) * 2.0;
			float d = length(p - centre) / (pill_size * (0.6 + h.y * 0.8) * 2.0);
			best = max(best, 1.0 - smoothstep(0.6, 1.0, d));
		}
	}
	return best;
}

float felt_height(vec2 p, out float mott, out float fib, out float pil) {
	mott = fbm(p * 0.18 + seed * 3.1);
	fib = fibers(p) * fiber_amount;
	pil = pills(p);
	float fuzz = (value_noise(p * 6.0) + value_noise(p * 13.0)) * 0.1;
	return mott * 0.6 * mottling + fib * 0.35 + pil * 0.5 + fuzz;
}

void fragment() {
	vec2 p = UV * scale;
	p.x *= aspect_ratio; // keep fibres round on non-square rects

	float mott;
	float fib;
	float pil;
	float h = felt_height(p, mott, fib, pil);
	float e = 0.02;
	float m2;
	float f2;
	float p2;
	float hx = felt_height(p + vec2(e, 0.0), m2, f2, p2);
	float hy = felt_height(p + vec2(0.0, e), m2, f2, p2);
	vec3 n = normalize(vec3((h - hx) / e * 0.02 * relief, (h - hy) / e * 0.02 * relief, 1.0));
	float light = clamp(dot(n, normalize(light_direction)), 0.0, 1.0);

	vec3 col = mix(shadow_color.rgb, base_color.rgb, smoothstep(0.2, 0.8, mix(0.5, mott, mottling)));
	col = mix(col, fiber_color.rgb, fib * 0.35);
	col = mix(col, fiber_color.rgb * 0.9, pil * 0.2);
	col *= mix(1.0, 0.55 + 0.6 * light, clamp(relief, 0.0, 1.0));
	// Fine fuzz on top so the surface never looks flat.
	col *= 0.92 + 0.16 * value_noise(p * 25.0);

	float a = use_texture_alpha ? texture(TEXTURE, UV).a : 1.0;
	COLOR = vec4(col, a);
}
