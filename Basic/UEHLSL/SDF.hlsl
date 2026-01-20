#define PI 3.1415926

struct PlotMathFunctions{
    float2 uv;
    float2 width;
    float inTime;
    float2 inViewSize;

    float2 fixedUV(float2 uv){
        return 2. * (uv - 0.5);
    }

    float sdfCircle(in float2 p, float r){
        return length(p) - r;
    }
      
    float3 mainFunc(float2 uv){
        
        uv = fixedUV(uv);
        float d = sdfCircle(uv, 0.7);
        float3 color = 1. - sign(d) * float3(0.3, 0.4, 0.5);
        color *= 1 - exp(-3. * abs(d));
        color *= .8 + 0.2 * sin(abs(100. * d));
        color = lerp(color, float3(1., 1., 1.), smoothstep(0.01, 0.0, abs(d)));

        return color;
    }
};

PlotMathFunctions PF;
float3 fragColor = PF.mainFunc(uv);
return fragColor;