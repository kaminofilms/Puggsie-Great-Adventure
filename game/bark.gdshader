shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local_pos;
varying vec3 world_pos;
void vertex(){
    local_pos = VERTEX;
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
    vec2 uv = SCREEN_UV - vec2(0.5);
    float coverage = smoothstep(0.20,0.43,length(uv * vec2(1.45,1.0)));
    coverage = max(coverage,smoothstep(4.35,5.22,-VERTEX.z));
    float noise = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
    if(coverage < noise){discard;}
    float lines = sin(atan(local_pos.z,local_pos.x+0.0001)*17.0+sin(world_pos.y*1.14)*0.55);
    ALBEDO = texture(bark,UV*vec2(3.0,4.0)).rgb*(0.93+0.07*step(-0.57,lines));
}
