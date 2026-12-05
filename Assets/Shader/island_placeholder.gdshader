shader_type canvas_item;

uniform vec4 stone : source_color = vec4(0.22, 0.31, 0.33, 1.0);
uniform vec4 shadow : source_color = vec4(0.11, 0.19, 0.23, 1.0);
uniform vec4 seam : source_color = vec4(0.32, 0.40, 0.41, 1.0);
uniform vec4 sunlit_edge : source_color = vec4(0.77, 0.73, 0.53, 1.0);

varying vec2 world_position;
varying vec4 tint;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

// In the dual-grid source atlas the rose quarters are solid and white is air.
// Ignore the one-pixel purple frame around each of its 64-pixel tiles.
vec2 mask_uv(vec2 texel_size, vec2 tile_origin, vec2 within_tile) {
	return (tile_origin + clamp(within_tile, vec2(1.5), vec2(62.5))) * texel_size;
}

void fragment() {
	vec2 atlas_pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 tile_origin = floor(atlas_pixel / 64.0) * 64.0;
	vec2 tile_pixel = atlas_pixel - tile_origin;
	if (texture(TEXTURE, mask_uv(TEXTURE_PIXEL_SIZE, tile_origin, tile_pixel)).g > 0.65) {
		discard;
	}

	vec2 p = floor(world_position / 2.0) * 2.0;
	float bedding = p.y + 0.16 * p.x + 16.0 * sin(p.x / 91.0) + 7.0 * sin(p.x / 43.0);
	float band = floor(bedding / 33.0);
	float depth = clamp((p.y + 300.0) / 2100.0, 0.0, 1.0);
	float tone = 0.42 + 0.33 * sin(band * 2.71) - depth * 0.27;
	vec3 color = mix(shadow.rgb, stone.rgb, tone);
	float exposure = sin(p.x / 110.0 + 2.0 * band) + 0.4 * sin(p.x / 29.0);
	if (mod(bedding, 33.0) < 2.6 && exposure > 0.42) {
		color = mix(color, seam.rgb, 0.62);
	}

	float upper_face = step(0.65, texture(TEXTURE, mask_uv(TEXTURE_PIXEL_SIZE, tile_origin, tile_pixel - vec2(0.0, 8.0))).g);
	float upper_rim = step(0.65, texture(TEXTURE, mask_uv(TEXTURE_PIXEL_SIZE, tile_origin, tile_pixel - vec2(0.0, 2.0))).g);
	float left_face = step(0.65, texture(TEXTURE, mask_uv(TEXTURE_PIXEL_SIZE, tile_origin, tile_pixel - vec2(4.0, 0.0))).g);
	color = mix(color, seam.rgb, max(upper_face * 0.8, left_face * 0.5));
	color = mix(color, sunlit_edge.rgb, upper_rim);
	COLOR = vec4(color, 1.0) * tint;
}
