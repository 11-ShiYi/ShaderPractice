#define PI 3.1415926
#define STEP 128
#define MINDIST 0.01
#define MAXDIST 20.0
#define AA 4

struct PlotMathFunctions{
    float2 uv;
    float2 width;
    float inTime;
    float AAUnit;
    float3 ro;

    float2 fixedUV(float2 uv){
        uv.y = 1 - uv.y;
        return 4. * (uv - 0.5);
    }

    float sdfSphere(in float3 p, float r){
        float3 origin = float3(0., .1, 0.);
        return length(p-origin) - r;
    }

    float sdfRect(in float3 p, float3 b){
        float3 q = abs(p) - b;
        return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
    }

    float map(in float3 p){
        // float d = sdfSphere(p, 0.7);
        float d = sdfRect(p, float3(0.4, 0.3 ,0.4));
        return d;
    }

    float raymarch(in float3 ro, in float3 rd){
        float d = 0.0;
        
        for (int i = 0; i < STEP; i++){
            float3 p = ro + rd * d;
            float dist = map(p);
            if (dist < MINDIST || dist > MAXDIST)
                break;
            d += dist;
        }
        return d;
    }

    float3 calcNormal(in float3 p){
        const float h = 0.0001;
        const float2 k = float2(1, -1);
        return normalize(
            /*
            for function f(p)
                k.xyy * f(p + k.xyy * h) + 
                k.yyx * f(p + k.yyx * h) +
                k.yxy * f(p + k.yxy * h) +
                k.xxx * f(p + k.xxx * h)
            */

            k.xyy * map(p + k.xyy * h) + 
            k.yyx * map(p + k.yyx * h) +
            k.yxy * map(p + k.yxy * h) +
            k.xxx * map(p + k.xxx * h)
        );
    }

    float3x3 setCamera(float3 target, float3 ro, float cameraRotation){
        float3 z = normalize(target - ro);
        float3 x = cross(z, float3(sin(cameraRotation), cos(cameraRotation), 0.));
        float3 y = cross(x, z);
        return float3x3(x, y, z);
    }

    float3 render(float2 uv, float3 ro){
        float3 col = float3(0., 0., 0.);

        float3x3 cam = setCamera(float3(0., 0., 0.), ro, 0.);
        float3 rd = mul(cam, normalize(float3(uv, 1.0)));
        
        float d = raymarch(ro, rd);
        if(d < MAXDIST){
            float3 p = ro + rd * d;
            float3 n = calcNormal(p);
            float3 light = float3(2., 3., -2.);
            float dif = saturate(dot(n, normalize(light-p)));
            float amb = 0.5 + 0.5 * dot(n, float3(0., 1., 0.));
            col = amb * float3(0.23, 0.23, 0.23) + dif * float3(1., 1., 1.);
        }

        return col;
    }
      
    float3 mainFunc(float2 uv, float AAUnit, float3 ro){
        float3 color = float3(0., 0., 0.);
        // for (int m = 0; m < AA; m++){
        //     for (int n = 0; n < AA; n++){
        //         float2 offset = (float2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
        //         float2 newUV = uv + offset * AAUnit;
        //         color += render(fixedUV(newUV), ro);
        //     }
        // }
       
        // color /= float(AA) * float(AA);

        color = render(fixedUV(uv), ro);
        return color;
    }
};

PlotMathFunctions PF;
float3 fragColor = PF.mainFunc(uv, AAUnit, ro);
return fragColor;