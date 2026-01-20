#define PI 3.1415926

vec2 fixedUV(in vec2 c) {
    return 5. * (c - 0.5*iResolution.xy) /
           min(iResolution.x, iResolution.y);
}

vec3 GridPlane(in vec2 uv)
{
    vec3 col = vec3(0.);

    vec2 cell = 1. - 2. * abs(fract(uv)-0.5);
    // if (cell.x <= 2.*fwidth(uv.x) || cell.y <= 2.*fwidth(uv.y)){
    //     col += vec3(1.);
    // }

    // if (abs(uv.y) < fwidth(uv.y)) {
    //     col = vec3(1., 0., 0.);
    // }

    // if (abs(uv.x) < fwidth(uv.x)){
    //     col = vec3(0., 1., 0.);
    // }
    col = vec3(smoothstep(4.*fwidth(uv.x), 3.9*fwidth(uv.x), cell.x));
    col += vec3(smoothstep(4.*fwidth(uv.y), 3.9*fwidth(uv.y), cell.y));
    col.rb *= smoothstep(1.9*fwidth(uv.x), 2.*fwidth(uv.x), abs(uv.x));
    col.gb *= smoothstep(1.9*fwidth(uv.y), 2.*fwidth(uv.y), abs(uv.y));

    return col;
}

float segment(in vec2 p, in vec2 a, in vec2 b, in float w){
    float f = 0.;
    vec2 ba = b - a;
    vec2 pa = p - a;
    float proj = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.);
    float d = length(proj*ba - pa);
    // if (d < w){
    //     f = 1.;
    // }
    f = smoothstep(w, .95*w, d);
    
    return f;
}

float func(in float x){
    // float T = 3. + sin(iTime);
    // return sin(2. * PI/T * x);
    return smoothstep(0., 0.5, x);

}


float funcPlot(in vec2 uv){
    float f = 0.;
    for (float x = 0.; x <= iResolution.x; x += 1.){
        float fx = fixedUV(vec2(x, 0.)).x;
        float nfx = fixedUV(vec2(x+1., 0.)).x;

        // float fx = uv.x;
        // float nfx = uv.x+1.;
        f += segment(uv, vec2(fx, func(fx)), vec2(nfx, func(nfx)), 2.*fwidth(uv.x));
    }
    return clamp(f, 0., 1.);

}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    // vec2 uv = fragCoord/ min(iResolution.x, iResolution.y);
    vec2 uv = fixedUV(fragCoord);

    vec3 color = vec3(0);

    vec3 line = vec3(segment(uv, vec2(1., 2.), vec2(-2., -2.), fwidth(uv.x)));
    float funcplot = funcPlot(uv);

    color += GridPlane(uv);
    color = mix(color, vec3(1., 1., 0.), funcplot);

    fragColor = vec4(color, 1.);
}