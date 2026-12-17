shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(0.2, 0.32, 0.4, 1.0);
uniform float surface_kind = 0.0; // wall, floor, ceiling, equipment, brass, illuminated trim
uniform float blend_amount : hint_range(0.0,1.0) = 1.0;
uniform float axis_theme = 0.0;
uniform vec4 axis_mix = vec4(1.0,1.0,1.0,0.0);
varying vec4 source_point;
void vertex() { source_point=CUSTOM0; }
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float hash31(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
 vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash31(i),hash31(i+vec3(1,0,0)),f.x),mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x),mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment() {
 vec4 p=source_point;
 // Find a source-coordinate facet rather than sampling moving camera/world positions.
 // The source material coordinates have already been converted to Y-up.
 vec4 footprint=max(fwidth(p),vec4(0.000001));
 vec2 uv=p.xy+vec2(p.w*0.31,0.0);
 if (footprint.x<=min(footprint.y,min(footprint.z,footprint.w))) uv=vec2(p.z+p.w*0.31,p.y);
 else if (footprint.y<=min(footprint.z,footprint.w)) uv=p.xz+vec2(p.w*0.31,0.0);
 else if (footprint.w<footprint.z) uv=p.xy+vec2(p.z*0.21,0.0);
 vec2 scale=vec2(2.8,1.4);
 if (surface_kind>0.5 && surface_kind<1.5) scale=vec2(1.5);
 if (surface_kind>1.5 && surface_kind<2.5) scale=vec2(2.2,1.1);
 vec2 grid=uv/scale;
 vec2 cell=floor(grid);
 vec2 local=fract(grid);
 vec2 edge=min(local,1.0-local);
 vec2 aa=max(fwidth(grid),vec2(0.0005));
 float panel=min(smoothstep(0.009,0.009+aa.x*1.5,edge.x),smoothstep(0.009,0.009+aa.y*1.5,edge.y));
 float bevel=min(smoothstep(0.012,0.034,edge.x),smoothstep(0.012,0.034,edge.y));
 float tone=hash21(cell);
 float grain=sin(uv.y*190.0+tone*6.0)*0.5+0.5;
 float grain_fade=1.0-smoothstep(0.12,0.9,fwidth(uv.y*190.0));
 float bolt_distance=length((edge-vec2(0.065,0.12))*scale);
 float bolt=1.0-smoothstep(0.024,0.032+length(aa*scale),bolt_distance);
 float bolt_slot=1.0-smoothstep(0.004,0.01,abs(edge.y-0.12)*scale.y);
 vec3 base=tint.rgb*(0.89+0.20*tone);
 base*=0.96+0.04*grain*grain_fade;
 base=mix(base*0.55,base,bevel);
 base=mix(base*0.19,base,panel);
 base=mix(base,vec3(0.39,0.48,0.51)*(1.0-0.65*bolt_slot),bolt*0.8);
 float height=bevel*0.006;
 float metallic=0.38;
 float roughness=0.43+tone*0.09;
 if (surface_kind>0.5 && surface_kind<1.5) {
   // Recessed anti-slip tread within the square floor panels.
   float tread=1.0-smoothstep(0.035,0.075,abs(fract(uv.x*8.0+floor(uv.y*8.0)*0.5)-0.5));
   float tread_fade=1.0-smoothstep(0.25,1.2,fwidth(uv.x*8.0));
   base*=1.0-tread*tread_fade*0.18*panel;
   height-=tread*tread_fade*0.0015;
   metallic=0.24; roughness=0.72;
 } else if (surface_kind>1.5 && surface_kind<2.5) {
   float rib=1.0-smoothstep(0.04,0.09,abs(fract(uv.x*5.0)-0.5));
   base*=1.0-rib*0.28; roughness=0.63;
 } else if (surface_kind>2.5 && surface_kind<3.5) {
   metallic=0.56; roughness=0.36;
 } else if (surface_kind>3.5 && surface_kind<4.5) {
   metallic=0.72; roughness=0.30;
 } else if (surface_kind>4.5) {
   base=tint.rgb;
   EMISSION=tint.rgb*1.15;
   metallic=0.1; roughness=0.35;
 }
 vec3 patina_point=p.xyz+vec3(0.41,0.17,0.29)*p.w;
 float patches=noise3(patina_point*1.15)*0.7+noise3(patina_point*3.1)*0.3;
 float rust=smoothstep(0.43,0.68,patches)*(1.0-blend_amount);
 base=mix(base,vec3(0.25,0.105,0.045)*(0.75+patches*0.5),rust*0.85);
 if (axis_theme>0.5) {
   // The four motifs use fixed source coordinates. Their weights vary with the
   // visible 3D frame, so W's dark fog grows in during an actual 4D turn.
   float x_groove=0.5+0.5*sin(p.x*13.0+p.w*1.3);
   float y_weave=(0.5+0.5*sin(p.z*12.0))*(0.5+0.5*sin(p.x*11.0));
   float z_strata=0.5+0.5*sin(p.y*10.0+sin(p.x*1.8)*1.2);
   float w_fog=noise3(vec3(p.w*1.8+p.x*0.17,p.z*0.62,p.y*0.62));
   vec3 x_color=mix(vec3(0.19,0.08,0.04),vec3(0.89,0.51,0.19),x_groove);
   vec3 y_color=mix(vec3(0.04,0.21,0.20),vec3(0.31,0.86,0.70),y_weave);
   vec3 z_color=mix(vec3(0.09,0.16,0.34),vec3(0.47,0.66,0.91),z_strata);
   vec3 w_color=mix(vec3(0.012,0.015,0.029),vec3(0.25,0.18,0.38),smoothstep(0.32,0.73,w_fog));
   vec4 weights=max(axis_mix,vec4(0.0));
   float total=max(dot(weights,vec4(1.0)),0.001);
   vec3 theme=(x_color*weights.x+y_color*weights.y+z_color*weights.z+w_color*weights.w)/total;
   theme=mix(theme,w_color,0.34*clamp(weights.w,0.0,1.0));
   base=mix(base,theme,0.84);
   metallic=mix(metallic,0.32,0.55);
 }
 ALBEDO=base;
 METALLIC=mix(metallic,0.08,rust);
 ROUGHNESS=mix(roughness,0.9,rust);
 // Small derivative bump: no height-map dependency and stable grazing edges.
 vec3 n=normalize(NORMAL);
 vec3 dx=dFdx(VERTEX); vec3 dy=dFdy(VERTEX);
 vec3 r1=cross(dy,n); vec3 r2=cross(n,dx);
 float det=dot(dx,r1);
 if (abs(det)>0.000001) NORMAL=normalize(abs(det)*n-sign(det)*(dFdx(height)*r1+dFdy(height)*r2));
}
