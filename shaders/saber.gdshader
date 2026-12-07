shader_type canvas_item;
render_mode blend_add;

uniform vec4 base_color : source_color = vec4(0.45, 0.88, 1.0, 1.0);
uniform float intensity = 1.0;
// Controls how quickly it fades out vertically (higher = faster)
uniform float falloff_exp = 2.4;

void fragment() {
	// Vertical gradient: 1.0 at bottom (UV.y = 1), 0.0 at top (UV.y = 0)
	float vertical_fade = pow(UV.y, falloff_exp);

	// Soft bell-curve horizontal fade so the impact aura has no hard vertical edges
	float dist_from_center = abs(UV.x - 0.5) * 2.0;
	float horizontal_fade = smoothstep(1.0, 0.0, dist_from_center);
	horizontal_fade *= horizontal_fade;

	float alpha = vertical_fade * horizontal_fade * intensity;

	COLOR = vec4(base_color.rgb * alpha, base_color.a * clamp(alpha, 0.0, 1.0));
}

