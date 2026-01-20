void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = (fragCoord - 0.5 * iResolution.xy)/iResolution.y;
    vec2 mouse = iMouse.xy / iResolution.xy;

    // uv.x = abs(uv.x);
    vec3 col = vec3(0.);

    float angle =  (2./3.) * 3.1415;
    vec2 n = vec2(sin(angle), cos(angle));

    uv *= 2.;
    uv.x = abs(uv.x);
    uv.y += 0.5*tan((5./6.) * 3.1415);

    float angle1 = (5./6.) * 3.1415;
    vec2 n1 = vec2(sin(angle1), cos(angle1));
    float d1 = dot(uv-vec2(0.5,0.), n1);
    uv -= n1 * max(0., d1) * 2.;

    col += smoothstep(0.001, 0., abs(d1));

    uv.x += 0.5;
    float scale = 1.;
    for (int i=0; i < 5; i++){
        uv *= 3.;
        uv.x -= 1.5;

        uv.x = abs(uv.x);
        uv.x -= 0.5;
        uv -= n * min(0., dot(n, uv)) * 2.;
        scale *= 3.;
    }

    float d = length(uv - vec2(clamp(uv.x, -.1, 1.), 0.));

    col += smoothstep(.7, 0., d);
    
    // col += vec3(uv/scale, 0.);

    fragColor = vec4(col,1.0);
}