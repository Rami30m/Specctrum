shader_type canvas_item;
render_mode unshaded;

// A little aerial haze separates the painted islands from the playable masonry.
uniform vec4 haze : source_color = vec4(0.40, 0.34, 0.48, 1.0);
instance uniform float haze_amount : hint_range(0.0, 1.0) = 0.12;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, haze.rgb, haze_amount);
}
