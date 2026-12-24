shader_type canvas_item;

// Cold open sea, grown from the layered procedural water of Flecky's icy bay.
uniform sampler2D ripple_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 shallow_color : source_color = vec4(0.035, 0.31, 0.40, 1.0);
uniform vec4 deep_color : source_color = vec4(0.015, 0.105, 0.172, 1.0);
uniform vec4 crest_color : source_color = vec4(0.62, 0.91, 0.97, 1.0);
uniform float wave_speed : hint_range(0.0, 3.0) = 0.62;
// The wash pass draws only the water that climbs the rims of the two boards.
// Corners are in layer pixels, clockwise from the far left.
uniform bool wash = false;
uniform vec2 layer_size = vec2(1440.0, 675.0);
uniform vec2 player_corners[4];
uniform vec2 enemy_corners[4];

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float gain = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * gain;
		p = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * 2.03 + 17.3;
		gain *= 0.5;
	}
	return sum;
}

// Wind waves: rounded troughs, narrow crests, bent by a slow drift so that
// neither the rows nor their spacing ever line up into a pattern.
float wave(vec2 p, vec2 direction, float frequency, float speed, float time) {
	float ridge = 0.5 + 0.5 * sin(dot(p, direction) * frequency - time * speed);
	return ridge * ridge;
}

float sea_height(vec2 p, vec2 bend, float time) {
	vec2 q = p + bend;
	float height = wave(q, vec2(0.36, 0.93), 2.6, 1.5, time) * 0.42;
	height += wave(q + bend * 0.6, vec2(-0.29, 0.96), 4.3, 2.1, time) * 0.27;
	height += wave(q - bend * 0.8, vec2(0.71, 0.70), 6.9, 2.8, time) * 0.17;
	height += wave(q + bend.yx, vec2(-0.66, 0.75), 11.3, 3.7, time) * 0.09;
	return height + value_noise(q * 2.7 + vec2(-time * 0.25, time * 0.4)) * 0.20;
}

// Distance to the rim in pixels: positive outside the board, negative on it.
float rim_distance(vec2 point, vec2 a, vec2 b, vec2 c, vec2 d) {
	vec2 corner[5] = { a, b, c, d, a };
	float nearest = 1e6;
	float outside = -1.0;
	for (int i = 0; i < 4; i++) {
		vec2 edge = corner[i + 1] - corner[i];
		vec2 to_point = point - corner[i];
		nearest = min(nearest, length(to_point - edge * clamp(dot(to_point, edge) / dot(edge, edge), 0.0, 1.0)));
		if (edge.x * to_point.y - edge.y * to_point.x < 0.0) {
			outside = 1.0;
		}
	}
	return nearest * outside;
}

void fragment() {
	float time = TIME * wave_speed;
	vec2 aspect_uv = vec2(UV.x * 2.133, UV.y);
	vec2 p = aspect_uv * 7.0;

	vec2 bend = vec2(value_noise(p * 0.42 + time * 0.05), value_noise(p * 0.38 + vec2(41.0, 7.0) - time * 0.04)) * 2.4;
	float height = sea_height(p, bend, time);
	const float STEP = 0.05;
	vec2 slope = vec2(
		sea_height(p + vec2(STEP, 0.0), bend, time) - height,
		sea_height(p + vec2(0.0, STEP), bend, time) - height) / STEP;

	vec2 ripple = texture(ripple_normal, aspect_uv * 1.7 + vec2(-time * 0.026, time * 0.018)).xy * 2.0 - 1.0;
	vec2 ripple_cross = texture(ripple_normal, vec2(-aspect_uv.y, aspect_uv.x) * 2.6 + vec2(time * 0.021, -time * 0.027)).xy * 2.0 - 1.0;
	vec2 fine = ripple + vec2(ripple_cross.y, -ripple_cross.x) * 0.7;
	vec3 normal = normalize(vec3(-slope * 0.42 - fine * 0.40, 1.0));

	// Light passes through thin crests and dies away in the troughs.
	float gusts = fbm(p * 0.33 + vec2(time * 0.07, -time * 0.03));
	float body = smoothstep(0.12, 0.92, height) * 0.72 + gusts * 0.42 - UV.y * 0.26;
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, clamp(body, 0.0, 1.0));
	water += vec3(0.0, 0.085, 0.085) * smoothstep(0.62, 1.05, height);

	// Pale sky on slopes that face away from the viewer, cold sun from the upper left.
	vec3 sun = normalize(vec3(-0.42, -0.62, 0.82));
	water *= 0.80 + 0.34 * max(dot(normal, sun), 0.0);
	water += crest_color.rgb * pow(1.0 - normal.z, 1.6) * 0.20;
	vec3 half_way = normalize(sun + vec3(0.0, 0.0, 1.0));
	float facing = max(dot(normal, half_way), 0.0);
	water += crest_color.rgb * pow(facing, 60.0) * 0.07;
	float glitter = pow(facing, 420.0) * smoothstep(0.50, 0.68, gusts + height * 0.18);
	water += vec3(0.90, 0.98, 1.0) * glitter * 0.24;

	// Foam breaks only on the highest crests and is torn into lace by the wind.
	float lace = 1.0 - abs(fbm(p * vec2(3.0, 4.2) + bend * 2.0 + vec2(time * 0.22, -time * 0.30)) * 2.0 - 0.94);
	float breaking = smoothstep(0.66, 0.98, height + (gusts - 0.47) * 0.75);
	float foam = breaking * smoothstep(0.74, 0.98, lace);
	water = mix(water, crest_color.rgb * 0.86, foam * 0.44);

	float alpha = 1.0;
	if (wash) {
		vec2 point = UV * layer_size;
		bool left = point.x < layer_size.x * 0.5;
		vec2 a = left ? player_corners[0] : enemy_corners[0];
		vec2 b = left ? player_corners[1] : enemy_corners[1];
		vec2 c = left ? player_corners[2] : enemy_corners[2];
		vec2 d = left ? player_corners[3] : enemy_corners[3];
		// The painted border belongs to the board, so the water covers it as well.
		float rim = rim_distance(point, a, b, c, d) - 2.8;

		// The far rim of a tilted board is smaller, and so are the waves on it.
		float far_scale = pow((b.x - a.x) / max(c.x - d.x, 1.0), 2.0);
		float scale = mix(far_scale, 1.0, clamp((point.y - a.y) / max(d.y - a.y, 1.0), 0.0, 1.0));

		// Swells push tongues of water over the rim, each in its own rhythm,
		// and leave the stretches between them almost dry.
		float surge = 0.5 + 0.5 * sin(time * 2.1 + value_noise(p * 0.50 + 9.0) * 11.0);
		float tongue = smoothstep(0.22, 0.78, value_noise(p * 1.15 + vec2(time * 0.16, -time * 0.12)));
		float ragged = value_noise(p * 2.1 + vec2(time * 0.22, -time * 0.18)) * 0.7 + value_noise(p * 5.2 - vec2(time * 0.2, time * 0.27)) * 0.3 - 0.5;
		float reach = max(5.0 + 30.0 * (0.25 + 0.75 * surge) * tongue + 13.0 * ragged, 0.0) * scale;

		float on_board = max(-rim, 0.0);
		float inside = step(rim, 0.0);
		float behind_front = reach - on_board;
		float film = inside * smoothstep(-0.8, 1.6, behind_front);
		float depth = clamp(behind_front / max(reach, 1.0), 0.0, 1.0);

		// The rim sinks into real sea colour; towards its front the water thins to glass.
		float torn = smoothstep(0.34, 0.60, fbm(p * 6.5 + vec2(-time * 0.3, time * 0.25)));
		float front = film * exp(-max(behind_front, 0.0) / ((1.6 + 4.6 * torn) * scale + 0.4));
		float trail = film * smoothstep(0.80, 0.98, lace) * (1.0 - smoothstep(0.35, 0.85, depth));
		float churn = (1.0 - inside) * exp(-max(rim, 0.0) / (5.0 * scale + 0.5)) * torn * (0.25 + 0.75 * surge);
		float shadow = (1.0 - inside) * exp(-max(rim, 0.0) / (10.0 * scale + 1.0)) * 0.30 * (1.0 - smoothstep(3.0, 13.0, reach / scale));

		float froth_amount = clamp(front * (0.26 + 0.74 * torn) * 0.72 + trail * 0.40 + churn * 0.42, 0.0, 0.9);
		float body_amount = max(film * mix(0.10, 1.0, smoothstep(0.0, 0.80, depth)), shadow);
		vec3 shallows = shallow_color.rgb * 1.25 + water * 0.35;
		vec3 wet = mix(deep_color.rgb * 0.40, mix(shallows, water, smoothstep(0.12, 0.62, depth)), inside);
		water = mix(wet, crest_color.rgb * 0.92, froth_amount);
		alpha = max(body_amount, froth_amount);
	}

	COLOR = vec4(water, alpha);
}
