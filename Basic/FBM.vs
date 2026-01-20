vec2 fixUV(vec2 c){
    return 5. * (c - 0.5 * iResolution.xy) / min(iResolution.x, iResolution.y);
}

float hash12(vec2 p){
    vec3 p3  = fract(vec3(p.xyx) * .1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float random(vec2 p){
    vec2 p2 = 55.1876653 * fract(p * 10.1321513);
    return fract((p2.x + p2.y) * p2.x * p2.y);
}

vec3 noise(vec2 pos){
    vec2 i = floor(pos);
    vec2 f = fract(pos);
    vec2 u = f * f * (3.0 - 2.0 * f);

    /* 
    derivative of the noise
    vec2 du = 6. * f * (1. - f); 
    using u instead of f in the derivative expression is more consistent with the noise function
    and gives better results
    */
    vec2 du = 6. * u * (1. - u);

    float a = hash12(i);
    float b = hash12(i + vec2(1., 0.));
    float c = hash12(i + vec2(0., 1.));
    float d = hash12(i + vec2(1., 1.));

    /*
    noise.x bilinear interpolation
    noise.yz derivative of the noise
    */ 
    return vec3(
        mix( mix(a, b, u.x), mix(c, d, u.x), u.y ),
        (-a + b + (a - b - c + d) * u.y) * du.x,
        (-a + c + (a - b - c + d) * u.x) * du.y
        );
}

mat2 rotate = mat2(.6, -.8, .8, .6);

float fbm(vec2 p){
    float res = 0.;
    float fac = 1.;
    for (int i = 0; i < 4; i++){
        fac *= 0.5;
        res += noise(p).x * fac;
        p *= rotate * 2.;
    }
    return res;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord){
    vec2 uv = fixUV(fragCoord);
    vec3 col = vec3(smoothstep(0.5, 0.6, fbm(uv + iTime * 0.2)));
    // col = vec3(1.) * random(uv);

    fragColor = vec4(col, 1.);
}