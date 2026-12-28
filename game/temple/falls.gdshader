shader_type spatial;
render_mode unshaded;
void fragment(){
 float flow=UV.y*23.-TIME*4.;
 float stripe=sin(UV.x*75.+.32*sin(flow))+sin(UV.x*47.-flow*.2);
 vec3 water=mix(vec3(.025,.32,.34),vec3(.16,.72,.72),stripe*.22+.5);
 float glint=smoothstep(.72,.97,sin(flow+UV.x*24.))*smoothstep(.25,1.6,stripe);
 ALBEDO=mix(water,vec3(.76,1.,.98),max(glint,smoothstep(.89,1.,UV.y)));
}
