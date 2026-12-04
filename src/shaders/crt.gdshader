shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.5) = 1.0;
uniform float curvature : hint_range(0.0, 0.12) = 0.028;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.22;
uniform float grille_strength : hint_range(0.0, 0.35) = 0.10;
uniform float bloom_strength : hint_range(0.0, 0.6) = 0.22;
uniform float chroma_offset : hint_range(0.0, 0.004) = 0.00065;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.20;
uniform float brightness_boost : hint_range(0.8, 1.4) = 1.16;
uniform vec2 virtual_resolution = vec2(480.0, 270.0);

vec2 curve_uv(vec2 uv, float amt) {
	vec2 c = uv * 2.0 - 1.0;
	vec2 off = c.yx / max(0.001, (1.0 / max(0.0001, amt)));
	c = c + c * off * off;
	return c * 0.5 + 0.5;
}

void fragment() {
	float k = clamp(intensity, 0.0, 1.5);
	vec2 uv = (curvature * k > 0.0005) ? curve_uv(SCREEN_UV, curvature * k) : SCREEN_UV;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.015, 0.018, 0.028, 1.0);
	} else {
		// Native high-resolution sampling preserves crisp 1080p/1440p/4K fonts + Nearest pixel art
		float ca = chroma_offset * k;
		float r = texture(screen_texture, clamp(uv + vec2(ca, 0.0), 0.0, 1.0)).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, clamp(uv - vec2(ca, 0.0), 0.0, 1.0)).b;
		vec3 col = vec3(r, g, b);

		// Subtle warm CRT phosphor halation / bloom on bright runes, lanterns & gold UI
		vec2 px = vec2(1.0) / virtual_resolution;
		vec3 glow = (
			texture(screen_texture, clamp(uv + vec2(px.x, 0.0), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(uv - vec2(px.x, 0.0), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(uv + vec2(0.0, px.y), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(uv - vec2(0.0, px.y), 0.0, 1.0)).rgb
		) * 0.25;
		float glow_luma = dot(glow, vec3(0.299, 0.587, 0.114));
		col += glow * smoothstep(0.45, 0.95, glow_luma) * bloom_strength * k;

		// High-res 270p Trinitron horizontal scanlines (4+ real pixels per line at 1080p/1440p)
		float scan_wave = 0.5 + 0.5 * sin(uv.y * virtual_resolution.y * 6.2831853);
		float scan_mask = 1.0 - (scanline_strength * k) * (1.0 - pow(scan_wave, 0.85));

		// Subtle native-pixel RGB phosphor aperture grille
		float triad = mod(floor(FRAGCOORD.x), 3.0);
		vec3 grille = vec3(1.0);
		if (triad < 0.5) {
			grille = vec3(1.04, 0.95, 0.95);
		} else if (triad < 1.5) {
			grille = vec3(0.95, 1.04, 0.95);
		} else {
			grille = vec3(0.95, 0.95, 1.04);
		}
		vec3 grille_mix = mix(vec3(1.0), grille, clamp(grille_strength * 2.4 * k, 0.0, 1.0));

		// Soft rounded CRT bezel corners + gentle vignette + brightness compensation
		vec2 centered = uv - vec2(0.5);
		float vig = 1.0 - dot(centered, centered) * vignette_strength * 2.1 * k;
		vec2 edge = smoothstep(vec2(0.0), vec2(0.010), uv)
			* smoothstep(vec2(0.0), vec2(0.010), vec2(1.0) - uv);
		float corner_mask = clamp(edge.x * edge.y, 0.0, 1.0);

		float boost = mix(1.0, brightness_boost, clamp(k, 0.0, 1.0));
		col = col * scan_mask * grille_mix * clamp(vig, 0.64, 1.0) * boost * corner_mask;
		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
