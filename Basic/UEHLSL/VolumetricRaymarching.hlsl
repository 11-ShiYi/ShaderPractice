#define PI 3.1415926
#define STEP 100
#define MARCH_SIZE 1.0

struct CloudRaymarch{
    float2 uv;
    float time;
    float AAUnit;
    float3 rd;
    float3 inWP;
    float3 inOP;
    float3 lightDir;

    
    float hash( float n )
    {
        return frac(sin(n)*43758.5453);
    }
    float noise( in float3 x )
    {
        float3 p = floor(x);
        float3 f = frac(x);

        f = f*f*(3.0-2.0*f);

        float n = p.x + p.y*57.0 + 113.0*p.z;

        float res = lerp(lerp(lerp( hash(n+  0.0), hash(n+  1.0),f.x),
                            lerp( hash(n+ 57.0), hash(n+ 58.0),f.x),f.y),
                        lerp(lerp( hash(n+113.0), hash(n+114.0),f.x),
                            lerp( hash(n+170.0), hash(n+171.0),f.x),f.y),f.z);
        return res;
    }

    float fbm( float3 p )
    {
        float3x3 m = float3x3( 0.00,  0.80,  0.60,
              -0.80,  0.36, -0.48,
              -0.60, -0.48,  0.64 );
        p = p + 1. * 0.5 * float3(0.1, -0.05, -0.02);
        float f;
        f  = 0.5000*noise( p ); p = mul(m, p)*2.02;
        f += 0.2500*noise( p ); p = mul(m, p)*2.03;
        f += 0.12500*noise( p ); p = mul(m, p)*2.01;
        f += 0.06250*noise( p );
        return f;
    }


    float sdfSphere(in float3 p, float r, float3 origin){
        return length(p-origin) - r;
    }

    float sdfRect(in float3 p, float3 b, float3 origin){
        float3 q = abs(p-origin) - b;
        return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
    }

    float sdTorus(in float3 p, float2 r, float3 origin)
    {
        float3 q = p - origin;
        float x = length(q.xz) - r.x;
        return length(float2(x, q.y)) - r.y;
    }

    float map(in float3 p, float3 origin){
        // float d = sdfRect(p, 30. , origin);
        float d = sdfSphere(p, 30., origin);
        d = sdTorus(p, float2(30., 10.));

        float f = fbm(p);
        return -d + f;
    }

    float3 raymarch(in float3 ro, in float3 rd, float3 inOP, float3 lightDir){
        float d = 0.0;
        float3 res = .0;
        float prevDen = 0.;
        for (int i = 0; i < STEP; i++){
            float3 p = ro + rd * d;
            float density = map(p, inOP);
            if (density > 0.){
                float diffuse = clamp( (map(p, inOP) - map(p + 3. * lightDir, inOP)) / 3., 0.0, 1.0 );
                float3 lin = float3(.6, .6, .75) * 1.1 + 0.8 * float3(1.0,0.6,0.3) * diffuse;

                float3 currentCol = density * (30. - density) / 30.;
                res += currentCol * (30. - prevDen) / 30. * lin;
                prevDen += density * (30. - prevDen) / 30.;
            }
            
            d += MARCH_SIZE;
        }
        return res;
    }

     
    float3 mainFunc(float3 rd, float3 inOP, float3 inWP, float3 lightDir){
        float3 res;
        // for (int m = 0; m < AA; m++){
        //     for (int n = 0; n < AA; n++){
        //         float2 offset = (float2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
        //         float2 newUV = uv + offset * AAUnit;
        //         color += render(fixedUV(newUV), ro);
        //     }
        // }
       
        // color /= float(AA) * float(AA);
        
        float3 ro = inWP;
        res = raymarch(ro, rd, inOP, lightDir);
        return res;
    }
};

CloudRaymarch CR;
float3 fragColor = CR.mainFunc(rd, inOP, inWP, lightDir);
return fragColor;