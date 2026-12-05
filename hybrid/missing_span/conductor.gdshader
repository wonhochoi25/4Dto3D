shader_type spatial;
render_mode cull_disabled;
uniform vec3 center;
uniform float size_factor = 1.0;
varying vec3 point;
varying vec3 face;

void vertex() {
	point = (VERTEX - center) / size_factor;
	face = abs(NORMAL);
}

void fragment() {
	vec2 uv = face.y > 0.7 ? point.xz : (face.x > 0.7 ? point.zy : point.xy);
	float border = max(abs(uv.x),abs(uv.y));
	float radius = length(uv);
	float ring = 1.0 - smoothstep(0.012,0.024,abs(radius-0.37));
	float line = 1.0 - smoothstep(0.006,0.015,abs(border-0.88));
	float axial = 1.0 - smoothstep(0.005,0.013,min(abs(uv.x),abs(uv.y)));
	float engraving = max(ring,max(line,axial*smoothstep(0.44,0.48,radius)));
	vec3 copper = mix(vec3(0.23,0.074,0.027),vec3(0.49,0.22,0.068),0.45+0.32*uv.y);
	ALBEDO = mix(copper,vec3(0.9,0.61,0.24),engraving);
	ALBEDO = mix(ALBEDO,vec3(0.045,0.078,0.085),1.0-smoothstep(0.22,0.24,radius));
	float diamond = 1.0-smoothstep(0.09,0.105,abs(uv.x)+abs(uv.y));
	EMISSION = diamond*vec3(0.1,0.85,0.69) + engraving*vec3(0.05,0.025,0.003);
	METALLIC = 0.46;
	ROUGHNESS = 0.42;
}
