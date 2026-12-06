shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

instance uniform float layer_opacity = 1.0;
uniform float blend_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 detail_tint : source_color = vec4(1.0);
instance uniform float prop_surface = 0.0;
instance uniform float prop_detail = 0.0;
instance uniform vec4 detail_origin = vec4(0.0);
varying vec4 room_point;
varying vec3 layout_normal;

void vertex() {
	room_point = CUSTOM0;
	layout_normal = NORMAL;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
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
	// Broad, staggered boards break the old walls into visibly separate planks.
	// Their joints vary by row so the boards do not repeat like a regular grid.
	float plank_axis = p.x;
	if (abs(layout_normal.y) < 0.58) {
		plank_axis = abs(layout_normal.x) > abs(layout_normal.z) ? p.z : p.x;
	}
	float plank_row = floor((p.y + 1.82) * 2.05);
	float plank_u = plank_axis / 1.75 + plank_row * 0.43;
	float plank_joint = 1.0 - smoothstep(0.012, 0.042, min(fract(plank_u), 1.0 - fract(plank_u)));
	float row_joint = 1.0 - smoothstep(0.012, 0.035, min(fract((p.y + 1.82) * 2.05), 1.0 - fract((p.y + 1.82) * 2.05)));
	float board_id = floor(plank_u);
	float board_tone = hash21(vec2(board_id, plank_row));
	float board_grain = 0.5 + 0.5 * sin(plank_axis * (5.0 + board_tone * 3.0) + sin(p.y * 6.0 + board_tone * 5.0) * 1.3 + p.w * 3.0);
	vec3 wood = mix(vec3(0.20, 0.13, 0.085), vec3(0.43, 0.29, 0.17), board_tone);
	wood = mix(wood, wood * vec3(0.72, 0.69, 0.60), board_grain * 0.18);
	wood = mix(wood, vec3(0.11, 0.12, 0.085), plank_joint * 0.92 + row_joint * 0.9);
	wood = mix(wood, vec3(0.30, 0.17, 0.09), rust * 0.42);
	wood = mix(wood, vec3(0.10, 0.19, 0.11), mold * 0.32);
	abandoned = mix(abandoned, wood, 0.82);
	float fine_a = sin(dot(p, vec4(17.1, 23.7, 11.3, 19.9)) + sin(dot(p, vec4(9.2, 13.4, 21.6, 7.8))));
	float fine_b = sin(dot(p, vec4(31.7, 14.9, 27.3, 12.1)) + sin(dot(p, vec4(18.6, 8.1, 12.7, 25.4))));
	float detail_footprint = max(fwidth(dot(p, vec4(17.1, 23.7, 11.3, 19.9))), fwidth(dot(p, vec4(31.7, 14.9, 27.3, 12.1))));
	float detail_fade = 1.0 - smoothstep(0.12, 0.55, detail_footprint);
		abandoned = mix(abandoned, vec3(0.12, 0.28, 0.12), vine * 0.48);

	// New ship: precise panel seams and restrained cyan service lighting.
	vec2 panel_uv = vec2(p.x + p.w, abs(layout_normal.y) > 0.6 ? p.z : p.y) * 0.65;
	vec2 panel_edge = abs(fract(panel_uv) - 0.5);
	float seam = 1.0 - smoothstep(0.035, 0.085, min(panel_edge.x, panel_edge.y));
	float light_band = 1.0 - smoothstep(0.035, 0.075, abs(fract(panel_uv.y * 0.27 + 0.13) - 0.5));
	vec3 modern = vec3(0.13, 0.24, 0.31);
	modern = mix(modern, vec3(0.025, 0.075, 0.11), seam * 0.72);
	float brush = (0.5 + 0.5 * sin(panel_uv.x * 74.0 + 0.35 * sin(panel_uv.y * 9.0))) * detail_fade;
	modern = mix(modern, modern * vec3(0.82, 0.9, 0.94), brush * 0.12);
	modern = mix(modern, vec3(0.27, 0.78, 0.76), light_band * 0.72);
	// Both eras share the same ship panel layout; abandonment adds corrosion and growth.
	vec3 aged_hull = mix(vec3(0.19, 0.23, 0.20), vec3(0.34, 0.18, 0.085), rust * 0.85);
	aged_hull = mix(aged_hull, vec3(0.075, 0.14, 0.075), mold * 0.65);
	aged_hull = mix(aged_hull, vec3(0.025, 0.045, 0.035), seam * 0.80);
	abandoned = mix(abandoned, aged_hull, 0.85);
	float abandoned_height = patch_lift * 0.075 + vine * 0.035 - seam * 0.015;
	float modern_height = seam * -0.008;

	float t = clamp(blend_amount, 0.0, 1.0);
	if (prop_surface > 0.5) {
		// Props use a clean material branch; the room's plank/panel pattern never
		// leaks onto consoles, crates, or loose equipment.
		float object_variation = mix(0.94 + 0.08 * hash21(floor(p.xz * 3.0 + p.yw * 2.0)), 1.0, t);
		vec3 object_color = detail_tint.rgb * object_variation;
		vec2 screen_uv = vec2(p.x + p.w - detail_origin.x - detail_origin.w, p.y - detail_origin.y) / vec2(1.36, 0.80) + 0.5;
		float screen_time = TIME * t;
		float screen_face = smoothstep(0.22, 0.78, abs(layout_normal.z));
		if (prop_detail > 0.5 && prop_detail < 1.5) {
			float map_grid = 1.0 - smoothstep(0.012, 0.035, min(abs(fract(screen_uv.x * 5.0) - 0.5), abs(fract(screen_uv.y * 3.0) - 0.5)));
			float route_y = 0.23 + screen_uv.x * 0.50 + 0.07 * sin(screen_uv.x * 15.0);
			float route = 1.0 - smoothstep(0.018, 0.045, abs(screen_uv.y - route_y));
			float node_a = 1.0 - smoothstep(0.035, 0.07, length((screen_uv - vec2(0.18, 0.29)) * vec2(1.0, 1.7)));
			float node_b = 1.0 - smoothstep(0.035, 0.07, length((screen_uv - vec2(0.79, 0.72)) * vec2(1.0, 1.7)));
			float traveler_x = fract(screen_time*0.08);
			float traveler_y = 0.23 + traveler_x*0.50 + 0.07*sin(traveler_x*15.0);
			float traveler = 1.0-smoothstep(0.018,0.05,length((screen_uv-vec2(traveler_x,traveler_y))*vec2(1.0,1.7)));
			vec3 map_color = mix(vec3(0.035, 0.095, 0.13), vec3(0.10, 0.21, 0.25), map_grid * 0.75);
			map_color = mix(map_color, vec3(0.25, 0.86, 0.69), route);
			map_color = mix(map_color, vec3(1.0, 0.69, 0.28), max(node_a, node_b));
			map_color = mix(map_color, vec3(0.65,1.0,0.88), traveler*t);
			object_color = mix(object_color, map_color, screen_face);
		} else if (prop_detail > 1.5 && prop_detail < 2.5) {
			float button_cell = length((fract(screen_uv * vec2(4.0, 2.6)) - 0.5) * vec2(1.0, 1.5));
			float buttons = 1.0 - smoothstep(0.12, 0.22, button_cell);
			float status = 1.0 - smoothstep(0.02, 0.07, abs(fract(screen_uv.x * 6.0) - 0.5));
			vec3 panel_color = mix(vec3(0.035, 0.075, 0.095), vec3(0.11, 0.24, 0.27), status * 0.7);
			panel_color = mix(panel_color, vec3(0.91, 0.64, 0.28), buttons * 0.85);
			float sweep = exp(-80.0*pow(fract(screen_uv.y-screen_time*0.12)-0.5,2.0));
			float graph = 1.0-smoothstep(0.012,0.035,abs(fract(screen_uv.y*2.0)-0.5-0.20*sin(screen_uv.x*21.0-screen_time*2.0)));
			panel_color += vec3(0.08,0.32,0.27)*sweep*t + vec3(0.18,0.65,0.46)*graph*t;
			object_color = mix(object_color, panel_color, screen_face);
		}
		object_color = mix(object_color * vec3(0.48, 0.42, 0.29) + vec3(0.055, 0.06, 0.025) * mold, object_color, t);
		ALBEDO = object_color;
		METALLIC = mix(0.12, 0.68, t);
		ROUGHNESS = mix(0.78, 0.34, t);
		EMISSION = object_color * (0.16 * step(0.38, detail_tint.g - detail_tint.r) * t);
		if (prop_detail > 0.5) {
			EMISSION += object_color * screen_face * 0.22 * t;
		}
	} else {
		ALBEDO = mix(abandoned, modern, t);
		METALLIC = mix(0.24, 0.72, t);
		float abandoned_roughness = clamp(0.92 - rust * 0.18 + mold * 0.04 - vine * 0.12, 0.0, 1.0);
		float modern_roughness = clamp(0.38 + seam * 0.16 + brush * 0.025, 0.0, 1.0);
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
	}
	ALPHA = layer_opacity;
}
