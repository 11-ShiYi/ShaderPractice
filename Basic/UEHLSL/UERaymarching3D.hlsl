#define PI 3.1415926
#define STEP 64
#define MINDIST 0.01
#define MAXDIST 2000.0
#define AA 4

struct PlotMathFunctions{
    float2 uv;
    float2 width;
    float time;
    float AAUnit;
    float3 rd;
    float3 inWP;
    float3 inOP;
    float3 lightDir;


    float sdfSphere(in float3 p, float r, float3 origin){
        return length(p-origin) - r;
    }

    float sdfRect(in float3 p, float3 b, float3 origin){
    float3 q = abs(p-origin) - b;
    return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
    }

    float map(in float3 p, float3 origin){
        // float d = sdfRect(p, 30. , origin);
        float d = sdfSphere(p, 30., origin);
        return d;
    }

    float raymarch(in float3 ro, in float3 rd, float3 inOP){
        float d = 0.0;
        
        for (int i = 0; i < STEP; i++){
            float3 p = ro + rd * d;
            float dist = map(p, inOP);
            if (dist < MINDIST || dist > MAXDIST)
                break;
            d += dist;
        }
        return d;
    }

    float3 calcNormal(in float3 p, float3 inOP){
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

            k.xyy * map (p + k.xyy * h, inOP) + 
            k.yyx * map (p + k.yyx * h, inOP) +
            k.yxy * map (p + k.yxy * h, inOP) +
            k.xxx * map (p + k.xxx * h, inOP)
        );
    }



    float4 render(float3 rd, float3 inOP, float3 inWP, float3 lightDir){
        float3 col = float3(0., 0., 0.);
        float mask = 0.0;
        float3 ro = inWP;
        
        float d = raymarch(ro, rd, inOP);
        if(d < MAXDIST){
            float3 p = ro + rd * d;
            float3 n = calcNormal(p, inOP);
            // float3 light = lightDir;
            float dif = saturate(dot(n, lightDir));
            float amb = 0.5 + 0.5 * dot(n, float3(0., 1., 0.));
            col = amb * float3(0.23, 0.23, 0.23) + dif * float3(1., 1., 1.);
            mask = 1.0;

            for (int i = 0; i < 64; i++){
                
                float dist = GetDistanceToNearestSurfaceGlobal(p + DFHackToFloat(PrimaryView.PreViewTranslation));
                if (dist < 1.){
                    // col *= 0.2;
                    col = min(col, 0.2 + amb*0.23);
                    break;
                }
                p = p + dist * lightDir;
            }
        }

        return float4(col, mask);
    }
      
    float4 mainFunc(float3 rd, float3 inOP, float3 inWP, float3 lightDir){
        float4 res;
        // for (int m = 0; m < AA; m++){
        //     for (int n = 0; n < AA; n++){
        //         float2 offset = (float2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
        //         float2 newUV = uv + offset * AAUnit;
        //         color += render(fixedUV(newUV), ro);
        //     }
        // }
       
        // color /= float(AA) * float(AA);
        res = render(rd, inOP, inWP, lightDir);
        return res;
    }
};

PlotMathFunctions PF;
float4 fragColor = PF.mainFunc(rd, inOP, inWP, lightDir);
return fragColor;