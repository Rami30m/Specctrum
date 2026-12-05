shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_position;

float hash(float x) {
	uint n = uint(int(x));
	n ^= n >> 16u;
	n *= 0x7feb352du;
	n ^= n >> 15u;
	n *= 0x846ca68bu;
	n ^= n >> 16u;
	return float(n & 65535u) / 65535.0;
}

float ridge(float x) {
	return mix(hash(floor(x)), hash(floor(x) + 1.0), fract(x));
}

// A distant table of rock with an eroded, pointed underside.
vec3 island(vec2 p, float spacing, float size, vec3 air, vec3 stone, vec3 grass) {
	float id = floor(p.x / spacing);
	float x = mod(p.x, spacing) - spacing * (0.42 + 0.15 * hash(id + 8.0));
	float width = size * (0.68 + 0.43 * hash(id + 6.0));
	float y = p.y + 31.0 * (hash(id + 32.0) - 0.5);
	float crest = -4.0 * ridge(p.x * 0.075) - 12.0 * ridge(p.x * 0.02);
	float tip = max(max(0.0, 1.0 - abs(x / width + 0.14) * 1.35),
					0.65 - abs(x / width - 0.5) * 1.35);
	float base = 4.0 + size * 0.6 * tip + 8.0 * ridge(p.x * 0.18);
	base *= clamp((1.0 - abs(x / width)) * 4.2, 0.0, 1.0);
	if (abs(x) < width && y >= crest && y <= base) {
		float seam = ridge((p.x + 0.27 * y) * 0.07);
		float facet = step(0.55, seam) * 0.11 + step(0.75, seam) * 0.08;
		float rim = 1.0 - step(crest + 2.0 + 2.0 * ridge(p.x * 0.11), y);
		return mix(mix(stone, grass, facet), grass, rim);
	}
	// Small fragments hanging below the main mass.
	vec2 chip = vec2((x / width - 0.09) * width, y - size * 0.68);
	if (abs(chip.x) + abs(chip.y) * 0.62 < size * 0.042) {
		return stone;
	}
	return air;
}

// Rounded banks with flat, wind-sheared bases. Each octave changes only along x.
float cloud_top(float x, float broad, float tall) {
	float index = floor(x / broad);
	float blend = smoothstep(0.0, 1.0, fract(x / broad));
	float roll = mix(hash(index), hash(index + 1.0), blend);
	float puff = x / (broad * 0.36) + roll * 0.7;
	float arc = 2.0 * fract(puff) - 1.0;
	float size = mix(0.06, 0.22, hash(floor(puff) + 9.0));
	return -tall * (roll + size * sqrt(max(0.0, 1.0 - arc * arc)));
}

void fragment() {
	vec2 span = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) * 540.0;
	vec2 p = floor(UV * span);
	vec2 far = p + floor(camera_position * 0.028);
	vec2 middle = p + floor(camera_position * 0.074);
	float day = clamp((far.y - 16.0) / 425.0, 0.0, 1.0);
	vec3 sky = mix(vec3(0.27, 0.48, 0.58), vec3(0.83, 0.81, 0.70), day);

	vec2 sun = p - vec2(span.x * 0.76, 123.0) + floor(camera_position * 0.012);
	float r = length(sun);
	sky = mix(sky, vec3(0.98, 0.87, 0.66), 0.24 * (1.0 - smoothstep(14.0, 103.0, r)));
	sky = mix(sky, vec3(0.98, 0.91, 0.74), 0.91 * (1.0 - step(20.0, r)));

	// Narrow trails break up the open sky without filling the flight paths.
	vec2 strip = vec2(far.x + TIME * 0.9, far.y);
	float row = floor(strip.y / 67.0);
	float wx = strip.x + hash(row + 76.0) * 270.0;
	float lane = mod(strip.y, 67.0) - 14.0 - hash(row + 8.0) * 29.0 - ridge(wx / 110.0) * 5.0;
	float thin = clamp((ridge(wx / 96.0 + row * 2.1) - 0.60) * 4.8, 0.0, 1.0);
	float vapor = (1.0 - step(1.0 + thin * 2.3, abs(lane))) * thin;
	sky = mix(sky, vec3(0.91, 0.89, 0.80), vapor * 0.4);

	sky = island(vec2(far.x + 193.0, far.y - 269.0), 311.0, 48.0, sky,
			vec3(0.55, 0.66, 0.68), vec3(0.65, 0.72, 0.69));
	float cloud_x = far.x + TIME * 1.6;
	float crest = 395.0 + cloud_top(cloud_x, 107.0, 52.0);
	if (far.y > crest) {
		sky = mix(vec3(0.86, 0.85, 0.75), vec3(0.69, 0.78, 0.77),
				smoothstep(354.0, 415.0, far.y));
	}
	sky = island(vec2(middle.x - 89.0, middle.y - 347.0), 543.0, 95.0, sky,
			vec3(0.41, 0.54, 0.56), vec3(0.53, 0.64, 0.59));

	float close_x = middle.x + TIME * 2.2;
	float clouds = 490.0 + cloud_top(close_x, 146.0, 62.0);
	if (middle.y >= clouds) {
		sky = mix(vec3(0.81, 0.84, 0.79), vec3(0.56, 0.70, 0.73),
				smoothstep(432.0, 523.0, middle.y));
	}
	COLOR = vec4(sky, 1.0);
}
