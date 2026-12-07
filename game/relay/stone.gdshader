shader_type spatial;
uniform vec4 tint : source_color = vec4(0.2, 0.35, 0.45, 1.0);
varying vec3 p;
varying vec3 n;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = (MODEL_NORMAL_MATRIX * NORMAL); }
float hash21(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
 vec3 a=abs(normalize(n));
 bool floor_face=a.y>0.7;
 vec2 uv=a.x>a.y && a.x>a.z ? p.zy : (floor_face ? p.xz : p.xy);
 // Broad staggered stone blocks on walls; square slabs on walking surfaces.
 vec2 grid=uv*(floor_face ? vec2(0.65) : vec2(0.58,1.1));
 if (!floor_face) { grid.x+=mod(floor(grid.y),2.0)*0.5; }
 vec2 cell=floor(grid);
 vec2 edge=min(fract(grid),1.0-fract(grid));
 vec2 aa=max(fwidth(grid),vec2(0.001));
 float interior=min(smoothstep(0.014,0.014+aa.x*1.5,edge.x),smoothstep(0.014,0.014+aa.y*1.5,edge.y));
 float bevel=min(smoothstep(0.018,0.055,edge.x),smoothstep(0.018,0.055,edge.y));
 float stone=hash21(cell);
 float veins=sin(uv.x*9.0+sin(uv.y*5.0)*2.0)*sin(uv.y*13.0+uv.x*3.0);
 float detail=1.0-smoothstep(0.1,0.7,max(fwidth(uv.x*13.0),fwidth(uv.y*13.0)));
 vec3 block=tint.rgb*(0.79+stone*0.35+veins*0.065*detail);
 ALBEDO=mix(tint.rgb*0.22,block*(0.86+0.14*bevel),interior);
 ROUGHNESS=0.78+stone*0.16;
}
