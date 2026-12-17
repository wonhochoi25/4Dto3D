shader_type spatial;
render_mode cull_disabled;
uniform vec3 center;
uniform float size_factor=1.0;
uniform float oxidized=0.0;
varying vec3 point;
varying vec3 face;
void vertex() { point=(VERTEX-center)/max(size_factor,0.001); face=abs(NORMAL); }
void fragment() {
 vec2 uv=face.y>0.7 ? point.xz : (face.x>0.7 ? point.zy : point.xy);
 float r=length(uv);
 float edge=max(abs(uv.x),abs(uv.y));
 float aa=max(length(fwidth(uv)),0.001);
 float ring=1.0-smoothstep(0.012,0.025+aa,abs(r-0.40));
 float border=1.0-smoothstep(0.008,0.021+aa,abs(edge-0.87));
 float inner_border=1.0-smoothstep(0.005,0.013+aa,abs(edge-0.79));
 float spokes=(1.0-smoothstep(0.007,0.015+aa,min(abs(uv.x),abs(uv.y))))*smoothstep(0.46,0.55,r);
 float brush=(0.5+0.5*sin(uv.y*280.0+sin(uv.x*6.0)*2.0))*(1.0-smoothstep(0.2,1.0,fwidth(uv.y*280.0)));
 vec3 copper=mix(vec3(0.32,0.12,0.045),vec3(0.56,0.30,0.11),0.48+uv.y*0.15);
 copper*=0.98+0.035*brush;
 float engraving=max(ring,max(border,max(inner_border*0.5,spokes)));
 vec3 color=mix(copper,vec3(0.85,0.61,0.29),engraving*0.85);
 float inset=1.0-smoothstep(0.24,0.27,r);
 color=mix(color,vec3(0.025,0.065,0.075),inset);
 float diamond=1.0-smoothstep(0.085,0.11,abs(uv.x)+abs(uv.y));
 float bolt=1.0-smoothstep(0.025,0.04,length(abs(uv)-vec2(0.68)));
 ALBEDO=mix(mix(color,vec3(0.65,0.49,0.28),bolt),vec3(0.10,0.17,0.18),oxidized);
 METALLIC=mix(0.68,0.25,inset);
 ROUGHNESS=0.31+brush*0.07;
 EMISSION=diamond*vec3(0.08,0.85,0.69)*1.5+ring*vec3(0.04,0.13,0.12);
}
