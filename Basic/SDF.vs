vec2 fixedUV(vec2 c){
    return 2. * (c-0.5*iResolution.xy) / min(iResolution.x, iResolution.y);
}

float sdfCircle(in vec2 p, float r){
    return length(p)-r;
}

float sdfRect(in vec2 p, vec2 b){
    vec2 d = abs(p) - b;
    return length(max(d, 0.)) + min(max(d.x, d.y), 0.);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = fixedUV(fragCoord);
    // float d = sdfCircle(uv, 0.7);

    float d = sdfRect(uv, vec2(0.4, 0.2));

    vec3 color = 1. - sign(d) * vec3(0.3, 0.4, 0.5);

    color *= 1. - exp(-3. * abs(d));
    color *= .8 + 0.2* sin(abs(100.*d));
    color += mix(vec3(0.), vec3(1.), smoothstep(0.01, 0.0, abs(d)));

    if(iMouse.z > 0.0){
        vec2 m = fixedUV(iMouse.xy);
        float currentDistance = sdfCircle(m, 0.7);
        // float currentDistance = sdfRect(uv, vec2(0.4, 0.2));
        color = mix(color, vec3(1., 0., 0.), smoothstep(0.01,0.0, abs(length(uv - m) - abs(currentDistance))));
        color = mix(color, vec3(1., 0., 0.), smoothstep(0.02, 0.0, length(uv-m)));
    }
   
    fragColor = vec4(color, 1.);
}