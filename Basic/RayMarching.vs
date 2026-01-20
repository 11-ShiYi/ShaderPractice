#define STEP 128
#define MinDistance 0.01
#define MaxDistance 20.0
#define AA 3


vec2 fixedUV(vec2 c){
    return 4. * (c-0.5*iResolution.xy) / min(iResolution.x, iResolution.y);
}

float sdfSphere( vec3 p, float r){
    vec3 origin = vec3(0.0, 0.1,0.);
    return length(p-origin) - r;
}

vec3 calcNormal(in vec3 p){
    const float h = 0.0001;
    const vec2 k = vec2(1, -1);
    return normalize(
        /*
        for function f(p)
            k.xyy * f(p + k.xyy * h) + 
            k.yyx * f(p + k.yyx * h) +
            k.yxy * f(p + k.yxy * h) +
            k.xxx * f(p + k.xxx * h)
        */

        k.xyy * sdfSphere(p + k.xyy * h, 0.7) + 
        k.yyx * sdfSphere(p + k.yyx * h, 0.7) +
        k.yxy * sdfSphere(p + k.yxy * h, 0.7) +
        k.xxx * sdfSphere(p + k.xxx * h, 0.7)
    );
}

float rayMarch(in vec3 ro, in vec3 rd){
    float d = 0.0;
    for (int i = 0; i < STEP; i++){
        vec3 p = ro + rd * d;
        float dist = sdfSphere( p, 0.7);
        if (dist < MinDistance || dist > MaxDistance)
            break;
        d += dist;
    }
    return d;
}


vec3 render(vec2 uv){
    vec3 col = vec3(0.);
    vec3 ro = vec3(0., 0., -1.5);
    vec3 rd = normalize(vec3(uv, 0.) - ro);
    float d = rayMarch(ro, rd);
    if (d < MaxDistance){
        vec3 p = ro + rd * d;
        vec3 n = calcNormal(p);
        vec3 light = vec3(3., 3., -2. );
        float dif = clamp(dot(n, normalize(light - p)), 0., 1.);

        float amb = 0.5 + 0.5 * dot(n, vec3(0.,1.,0.));
        col = amb * vec3(.23) + dif * vec3(1.);
    }
    
    return sqrt(col);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec3 color = vec3(0.);
    for (int m = 0; m < AA; m++){
        for (int n = 0; n < AA; n++){
            vec2 offset = (vec2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
            color += render(fixedUV(fragCoord + offset));
        }
    }
    color /= float(AA) * float(AA);

    fragColor = vec4(color, 1.);
}