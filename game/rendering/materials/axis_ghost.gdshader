shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled;
uniform vec4 axis_mix = vec4(1.0,1.0,1.0,0.0);
uniform float opacity = 0.38;
varying vec4 source_point;
void vertex() { source_point=CUSTOM0; }
float hash31(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
 vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash31(i),hash31(i+vec3(1,0,0)),f.x),mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x),mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment() {
 vec4 p=source_point; // physical X,Y,Z,W, unchanged by camera movement
 float x_groove=0.5+0.5*sin(p.x*13.0+p.w*1.3);
 float y_weave=(0.5+0.5*sin(p.y*12.0))*(0.5+0.5*sin(p.x*11.0));
 float z_strata=0.5+0.5*sin(p.z*10.0+sin(p.x*1.8)*1.2);
 float w_fog=noise3(vec3(p.w*1.8+p.x*0.17,p.y*0.62,p.z*0.62));
 vec3 x_color=mix(vec3(0.19,0.08,0.04),vec3(0.89,0.51,0.19),x_groove);
 vec3 y_color=mix(vec3(0.04,0.21,0.20),vec3(0.31,0.86,0.70),y_weave);
 vec3 z_color=mix(vec3(0.09,0.16,0.34),vec3(0.47,0.66,0.91),z_strata);
 vec3 w_color=mix(vec3(0.012,0.015,0.029),vec3(0.25,0.18,0.38),smoothstep(0.32,0.73,w_fog));
 vec4 weights=max(axis_mix,vec4(0.0));
 float total=max(dot(weights,vec4(1.0)),0.001);
 ALBEDO=(x_color*weights.x+y_color*weights.y+z_color*weights.z+w_color*weights.w)/total;
 ALBEDO=mix(ALBEDO,w_color,0.34*clamp(weights.w,0.0,1.0));
 EMISSION=ALBEDO*0.55;
 ALPHA=opacity*mix(1.0,0.68+0.32*w_fog,clamp(weights.w,0.0,1.0));
}
