shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 ink : source_color = vec3(0.045,0.027,0.065);
uniform float thickness = 3.6;
void vertex(){
    vec4 view = MODELVIEW_MATRIX * vec4(VERTEX,1.0);
    vec3 normal_view = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
    vec4 clip = PROJECTION_MATRIX * view;
    vec2 direction = normal_view.xy;
    float radius = thickness * VIEWPORT_SIZE.y / 720.0;
    clip.xy += direction * (2.0 * radius / VIEWPORT_SIZE) * clip.w;
    POSITION = clip;
}
void fragment(){ ALBEDO = ink; }
