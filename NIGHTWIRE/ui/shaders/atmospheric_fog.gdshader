shader_type canvas_item;

uniform vec4 fog_color : source_color = vec4(0.56, 0.65, 0.70, 1.0);
uniform float fog_intensity : hint_range(0.0, 1.0) = 0.24;
uniform float loop_duration : hint_range(10.0, 120.0) = 48.0;

const float TWO_PI = 6.28318530718;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float tile_noise(vec2 p, vec2 period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);

	vec2 i00 = mod(mod(i, period) + period, period);
	vec2 i10 = mod(mod(i + vec2(1.0, 0.0), period) + period, period);
	vec2 i01 = mod(mod(i + vec2(0.0, 1.0), period) + period, period);
	vec2 i11 = mod(mod(i + vec2(1.0, 1.0), period) + period, period);

	float a = hash21(i00);
	float b = hash21(i10);
	float c = hash21(i01);
	float d = hash21(i11);

	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm3(vec2 uv, vec2 base_period, vec2 drift) {
	float sum = 0.0;
	float amp = 0.52;
	vec2 p = uv * base_period + drift;
	vec2 per = base_period;

	sum += amp * tile_noise(p, per);
	amp *= 0.5;
	p *= 2.0;
	per *= 2.0;

	sum += amp * tile_noise(p, per);
	amp *= 0.5;
	p *= 2.0;
	per *= 2.0;

	sum += amp * tile_noise(p, per);
	return sum / 0.91;
}

void fragment() {
	float dur = max(loop_duration, 1.0);
	float phase = fract(TIME / dur);
	float angle = phase * TWO_PI;

	// Primary lower ground fog bank (broad, slow horizontal drift)
	vec2 drift1 = vec2(-phase * 4.0, sin(angle) * 0.14);
	float bank = fbm3(UV, vec2(4.0, 7.0), drift1);

	// Secondary parallax fog layer (slightly faster rolling billows)
	vec2 drift2 = vec2(-phase * 12.0, cos(angle) * 0.18);
	float detail = fbm3(UV + vec2(0.37, 0.19), vec2(6.0, 11.0), drift2);

	// Tertiary subtle wisps extending gently toward the middle
	vec2 drift3 = vec2(
		-phase * 8.0 + sin(UV.y * TWO_PI + angle) * 0.14,
		sin(angle + 1.35) * 0.12
	);
	float wisps = fbm3(UV + vec2(0.61, 0.43), vec2(8.0, 14.0), drift3);

	// Vertical density shaping:
	// - Clear above UV.y = 0.32 so upper branding & greeting pill remain untouched
	// - Subtle wisps in mid-frame (0.32..0.60)
	// - Soft volumetric concentration in lower portion (0.50..0.88)
	// - Softly feathered at very bottom edge so bottom credits & loading text stay crisp
	float lower_mask = smoothstep(0.46, 0.72, UV.y);
	float bottom_feather = 1.0 - smoothstep(0.84, 0.97, UV.y) * 0.80;
	float wisp_mask = smoothstep(0.32, 0.56, UV.y) * (1.0 - smoothstep(0.58, 0.78, UV.y));

	float low_density = smoothstep(0.33, 0.80, bank * 0.58 + detail * 0.42);
	float wisp_density = smoothstep(0.46, 0.86, wisps) * 0.48;

	float alpha = (low_density * lower_mask * bottom_feather + wisp_density * wisp_mask) * fog_intensity;
	alpha = clamp(alpha, 0.0, 0.28);

	vec3 tinted = mix(fog_color.rgb * 0.82, fog_color.rgb * 1.06, clamp(detail, 0.0, 1.0));
	COLOR = vec4(tinted, alpha * fog_color.a);
}
