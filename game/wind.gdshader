shader_type spatial;
render_mode diffuse_toon,specular_disabled;
uniform sampler2D foliage : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec2 zone;
void vertex(){
 vec3 pos=MODEL_MATRIX[3].xyz;
 zone=pos.xz;
 float wave=sin(pos.x*.82+pos.z*.36+TIME*1.9)+.42*sin(TIME*3.2+pos.z);
 VERTEX.x+=wave*.016*(VERTEX.y+.5);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 vec2 uv=UV*vec2(4.,2.);
 ALBEDO*=texture(foliage,uv).rgb*1.62;
}
