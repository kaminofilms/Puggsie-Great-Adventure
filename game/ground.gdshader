shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform sampler2D grass : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D soil : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
uniform vec3 foot;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz;
 vec3 g=texture(grass,uv/4.8).rgb;
 vec3 t=texture(soil,uv/5.7).rgb;
 float edge=min(abs(p.x),abs(p.z))+.18*sin(p.z*2.6+p.x*1.72)+.43*g.g;
 float path=1.-smoothstep(2.45,3.54,edge);
 float beach=1.-smoothstep(.25,.8,p.y);
 float shade=.89+.115*(sin(p.x*.34+p.z*.2)+cos(p.z*.47)+sin(p.z*.54-p.x*.2));
 vec3 cliff=texture(rock,uv/9.+p.y*.021).rgb;
 float slope=1.-abs(dot(NORMAL,normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz)));
 float amount=max(smoothstep(.12,.41,slope),smoothstep(20.,34.,p.y)*.89);
 vec3 land=mix(g,cliff,amount);
 land=mix(land,vec3(.75,.84,.92),smoothstep(37.,47.,p.y));
 ALBEDO=mix(land,t*(1.+beach*.36),max(path,beach))*shade;
 float shadow=1.-smoothstep(.15,.78+foot.y*.12,length(p.xz-foot.xz));
 ALBEDO*=1.-shadow*.58/(1.+foot.y);
}
