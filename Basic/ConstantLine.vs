#define PI 3.1415926
#define AA 4

vec2 fixedUV(in vec2 c) {
    return 5. * (c - 0.5*iResolution.xy) /
           min(iResolution.x, iResolution.y);
}

float func(in float x){
    float T = 3. + sin(iTime);
    return sin(2. * PI  * x);
    // return smoothstep(0., 0.5, x);
    // return floor(mod(x, 2.));

}

float grad(float x,  float h)
{
    return func(x + h) - func(x-h);
}


float funcPlot(in vec2 uv, in float width, float h){

    float f = func(uv.x);
    // float d = smoothstep(f-width, f+width, uv.y);
    // float d = abs(f - uv.y) / sqrt(4.* h * h + grad(uv.x, h) * grad(uv.x, h));
    float d = abs(f - uv.y) * cos(atan(grad(uv.x, h) / (2. * h)));
    d = smoothstep(width, 0., d);
    return d;

}


void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    // vec2 uv = fragCoord/ min(iResolution.x, iResolution.y);
    vec2 uv = fixedUV(fragCoord);

    vec3 color = vec3(0.);

    color = vec3(funcPlot(uv, 0.1, 0.2));

    fragColor = vec4(color, 1.);
}