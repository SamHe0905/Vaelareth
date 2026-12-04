shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fade_color : source_color = vec4(0.04, 0.05, 0.09, 1.0);
uniform float grid_cols = 20.0;
uniform float grid_rows = 12.0;

void fragment() {
	vec2 cell = floor(vec2(UV.x * grid_cols, UV.y * grid_rows));
	float wave = (cell.x / grid_cols + cell.y / grid_rows) * 0.5;
	float threshold = progress * 1.5 - wave * 0.5;
	float alpha = step(0.001, threshold) * smoothstep(0.0, 0.15, threshold);
	COLOR = vec4(fade_color.rgb, clamp(alpha, 0.0, 1.0));
}
