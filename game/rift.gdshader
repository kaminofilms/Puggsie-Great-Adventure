shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 if(r>1.) discard;
 float a=atan(p.y,p.x+.0001)+TIME*.8+r*5.;
 float w=sin(a*4.+sin(20.*r-TIME*3.))*0.5+0.5;
 ALBEDO=mix(vec3(.025,.009,.12),vec3(.05,.66,.85),w*w*r)+vec3(.45,1.,.85)*(pow(r,9.)+exp(-8.*r));
}
