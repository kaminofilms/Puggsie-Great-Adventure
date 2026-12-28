shader_type spatial;
uniform sampler2D mirror_tex : filter_linear,repeat_disable;
uniform bool reflecting=false;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float a=sin(p.x*2.3+TIME+sin(p.z*4.1));
 float b=sin(p.z*7.-TIME*1.4+p.x*.9);
 vec3 wave=(VIEW_MATRIX*vec4(.07*a,0.,.055*b,0.)).xyz;
 NORMAL=normalize(NORMAL+wave);
 float f=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
 vec3 water=mix(vec3(.012,.235,.255),vec3(.24,.58,.72),f);
 ALBEDO=water;
 EMISSION=vec3(.6,.94,1.)*smoothstep(1.86,1.99,a+b);
 if(reflecting){
  vec2 uv=vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+wave.xy*.105;
  float weight=.24+.48*f;
  ALBEDO*=1.-weight;
  EMISSION+=texture(mirror_tex,uv).rgb*weight;
 }
 ROUGHNESS=.24;
 SPECULAR=.34;
}
