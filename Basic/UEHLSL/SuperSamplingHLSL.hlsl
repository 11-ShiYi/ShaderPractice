#define PI 3.1415926
#define AA 4

struct PlotMathFunctions{
    float2 uv;
    float2 width;
    float inTime;
    float2 inViewSize;

float2 mod(float2 x, float y)
{
  return x - y * floor(x / y);
}

float2 fixedUV(in float2 uv) {
    uv.y = 1-uv.y;
    return 5. * (uv-0.5);
}

float3 GridPlane(in float2 uv, float2 width)
{
    float3 col = float3(0.4, 0.4, 0.4);
    float2 grid = floor(mod(uv, 2.));
    if(grid.x == grid.y) col = float3(0.6, 0.6, 0.6);
    col = lerp(col, float3(0, 0, 0), smoothstep(2.*width.x, 1.9*width.x, abs(uv.x)));
    col = lerp(col, float3(0, 0, 0), smoothstep(2.*width.y, 1.9*width.y, abs(uv.y)));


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

float func(in float x,  float inTime){
    float T = 3. + sin(inTime);
    return sin(2. * PI/T * x);
    return smoothstep(0., 0.5, x);

}


float funcPlot(float2 uv, float width, float inTime){
    float f = func(uv.x, inTime);
    return smoothstep(f-width, f+width, uv.y);

}
      
float3 mainFunc(float2 uv, float2 width, float inTime, float2 inViewSize){
    
    float3 color = float3(0.,0.,0.);
    float count = 0.;
    float funcWidth = 0.03;
    for (int m = 0; m < AA; m++){
        for (int n = 0; n < AA; n++){
            float2 offset = (float2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
            count += funcPlot(fixedUV(((uv*inViewSize + offset)/inViewSize)), funcWidth, inTime);
        }
    }

    if (count > float(AA*AA) * 0.5)
        count = float(AA*AA) - count;

    count = count * 2. / float(AA*AA) ;
    uv = fixedUV(uv);
    color += GridPlane(uv, width);
    color = lerp(color, float3(10., 10., 10.), count);
    return color;
   }
};

PlotMathFunctions PF;
float3 fragColor = PF.mainFunc(uv, width, inTime, inViewSize);
return fragColor;