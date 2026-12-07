shader_type canvas_item;
render_mode blend_add;

void fragment() {
	// Taper ribbon width smoothly from head (UV.y = 0) to tail (UV.y = 1)
	float taper = mix(1.0, 0.1, pow(UV.y, 0.75));
	float dist_from_center = abs(UV.x - 0.5) * 2.0 / max(taper, 0.001);
	float core = smoothstep(1.0, 0.0, dist_from_center);

	// Rounded head + long wispy tail fade
	float head_fade = smoothstep(0.0, 0.07, UV.y);
	float tail_fade = pow(1.0 - UV.y, 1.4);

	float alpha = pow(core, 1.5) * head_fade * tail_fade;
	float hot_spine = pow(core, 4.5) * head_fade * tail_fade * 0.75;

	vec3 color = COLOR.rgb + vec3(1.0, 0.9, 0.55) * hot_spine;
	COLOR = vec4(color, COLOR.a * alpha);
}
