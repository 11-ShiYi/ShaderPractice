#define STEP 300
#define EPSILON 0.001
#define MAX_DIST 1000.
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

vec3 noise(vec2 pos){
    vec2 i = floor(pos);
    vec2 f = fract(pos);
    vec2 u = f * f * (3.0 - 2.0 * f);

    /* 
    derivative of the noise
    vec2 du = 6. * f * (1. - f); 
    using u instead of f in the derivative expression is more consistent with the noise function
    and gives better results
    */
    vec2 du = 6. * u * (1. - u);

    float a = hash12(i);
    float b = hash12(i + vec2(1., 0.));
    float c = hash12(i + vec2(0., 1.));
    float d = hash12(i + vec2(1., 1.));

    /*
    noise.x bilinear interpolation
    noise.yz derivative of the noise
    */ 
    return vec3(
        mix( mix(a, b, u.x), mix(c, d, u.x), u.y ),
        (-a + b + (a - b - c + d) * u.y) * du.x,
        (-a + c + (a - b - c + d) * u.x) * du.y
        );
}

mat2 rotate = mat2(.6, -.8, .8, .6);

float ground(vec2 p){
    p *= 0.003;
    float res = 0.;
    float k = 1.;
    vec2 d = vec2(0.);

    for (int i = 0; i < 8; i++){
        vec3 n = noise(p);
        d += n.yz;
        res += k * n.x / (1. + dot(d, d));
        p = rotate * p * 2.;
        k *= 0.5;

    }
    return res * 120.;
}

float groundH(vec2 p){
    p *= 0.003;
    float res = 0.;
    float k = 1.;
    vec2 d = vec2(0.);

    for (int i = 0; i < 16; i++){
        vec3 n = noise(p);
        d += n.yz;
        res += k * n.x / (1. + dot(d, d));
        p = rotate * p * 2.;
        k *= 0.5;

    }
    return res * 120.;
}

float groundL(vec2 p){
    p *= 0.003;
    float res = 0.;
    float k = 1.;
    vec2 d = vec2(0.);

    for (int i = 0; i < 3; i++){
        vec3 n = noise(p);
        d += n.yz;
        res += k * n.x / (1. + dot(d, d));
        p = rotate * p * 2.;
        k *= 0.5;

    }
    return res * 120.;
}

float rayMarch(vec3 ro, vec3 rd, float tmin, float tmax){
    float d = tmin;
    for (int i = 0; i < STEP; i++){
        vec3 p = ro + d * rd;
        float h = p.y - ground(p.xz);
        if (h < EPSILON * d || h > tmax){
            break;
        }
        d += 0.4 * h;
    }
    return d;
}

float softshadow(vec3 ro, vec3 rd, float dis){
    float res = 1.;
    float minStep = clamp(0.01 * dis, 0.5, 50.0);
    float t = 0.001;
    for(int i=0; i<80; i++){
        vec3 p = ro + rd * t;
        float h = p.y - ground(p.xz);
        res = min(res, h*8./t);
        if (h < 0.001 || p.y > 200.)
            break;
        t += max(minStep, h);
    }

    return clamp(res, 0., 1.);
}

vec3 calcNormal(vec3 p, float d){
    vec2 h = vec2(max(4., d) * 0.0028, 0.);
    return normalize(vec3(
        groundH(p.xz - h.xy) - groundH(p.xz + h.xy),
        2. * h.x,
        groundH(p.xz - h.yx) - groundH(p.xz + h.yx)
    ));
}

mat3 setCamera(vec3 ro, vec3 target){
    vec3 z = normalize(target - ro);
    vec3 up = vec3(0., 1., 0.);
    vec3 x = normalize(cross(z, up));
    vec3 y = normalize(cross(x,z));
    return mat3(x, y, z);
}


float fbm(vec2 p){
    float res = 0.;
    float fac = 1.;
    for (int i = 0; i < 4; i++){
        fac *= 0.5;
        res += noise(p).x * fac;
        p *= rotate * 2.;
    }
    return res;
}

vec3 render(vec2 uv){
    vec2 mouseUV = 2. * (iMouse.xy - .5 * iResolution.xy) / min(iResolution.x, iResolution.y);
    float radius = 300.;
    float angle = 0.02 * iTime;
    // angle = PI / 2.;

    vec2 pos2d = vec2(radius * cos(angle), radius * sin(angle));
    float h = groundL(pos2d) + 25.;
    vec3 ro = vec3(pos2d.x, h, pos2d.y);
    if (iMouse.z > 0.){
        ro = vec3(0., h, radius);
        ro.yz = rotate2d(mix(PI / 6., PI / 4., mouseUV.y)) * ro.yz;
        ro.xz = rotate2d(mix(-PI, PI, mouseUV.x)) * ro.xz;
    }

    vec3 target = vec3(radius * sin(angle + 0.01), h, radius * cos(angle + 0.01));
    mat3 cam = setCamera(ro, target);
    float fl = 1.;
    vec3 rd = normalize(cam * vec3(uv, fl));

    // optimization
    float tmin = 0.01;
    float tmax = MAX_DIST;
    float maxh = 600.;
    float tp = (maxh - ro.y) / rd.y;
    if (tp > 0.){
        if (rd.y > 0.)
            tmax = min(tp, tmax);
        else
        // there are no obstructions in front of the ro
            tmin = max(tp, tmin);
    }
        
    
    float d = rayMarch(ro, rd, tmin, tmax);
    // sun
    vec3 sunlight = normalize(vec3(.8, .5, -0.2));
    float sundot = clamp(dot(rd, sunlight), 0., 1.);
    vec3 skyboxColor = vec3(0.3, 0.5, 0.75) - rd.y * rd.y * 0.5;

    vec3 col = vec3(0.);
    if (d < tmax){
        vec3 p = ro + rd * d;
        vec3 n =  calcNormal(p, d);

        // vec3 baseColor = vec3(.67, .57, .44);
        vec3 baseColor = mix(vec3(0.08, 0.05, 0.03), vec3(0.1, 0.09, 0.08), noise(p.xz * 0.01).x);
        float r = noise(p.xz * 0.03).x;
        vec3 lin = vec3(0.);

        // rocks
        col = (r * 0.25 + 0.75) * 0.9 * baseColor;
        col = mix(col, vec3(0.09, 0.06, 0.03) * (0.5 * r + 0.5), smoothstep(0.7, 0.9, n.y));
        col = mix(col, vec3(0.045, 0.045, 0.015)* (0.25 + 0.75 * r), smoothstep(0.9, 1., n.y));
        col *= 0.1 + 1.8 * sqrt(fbm(p.xz * 0.04) * fbm(p.xz * 0.005));

        // snow
        float h = smoothstep(55., 120., p.y + 35.* fbm(0.01 * p.xz));
        float e = smoothstep(1. - 0.5 * h, 1.- 0.1 * h, n.y);
        float o = 0.3 + 0.7 * smoothstep(0., 1., n.y + h * h);
        float s = e * o * h;

        col = mix(col, col + 0.3 * vec3(0.62, 0.65,.7), s);

        float diff = clamp(dot(sunlight, n), 0., 1.);
        float sh = softshadow(p + 0.5 * sunlight, sunlight, d);
        float amb = clamp(0.5 + 0.5 * n.y, 0., 1.);
        float bac = clamp(0.2 + 0.8 * dot(vec3(-sunlight.x, 0., sunlight.z), n), 0., 1.);
        
        lin += diff * vec3(8., 5., 3.)* vec3(sh, sh * sh * 0.5 + 0.5 * sh, sh * sh * 0.8 + 0.2 * sh) ;
        lin += amb * vec3(.4, .6, 1.) * 1.2;
        lin += bac * vec3(0.4, 0.5, 0.6);

        col *= lin;

        //specular
        vec3 hal = normalize( sunlight - rd ); // half-angle
        col += vec3(7., 5., 3.) * (0.7 + 0.3  * s) * diff * sh
            * (0.04 + 0.96 * pow(clamp(1. + dot(hal, rd), 0., 1.), 5.))
            * pow(clamp(dot(hal, n), 0., 1.), 16.) ;

        //fog
        col = mix(col, .65 * vec3(.5, .75, 1.0), 1. - exp(-0.02 * pow( 0.02 * d, 1.5)));

    }else{
        // sky
        col = skyboxColor;
        col  = mix( col,  0.85 * vec3(.7, .75, .85) , pow(1. - max(rd.y, 0.), 4.0) );
        // sun
        col += 0.25 * vec3(1., 0.7, 0.4) * pow(sundot, 5.);
        col += 0.25 * vec3(1., 0.8, 0.6) * pow(sundot, 64.);
        col += 0.2 * vec3(1., 0.8, 0.6) * pow(sundot, 512.);
        // clouds
        float cloudHeight = 400.;
        vec2 cloudUV = ro.xz + (cloudHeight - ro.y) / rd.y * rd.xz;
        vec3 clouds = .6 * vec3(1., .95, 1.) * smoothstep(.4, .78, fbm(.005 * cloudUV));
        col += mix(vec3(0.), clouds, clamp(0.2, 1., rd.y));
    }
    // return sqrt(col);

    // sun scatter
    col += 0.3 * vec3(1., 0.7,  0.3) * pow(sundot, 8.);

    return col;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord){
    vec2 uv = fixUV(fragCoord);
    
    vec3 col = render(uv);
    
    fragColor = vec4(1. - exp(-col * 2.), 1.);
}