#define PI 3.1415926

struct PlotMathFunctions{
    float2 uv;
    float2 width;
    float inTime;
    float2 inViewSize;

float2 fixedUV(in float2 uv) {
    uv.y = 1-uv.y;
    return 5. * (uv-0.5);
}

float3 GridPlane(in float2 uv, float2 width)
{
    float3 col = float3(0., 0., 0.);

    float2 cell = 1. - 2. * abs(frac(uv)-0.5);
    // if (cell.x <= 2.*width.x || cell.y <= 2.*width.y){
    //     col += float3(1.);
    // }

    // if (abs(uv.y) < width.y) {
    //     col = float3(1., 0., 0.);
    // }

    // if (abs(uv.x) < width.x){
    //     col = float3(0., 1., 0.);
    // }
    col = float3(smoothstep(4.*width.x, 3.9*width.x, cell.x), smoothstep(4.*width.x, 3.9*width.x, cell.x), smoothstep(4.*width.x, 3.9*width.x, cell.x));
    col += float3(smoothstep(4.*width.y, 3.9*width.y, cell.y), smoothstep(4.*width.y, 3.9*width.y, cell.y), smoothstep(4.*width.y, 3.9*width.y, cell.y));
    col.rb *= smoothstep(1.9*width.x, 2.*width.x, abs(uv.x));
    col.gb *= smoothstep(1.9*width.y, 2.*width.y, abs(uv.y));

    return col;
}

float segment(in float2 p, in float2 a, in float2 b, in float w){
    float f = 0.;
    float2 ba = b - a;
    float2 pa = p - a;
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


float funcPlot(float2 uv, float2 width, float2 inViewSize){
    float f = 0.;
    for (float x = 0.; x <= inViewSize.x; x += 1.){
        float fx = fixedUV(float2(x/inViewSize.x, 0.)).x;
        float nfx = fixedUV(float2((x+1)/inViewSize.x, 0.)).x;
        // float fx = uv.x;
        // float nfx = uv.x+1.;
        f += segment(uv, float2(fx, func(fx)), float2(nfx, func(nfx)), 2.*width.x);
    }
    return clamp(f, 0., 1.);

}
      
float3 mainFunc(float2 uv, float2 width, float inTime, float2 inViewSize){
    uv = fixedUV(uv);
    float3 color = float3(0.,0.,0.);
    float funcplot = funcPlot(uv, width, inViewSize);

    color += GridPlane(uv, width);
    color = lerp(color, float3(1., 1., 0.), funcplot);   
    return color;
   }
};

PlotMathFunctions PF;
float3 fragColor = PF.mainFunc(uv, width, inTime, inViewSize);
return fragColor;