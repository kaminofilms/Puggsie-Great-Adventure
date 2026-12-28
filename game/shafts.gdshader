shader_type spatial;
render_mode unshaded,blend_add,cull_back,depth_draw_never,shadows_disabled;
uniform float daylight=1.;
varying float h;
varying float seed;
void vertex(){
 h=VERTEX.y;
 seed=MODEL_MATRIX[3].x;
}
void fragment(){
 float edge=smoothstep(0.,.88,abs(dot(normalize(NORMAL),VIEW)));
 float ends=smoothstep(-.50,-.32,h)*(1.-smoothstep(.2,.5,h));
 float noise=.85+.15*sin(seed+TIME*.63+UV.x*25.);
 float fade=smoothstep(2.,6.,-VERTEX.z)*(1.-smoothstep(24.,48.,-VERTEX.z));
 ALBEDO=vec3(1.,.83,.44);
 ALPHA=.105*fade*edge*ends*noise*daylight;
}
