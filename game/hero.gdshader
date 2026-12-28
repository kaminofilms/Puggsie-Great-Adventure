shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D skin : source_color,filter_linear_mipmap;
void fragment(){
 vec3 base=texture(skin,UV).rgb;
 float fur=smoothstep(.01,.085,base.r-base.g);
 ALBEDO=pow(base,vec3(1.08))*mix(vec3(.84,.89,.80),vec3(.87,.69,.55),fur);
 float edge=smoothstep(.52,.83,1.-abs(dot(NORMAL,VIEW)));
 EMISSION=vec3(.92,.62,.35)*edge*(.025+.11*max(0.,NORMAL.y));
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float band=.065+.49*smoothstep(.08,.14,n)+.29*smoothstep(.65,.70,n);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*band/PI;
}
