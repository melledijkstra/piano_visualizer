shader_type canvas_item;

uniform vec2 node_size = vec2(32.0, 120.0);
uniform vec4 base_color : source_color = vec4(0.14, 0.74, 0.98, 1.0);
uniform vec4 tip_color : source_color = vec4(0.75, 0.96, 1.0, 1.0);
uniform float corner_radius : hint_range(0.0, 16.0) = 6.0;
uniform float glow_strength : hint_range(0.5, 2.5) = 1.25;
uniform float opacity : hint_range(0.2, 1.0) = 0.90;

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void fragment() {
	vec2 safe_size = max(node_size, vec2(4.0, 4.0));
	vec2 pixel_pos = (UV - 0.5) * safe_size;
	vec2 half_size = safe_size * 0.5;
	float r = min(corner_radius, min(half_size.x, half_size.y) * 0.85);

	// Anti-aliased rounded rectangle mask
	float dist = sd_rounded_box(pixel_pos, half_size - vec2(0.5), r);
	float alpha_mask = smoothstep(0.6, -0.7, dist);
	if (alpha_mask <= 0.001) {
		discard;
	}

	// Translucent vertical glass body gradient (deeper at top, luminous toward leading bottom edge)
	float vertical_t = smoothstep(0.0, 1.0, UV.y);
	vec3 body_color = mix(base_color.rgb * 0.58, base_color.rgb * 1.08, vertical_t);

	// Subtle horizontal Fresnel-like glass thickness (slightly brighter near side edges)
	float edge_x = abs(UV.x - 0.5) * 2.0;
	float side_refraction = smoothstep(0.35, 1.0, edge_x) * 0.22;
	body_color += base_color.rgb * side_refraction;

	// Soft vertical specular glass reflection along the left-center face
	float sheen_x = exp(-pow((UV.x - 0.28) / 0.14, 2.0));
	float sheen_y = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float glass_sheen = sheen_x * (0.28 + 0.12 * sheen_y);

	// Crisp frosted-glass inner rim highlight for separation between adjacent chord notes
	float inner_rim = smoothstep(-2.4, -0.35, dist) * alpha_mask;

	// Bright leading-edge glow concentrated near the bottom contact face (pixel-bounded)
	float dist_from_bottom_px = (1.0 - UV.y) * safe_size.y;
	float tip_band_px = clamp(safe_size.y * 0.22, 8.0, 26.0);
	float tip_glow = exp(-pow(dist_from_bottom_px / tip_band_px, 1.6));

	vec3 final_rgb = body_color;
	final_rgb = mix(final_rgb, tip_color.rgb, tip_glow * 0.72);
	final_rgb += tip_color.rgb * glass_sheen * 0.45;
	final_rgb += tip_color.rgb * inner_rim * 0.55;

	// Apply subtle HDR boost on the rim & leading edge for WorldEnvironment bloom
	float hdr_boost = mix(1.0, glow_strength, clamp(tip_glow * 0.85 + inner_rim * 0.45, 0.0, 1.0));
	final_rgb *= hdr_boost;

	// Slightly more translucent at the top tail, solid & bright at the bottom leading edge
	float body_alpha = mix(opacity * 0.80, min(opacity * 1.05, 1.0), clamp(vertical_t * 0.65 + tip_glow * 0.5 + inner_rim * 0.35, 0.0, 1.0));

	COLOR = vec4(final_rgb, alpha_mask * body_alpha * base_color.a);
}

