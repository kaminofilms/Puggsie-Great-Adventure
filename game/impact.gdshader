shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture,repeat_disable,filter_linear;
uniform vec2 center;
uniform float phase;
uniform float strength;
uniform float streak;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 aspect=vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
 vec2 d=(uv-center)*aspect;
 float r=length(d);
 vec2 shift=d/max(r,.001)/aspect*(1.-smoothstep(.0,.055,abs(r-phase*.49)))*strength*(1.-phase);
 vec3 col=texture(screen_tex,uv-shift*.013).rgb;
 col.r=texture(screen_tex,uv-shift*.016).r;
 col.b=texture(screen_tex,uv-shift*.010).b;
 vec2 q=(uv-.5)*aspect;
 float a=floor(atan(q.y,q.x+.00001)*93.);
 float ray=fract(sin(a*12.39)*3521.67);
 col+=vec3(.51,1.,.81)*streak*smoothstep(.88,.99,ray)*smoothstep(.27,.81,length(q)+.04*sin(TIME*38.+a));
 COLOR=vec4(col,1.);
}
