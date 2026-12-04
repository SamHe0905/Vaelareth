shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.18;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.22;

void fragment() {
	vec4 src = texture(screen_texture, SCREEN_UV);
	float scan = sin(FRAGCOORD.y * 3.14159265);
	float line_factor = 1.0 - scanline_strength * (0.5 + 0.5 * scan);
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vig = 1.0 - dot(centered, centered) * vignette_strength * 2.4;
	COLOR = vec4(src.rgb * line_factor * clamp(vig, 0.55, 1.0), 1.0);
}
