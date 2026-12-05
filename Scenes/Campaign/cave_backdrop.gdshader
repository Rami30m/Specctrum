shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_position;
uniform bool deep_cavern = false;

float hash(float cell) {
	return fract(sin(cell * 91.345 + 32.17) * 19482.26);
}

// Linear segments give the rock silhouettes sharp, irregular planes.
float ridge(float x, float period) {
	float cell = floor(x / period);
	return mix(hash(cell), hash(cell + 1.0), fract(x / period));
}

vec3 pillars(vec2 p, float period, vec3 air, vec3 stone) {
	float cell = floor(p.x / period);
	float offset = (hash(cell + 14.0) - 0.5) * period * 0.24;
	float x = mod(p.x, period) - period * 0.5 - offset;
	float y = p.y + hash(cell - 7.0) * 71.0;
	float neck = 34.0 + hash(cell + 5.0) * 25.0;
	float capital = 206.0 + hash(cell + 19.0) * 45.0;
	float foot = 660.0 + hash(cell) * 65.0;
	float vault = clamp((capital - y) * 0.006, 0.0, 1.0);
	float width = neck + 96.0 * vault * vault
		+ clamp((y - foot) * 0.5, 0.0, 28.0);
	// Stepped collars interrupt the long vertical flutes.
	width += 9.0 * (1.0 - step(5.0, abs(y - capital - 8.0)));
	width += 6.0 * (1.0 - step(4.0, abs(y - foot + 8.0)));
	width += ridge(y + cell * 23.0, 15.0) * 3.5;
	float silhouette = 1.0 - smoothstep(width - 0.8, width + 0.8, abs(x));
	float face = clamp(0.58 - x / (2.0 * neck), 0.0, 1.0);
	float flute = smoothstep(0.16, 0.42, fract((x + neck * 1.3) / 13.0));
	float light = (0.10 + flute * 0.12) * face;
	light += 0.055 * (1.0 - step(3.0, abs(y - capital - 4.0)));
	return mix(air, mix(stone, air, light), silhouette);
}

void fragment() {
	vec2 screen = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) * 960.0;
	vec2 far = screen + camera_position * 0.065;
	vec2 middle = screen + camera_position * 0.15;
	vec3 high_air = deep_cavern ? vec3(0.078,0.082,0.138) : vec3(0.062,0.115,0.137);
	vec3 mist = deep_cavern ? vec3(0.199,0.172,0.255) : vec3(0.165,0.268,0.282);
	float haze = clamp(1.0 - abs(screen.y - 560.0) / 675.0, 0.0, 1.0);
	float shaft = pow(ridge(far.x + far.y * 0.33, 110.0), 4.0) * 0.28;
	vec3 sky = mix(high_air, mist, haze * (0.73 + shaft));
	vec3 far_stone = mix(high_air, mist, 0.31);
	sky = pillars(far + vec2(210.0, -12.0), 265.0, sky, far_stone);

	float ceiling = 65.0 + 75.0 * ridge(middle.x, 118.0) + 32.0 * ridge(middle.x, 19.0);
	float ceiling_mask = 1.0 - smoothstep(ceiling - 1.0, ceiling + 1.0, middle.y);
	sky = mix(sky, far_stone, ceiling_mask);
	vec3 rock = mix(high_air, mist, 0.10);
	sky = pillars(middle + vec2(-107.0, 0.0), 480.0, sky, rock);

	float floor_far = 695.0 + 102.0 * ridge(far.x, 175.0) + 55.0 * ridge(far.x, 41.0);
	sky = mix(sky, mix(high_air, mist, 0.26), smoothstep(floor_far, floor_far + 1.0, far.y));
	float floor_near = 777.0 + 110.0 * ridge(middle.x + 42.0, 94.0) + 30.0 * ridge(middle.x, 25.0);
	sky = mix(sky, rock * 0.76, smoothstep(floor_near, floor_near + 1.0, middle.y));
	float vault_edge = 25.0 + 68.0 * ridge(middle.x + 63.0, 145.0) + 21.0 * ridge(middle.x, 25.0);
	sky = mix(sky, rock * 0.78, 1.0 - smoothstep(vault_edge, vault_edge + 1.0, middle.y));

	float vignette = 1.0 - 0.25 * dot(UV - 0.5, UV - 0.5);
	COLOR = vec4(sky * vignette, 1.0);
}
