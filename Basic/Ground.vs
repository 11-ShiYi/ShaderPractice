#define STEP 300
#define EPSILON 0.001
#define MAX_DIST 200.
#define PI 3.1415926

mat2 rotate2d(float theta){
    float c = cos(theta);
    float s = sin(theta);
    return mat2(
        vec2(c, -s),
        vec2(s, c)
    );
}

vec2 fixUV(vec2 c){
    return 2. * (c - 0.5 * iResolution.xy) / min(iResolution.x, iResolution.y);
}

/*
sin hash is inconsistent on GPU
replace random() with hash12()
*/

// 1 out, 2 in...
float hash12(vec2 p){
    vec3 p3  = fract(vec3(p.xyx) * .1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float random(vec2 pos){
    return abs(fract(16543.564 * sin(dot(pos, vec2(12.55, 56.33)))));
}

float noise(vec2 pos){
    vec2 i = floor(pos);
    vec2 f = fract(pos);
    vec2 u = f * f * (3.0 - 2.0 * f);

    float a = hash12(i);
    float b = hash12(i + vec2(1., 0.));
    float c = hash12(i + vec2(0., 1.));
    float d = hash12(i + vec2(1., 1.));

    return mix( mix(a, b, u.x), mix(c, d, u.x), u.y );
}

float ground(vec2 p){
    return 2. * noise(p);
}

float rayMarch(vec3 ro, vec3 rd){
    float d = 0.;
    for (int i = 0; i < STEP; i++){
        vec3 p = ro + d * rd;
        float h = p.y - ground(p.xz);
        if (h < EPSILON * d || h > MAX_DIST){
            break;
        }
        d += 0.2 * h;
    }
    return d;
}

vec3 calcNormal(vec3 p){
    const vec2 h = vec2(1e-5, 0.);
    return normalize(vec3(
        ground(p.xz + h.xy) - ground(p.xz - h.xy),
        2. * h.x,
        ground(p.xz + h.yx) - ground(p.xz - h.yx)
    ));
}

mat3 setCamera(vec3 ro, vec3 target){
    vec3 z = normalize(target - ro);
    vec3 up = vec3(0., 1., 0.);
    vec3 x = cross(z, up);
    vec3 y = cross(x,z);
    return mat3(x, y, z);
}

vec3 render(vec2 uv){
    vec2 mouseUV = 2. * (iMouse.xy - .5 * iResolution.xy) / min(iResolution.x, iResolution.y);
    float radius = 10.;
    float speed = 0.5;
    vec3 ro = vec3(radius * cos(speed * iTime), 5., radius * sin(speed * iTime));
    if (iMouse.z > 0.){
        ro = vec3(0., 5., 10.);
        ro.yz = rotate2d(mix(0., PI / 6., mouseUV.y)) * ro.yz;
        ro.xz = rotate2d(mix(-PI, PI, mouseUV.x)) * ro.xz;
    }

    vec3 target = vec3(0., 0., 0.);
    mat3 cam = setCamera(ro, target);
    float fl = 1.;
    vec3 rd = normalize(cam * vec3(uv, fl));
    
    float d = rayMarch(ro, rd);

    vec3 col = vec3(0.);
    if (d < MAX_DIST){
        vec3 p = ro + rd * d;
        vec3 n =  calcNormal(p);

        vec3 diffColor = vec3(.8, .8, .2);
        col =  0.8 * diffColor * dot(n, vec3(0., 1., 0.));

    }
    return sqrt(col);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord){
    vec2 uv = fixUV(fragCoord);
    
    vec3 col = render(uv);
    
    fragColor = vec4(col, 1.);
}