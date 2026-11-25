shader_type canvas_item;

// 2D adaptation of the layered procedural water used in Flecky's icy bay.
uniform sampler2D ripple_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 shallow_color : source_color = vec4(0.035, 0.31, 0.40, 1.0);
uniform vec4 deep_color : source_color = vec4(0.018, 0.105, 0.18, 1.0);
uniform vec4 crest_color : source_color = vec4(0.62, 0.91, 0.97, 1.0);
uniform float wave_speed : hint_range(0.0, 3.0) = 0.62;

void fragment() {
	vec2 uv = UV;
	vec2 aspect_uv = vec2(uv.x * 2.15, uv.y);
	float time = TIME * wave_speed;

	// Two differently oriented scrolling fields break up obvious repetition.
	vec2 noise_a = texture(ripple_normal, aspect_uv * 2.15 + vec2(-time * 0.026, time * 0.011)).xy * 2.0 - 1.0;
	vec2 rotated_uv = vec2(-aspect_uv.y, aspect_uv.x);
	vec2 noise_b = texture(ripple_normal, rotated_uv * 3.05 + vec2(time * 0.017, -time * 0.022)).xy * 2.0 - 1.0;
	vec2 slope = noise_a + vec2(noise_b.y, -noise_b.x) * 0.68;

	float broad_wave = sin(dot(aspect_uv, normalize(vec2(1.0, 0.28))) * 25.0 - time * 2.1);
	broad_wave += sin(dot(aspect_uv, normalize(vec2(0.67, 0.74))) * 39.0 - time * 2.8) * 0.55;
	broad_wave += sin(dot(aspect_uv, normalize(vec2(-0.42, 1.0))) * 72.0 - time * 3.7) * 0.24;
	broad_wave /= 1.79;

	float depth = smoothstep(0.0, 1.0, uv.y);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, depth * 0.72);
	water += vec3(0.0, 0.045, 0.065) * broad_wave;

	vec3 normal = normalize(vec3(-slope.x * 0.52, -slope.y * 0.34, 1.0));
	vec3 light_direction = normalize(vec3(-0.42, -0.62, 0.82));
	float sparkle = pow(max(dot(normal, light_direction), 0.0), 18.0);
	float crest = smoothstep(0.52, 0.96, broad_wave + slope.x * 0.22);
	float glint_mask = 0.34 + 0.66 * smoothstep(0.08, 0.88, 1.0 - depth);
	water += crest_color.rgb * (sparkle * 0.42 + crest * 0.075) * glint_mask;

	// Sparse long highlights evoke the cold layered waves of Flecky's bay.
	float long_crest = sin(uv.y * 94.0 + noise_a.x * 3.5 - time * 2.0);
	long_crest *= sin(uv.x * 31.0 + noise_b.y * 2.0 + time * 0.7);
	water += crest_color.rgb * smoothstep(0.86, 0.99, long_crest) * 0.11;

	COLOR = vec4(water, 1.0);
}

