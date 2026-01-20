vec2 cmul(vec2 a, vec2 b){
    return vec2(a.x * b.x - a.y * b.y, a.y * b.x + a.x * b.y);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord ){
    vec2 uv = (2. * fragCoord - iResolution.xy)/iResolution.y;

    vec3 col = vec3(0.);

    vec2 z = uv;
    vec2 c = vec2(0.28, -0.49);

    float t=1.;
    for (; t<512.; t++){
        if (length(z) > 1024.)
            break;
        z = cmul(z,z) + c;
    }
    if (t > 511.){
        col = vec3(1.);
    }

    fragColor = vec4(col, 1.);
}