#define PI 3.1415926
#define AA 4

vec2 fixedUV(in vec2 c) {
    return 5. * (c - 0.5*iResolution.xy) /
           min(iResolution.x, iResolution.y);
}

float random(float x){
    return abs(fract( 45613.4685 * sin(x * 5.4564) ));
}

vec3 GridPlane(in vec2 uv)
{
    // vec3 col = vec3(0.);

    // vec2 cell = 1. - 2. * abs(fract(uv)-0.5);

    // col = vec3(smoothstep(4.*fwidth(uv.x), 3.9*fwidth(uv.x), cell.x));
    // col += vec3(smoothstep(4.*fwidth(uv.y), 3.9*fwidth(uv.y), cell.y));
    // col.rb *= smoothstep(1.9*fwidth(uv.x), 2.*fwidth(uv.x), abs(uv.x));
    // col.gb *= smoothstep(1.9*fwidth(uv.y), 2.*fwidth(uv.y), abs(uv.y));

    vec3 col = vec3(0.4);
    vec2 grid = floor(mod(uv, 2.));
    if(grid.x == grid.y) col = vec3(0.6);
    col = mix(col, vec3(0, 0, 0), smoothstep(2.*fwidth(uv.x), 1.9*fwidth(uv.x), abs(uv.x)));
    col = mix(col, vec3(0, 0, 0), smoothstep(2.*fwidth(uv.y), 1.9*fwidth(uv.y), abs(uv.y)));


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

    // return smoothstep(0., 0.5, x);
    // return floor(mod(x, 2.));

    // float i = floor(x);
    // // float j = ceil(x);
    // float j = i + 1.;
    // float u = fract(x);
    // // smoothstep() can be replaced with u * u * (3. - 2. * u)
    // return mix(random(i), random(j), u * u * (3. - 2. * u));

    float f = fract(x);
    float u = f * f * (3.0 - 2.0 * f);
    float du = 6. * u * (1. - u);
    // float du = 6. * f * (1. - f);
    return du;
}


float funcPlot(in vec2 uv, in float width){
    // float f = 0.;
    // for (float x = 0.; x <= iResolution.x; x += 1.){
    //     float fx = fixedUV(vec2(x, 0.)).x;
    //     float nfx = fixedUV(vec2(x+1., 0.)).x;

    //     // float fx = uv.x;
    //     // float nfx = uv.x+1.;
    //     f += segment(uv, vec2(fx, func(fx)), vec2(nfx, func(nfx)), 2.*fwidth(uv.x));
    // }
    // return clamp(f, 0., 1.);

    float f = func(uv.x);
    return smoothstep(f-width, f+width, uv.y);

}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    // vec2 uv = fragCoord/ min(iResolution.x, iResolution.y);
    vec2 uv = fixedUV(fragCoord);

    vec3 color = vec3(0);

    // vec3 line = vec3(segment(uv, vec2(1., 2.), vec2(-2., -2.), fwidth(uv.x)));

    float count = 0.;
    float width = 0.01;
    for (int m = 0; m < AA; m++){
        for (int n = 0; n < AA; n++){
            vec2 offset = (vec2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
            count += funcPlot(fixedUV(fragCoord + offset), width);
        }
    }

    if (count > float(AA*AA) * 0.5)
        count = float(AA*AA) - count;

    count = count * 2. / float(AA*AA) ;

    color += GridPlane(uv);
    color = mix(color, vec3(1.), count);

    fragColor = vec4(color, 1.);
}