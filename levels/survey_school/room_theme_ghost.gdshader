shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float blend_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 detail_tint : source_color = vec4(1.0);
instance uniform float layer_opacity : hint_range(0.0, 1.0) = 1.0;
varying vec4 room_point;

void vertex() {
	room_point = CUSTOM0;
}

void fragment() {
	vec4 p = room_point;
	float grain = 0.5 + 0.5 * sin(dot(p, vec4(1.73, 2.11, 2.53, 1.19)) +
		0.8 * sin(dot(p, vec4(0.61, 1.37, 0.89, 2.07))));

	// Layered, domain-warped 4D waves make broad patches without hard cell edges.
	vec4 warped = p + vec4(
		sin(dot(p, vec4(0.37, 0.73, 0.21, 0.61))),
		sin(dot(p, vec4(0.83, 0.29, 0.67, 0.43))),
		sin(dot(p, vec4(0.19, 0.59, 0.91, 0.31))),
		sin(dot(p, vec4(0.53, 0.17, 0.41, 0.97)))) * 1.25;
	float patch_a = sin(dot(warped, vec4(1.13, 1.71, 0.89, 1.37)) + 1.45 * sin(dot(warped, vec4(0.47, 1.93, 1.21, 0.73))));
	float patch_b = sin(dot(warped, vec4(2.17, 0.67, 1.39, 1.81)) + 1.15 * sin(dot(warped, vec4(1.57, 0.91, 2.31, 0.53))));
	float patch_noise = clamp(0.5 + 0.29 * patch_a + 0.21 * patch_b, 0.0, 1.0);
	float rust = smoothstep(0.48, 0.76, patch_noise);
	float mold = 1.0 - smoothstep(0.25, 0.50, patch_noise);
	float patch_lift = smoothstep(0.31, 0.69, patch_noise);
	float vine_noise = 0.5 + 0.5 * sin(dot(warped, vec4(0.91, 1.47, 0.63, 1.19)) + sin(dot(warped, vec4(1.83, 0.57, 1.31, 0.79))));
	float vine = smoothstep(0.65, 0.84, vine_noise);
	vec3 abandoned = mix(vec3(0.16, 0.12, 0.085), vec3(0.48, 0.23, 0.095), rust * 0.9);
	abandoned = mix(abandoned, vec3(0.10, 0.19, 0.105), mold * 0.62);
	float fine_a = sin(dot(p, vec4(17.1, 23.7, 11.3, 19.9)) + sin(dot(p, vec4(9.2, 13.4, 21.6, 7.8))));
	float fine_b = sin(dot(p, vec4(31.7, 14.9, 27.3, 12.1)) + sin(dot(p, vec4(18.6, 8.1, 12.7, 25.4))));
	float detail_footprint = max(fwidth(dot(p, vec4(17.1, 23.7, 11.3, 19.9))), fwidth(dot(p, vec4(31.7, 14.9, 27.3, 12.1))));
	float detail_fade = 1.0 - smoothstep(0.12, 0.55, detail_footprint);
		abandoned = mix(abandoned, vec3(0.12, 0.28, 0.12), vine * 0.48);

	// New ship: precise panel seams and restrained cyan service lighting.
	vec2 panel_uv = vec2(dot(p, vec4(1.0, 0.22, 0.0, 0.41)),
		dot(p, vec4(0.0, 0.15, 1.0, 0.53))) * 0.58;
	vec2 panel_edge = abs(fract(panel_uv) - 0.5);
	float seam = 1.0 - smoothstep(0.018, 0.045, min(panel_edge.x, panel_edge.y));
	float light_band = 1.0 - smoothstep(0.035, 0.075, abs(fract(panel_uv.y * 0.27 + 0.13) - 0.5));
	vec3 modern = mix(vec3(0.065, 0.16, 0.23), vec3(0.13, 0.27, 0.34), grain * 0.35);
	modern = mix(modern, vec3(0.025, 0.075, 0.11), seam * 0.72);
	float brush = (0.5 + 0.5 * sin(panel_uv.x * 74.0 + 0.35 * sin(panel_uv.y * 9.0))) * detail_fade;
	modern = mix(modern, modern * vec3(0.82, 0.9, 0.94), brush * 0.12);
	modern = mix(modern, vec3(0.27, 0.78, 0.76), light_band * 0.72);
	float abandoned_height = patch_lift * 0.045 + vine * 0.018;
	float modern_height = seam * -0.003 + (fine_a * 0.0007 + fine_b * 0.0004) * detail_fade;

	float t = clamp(blend_amount, 0.0, 1.0);
	ALBEDO = mix(abandoned, modern, t) * detail_tint.rgb;
	METALLIC = mix(0.24, 0.72, t);
	float abandoned_roughness = clamp(0.92 - rust * 0.18 + mold * 0.04 - vine * 0.12, 0.0, 1.0);
	float modern_roughness = clamp(0.32 + grain * 0.08 + seam * 0.16 + brush * 0.04, 0.0, 1.0);
	ROUGHNESS = mix(abandoned_roughness, modern_roughness, t);
	float bump_height = mix(abandoned_height, modern_height, t);
	vec3 base_normal = normalize(NORMAL);
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, base_normal);
	vec3 r2 = cross(base_normal, dpdx);
	float determinant = dot(dpdx, r1);
	if (abs(determinant) > 0.000001) {
		vec3 height_gradient = sign(determinant) * (dFdx(bump_height) * r1 + dFdy(bump_height) * r2);
		NORMAL = normalize(abs(determinant) * base_normal - height_gradient);
	}
	EMISSION = vec3(0.12, 0.48, 0.44) * light_band * t + vec3(0.012, 0.045, 0.012) * vine * (1.0 - t);
	ALPHA = layer_opacity;
}
