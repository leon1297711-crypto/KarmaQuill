shader_type canvas_item;
render_mode unshaded;
// Karma & Quill v4.0 — oil-paint post-process (3D scene layer only; UI is drawn on a higher CanvasLayer).
// Kuwahara brush filter + ink edge darkening + palette tint + canvas grain + vignette.
// Original work; do not copy any third-party assets/characters.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;

uniform bool enabled = true;
uniform int brush_taps = 3;        // 1..4 samples per quadrant axis
uniform float brush_px = 1.5;      // sample step, in screen pixels
uniform float brush_strength = 0.9;
uniform float edge_darken = 0.28;
uniform float saturation = 0.82;
uniform float contrast = 1.06;
uniform float palette_mix = 0.18;
uniform vec3 shadow_tint : source_color = vec3(0.114, 0.165, 0.149);      // 墨绿夜 #1d2a26
uniform vec3 highlight_tint : source_color = vec3(0.902, 0.847, 0.722);   // 旧纸 #e6d8b8
uniform float grain = 0.06;
uniform float vignette = 0.42;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Average + variance of one Kuwahara quadrant. Returns rgb = mean, a = luminance variance.
vec4 quadrant(sampler2D tex, vec2 uv, vec2 step_px, vec2 dir, int taps) {
	vec3 sum = vec3(0.0);
	vec3 sum2 = vec3(0.0);
	float n = 0.0;
	for (int j = 0; j < 4; j++) {
		if (j >= taps) {
			break;
		}
		for (int i = 0; i < 4; i++) {
			if (i >= taps) {
				break;
			}
			vec2 off = dir * (vec2(float(i), float(j)) + vec2(0.5)) * step_px;
			vec3 c = texture(tex, clamp(uv + off, vec2(0.001), vec2(0.999))).rgb;
			sum += c;
			sum2 += c * c;
			n += 1.0;
		}
	}
	n = max(n, 1.0);
	vec3 mean = sum / n;
	vec3 var3 = max(sum2 / n - mean * mean, vec3(0.0));
	return vec4(mean, luma(var3));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 orig = texture(screen_tex, uv).rgb;
	if (!enabled) {
		COLOR = vec4(orig, 1.0);
	} else {
		vec2 step_px = SCREEN_PIXEL_SIZE * max(brush_px, 0.5);
		int taps = clamp(brush_taps, 1, 4);
		vec4 q0 = quadrant(screen_tex, uv, step_px, vec2(-1.0, -1.0), taps);
		vec4 q1 = quadrant(screen_tex, uv, step_px, vec2(1.0, -1.0), taps);
		vec4 q2 = quadrant(screen_tex, uv, step_px, vec2(-1.0, 1.0), taps);
		vec4 q3 = quadrant(screen_tex, uv, step_px, vec2(1.0, 1.0), taps);
		vec3 brush = q0.rgb;
		float best_var = q0.a;
		if (q1.a < best_var) {
			brush = q1.rgb;
			best_var = q1.a;
		}
		if (q2.a < best_var) {
			brush = q2.rgb;
			best_var = q2.a;
		}
		if (q3.a < best_var) {
			brush = q3.rgb;
		}

		vec3 col = mix(orig, brush, clamp(brush_strength, 0.0, 1.0));

		// Palette grade: muted saturation + gentle contrast + 墨绿 shadow / 旧纸 highlight tint.
		float l0 = luma(col);
		col = mix(vec3(l0), col, clamp(saturation, 0.0, 1.4));
		col = (col - 0.5) * contrast + 0.5;
		vec3 st = shadow_tint / max(luma(shadow_tint), 0.05);
		vec3 ht = highlight_tint / max(luma(highlight_tint), 0.05);
		vec3 tint = mix(st, ht, smoothstep(0.10, 0.80, luma(col)));
		col *= mix(vec3(1.0), tint, clamp(palette_mix, 0.0, 1.0));

		// Ink edge darkening (luminance gradient of the raw scene).
		vec2 e = SCREEN_PIXEL_SIZE * 1.25;
		float lx = luma(texture(screen_tex, clamp(uv + vec2(e.x, 0.0), vec2(0.001), vec2(0.999))).rgb)
			- luma(texture(screen_tex, clamp(uv - vec2(e.x, 0.0), vec2(0.001), vec2(0.999))).rgb);
		float ly = luma(texture(screen_tex, clamp(uv + vec2(0.0, e.y), vec2(0.001), vec2(0.999))).rgb)
			- luma(texture(screen_tex, clamp(uv - vec2(0.0, e.y), vec2(0.001), vec2(0.999))).rgb);
		float edge = smoothstep(0.035, 0.28, length(vec2(lx, ly)));
		col *= 1.0 - edge * clamp(edge_darken, 0.0, 0.6);

		// Static canvas grain + slight weave, then vignette.
		float g = hash21(FRAGCOORD.xy + vec2(17.0, 31.0)) - 0.5;
		float weave = hash21(floor(FRAGCOORD.xy * vec2(0.5, 1.0)) + vec2(3.0, 7.0)) - 0.5;
		col += (g * 0.75 + weave * 0.25) * clamp(grain, 0.0, 0.2);

		vec2 q = uv - vec2(0.5);
		float v = smoothstep(0.42, 0.92, length(q * vec2(1.12, 1.0)));
		col *= 1.0 - clamp(vignette, 0.0, 0.85) * v;

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
	}
}