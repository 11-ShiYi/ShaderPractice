#define STEP 128
#define MinDistance 0.01
#define MaxDistance 200.0
#define AA 3
#define PI 3.1415926

const vec3 COLOR_RED = vec3(1., 0., 0.);
const vec3 COLOR_YELLO = vec3(1., 1., 0.);
const vec3 COLOR_GRID = vec3(1.5);

struct Surface{
    float sd;
    vec3 col;
};

vec2 fixedUV(vec2 c){
    return 4. * (c-0.5*iResolution.xy) / min(iResolution.x, iResolution.y);
}

vec2 tri( in vec2 x )
{
    vec2 h = fract(x*.5)-.5;
    return 1.-2.*abs(h);
}

float checkersGrad( in vec2 uv, in vec2 ddx, in vec2 ddy )
{
    vec2 w = max(abs(ddx), abs(ddy)) + 0.01;    // filter kernel
    vec2 i = (tri(uv+0.5*w)-tri(uv-0.5*w))/w;   // analytical integral (box filter)
    return 0.5 - 0.5*i.x*i.y;                   // xor pattern
}

float sdfSphere( vec3 p, vec3 origin, float r){
    return length(p-origin) - r;
}

float sdfRect(in vec3 p, vec3 b, vec3 origin){
    p = p - origin;
    vec3 q = abs(p) - b;
    return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float sdfPlane(in vec3 p){
    return p.y+0.7;
}

float opUnion(float d1, float d2){
    return min(d1, d2);
}

Surface opUnion(Surface d1, Surface d2){
    if (d2.sd < d1.sd) return d2;
    return d1;
}

float opIntersection(float d1, float d2){
    return max(d1, d2);
}

Surface opIntersection(Surface d1, Surface d2){
    if (d2.sd < d1.sd) return d1;
    return d2;
}

float opSubtraction(float d1, float d2){
    return max(-d1, d2);
}

Surface opSubtraction(Surface d1, Surface d2){
    if (-d1.sd > d2.sd) return Surface(-d1.sd, d1.col);
    return d2;
}

Surface opSmoothUnion(Surface d1, Surface d2, float k) {
    Surface s;
    float h = clamp(0.5 + 0.5 * (d2.sd - d1.sd) / k, 0.0, 1.0);
    s.sd = mix(d2.sd, d1.sd, h) - k * h * (1.0 - h);
    s.col = mix(d2.col, d1.col, h) - k * h * (1.0 - h);
    return s;
}

Surface opSmoothIntersection(Surface d1, Surface d2, float k) {
    Surface s;
    float h = clamp( 0.5 - 0.5*(d2.sd - d1.sd)/k, 0.0, 1.0 );
    s.sd = mix( d2.sd, d1.sd, h ) + k*h*(1.0-h);
    s.col = mix( d2.col, d1.col, h ) + k*h*(1.0-h);
    return s;
}

Surface opSmoothSubtraction(Surface d1, Surface d2, float k){
    Surface s;
    float h = clamp( 0.5 - 0.5*(d2.sd + d1.sd)/k, 0.0, 1.0 );
    s.sd = mix( d2.sd, -d1.sd, h ) + k*h*(1.0-h);
    s.col = mix( d2.col, d1.col, h ) + k*h*(1.0-h);
    return s;
}

vec3 opSymX(vec3 p){
    p.x = abs(p.x);
    return p;
}

vec3 opSymXZ(vec3 p){
    p.xz = abs(p.xz);
    return p;
}

vec3 opRep(vec3 p, vec3 c){
    vec3 q = mod(p + 0.5 * c, c) -0.5 * c;
    return q;
}

vec3 opRepLim(vec3 p, vec3 c, vec3 l){
    vec3 q = p-c*clamp(round(p/c),-l,l);
    return q;
}

float opDisplace(vec3 p, float d1){
    float d2 = sin(p.x) * sin(p.y) *sin(p.z) * cos(iTime) ;
    return d1 + d2;
}

Surface opDisplace(vec3 p, Surface d1){
    Surface s;
    float h = 0.2  * cos(iTime);
    s.sd = h + d1.sd;
    s.col = d1.col;
    return s;
}

Surface map(vec3 p){
    // float d = sdfSphere(p, 0.7);
    // float d = sdfRect(p, vec3(0.4 + 0.2*cos(iTime), 0.3 + 0.2*sin(iTime) ,0.4));

    // d = min(d, sdfPlane(p));

    Surface plane = Surface(sdfPlane(p), COLOR_GRID);
    // p = opRepLim(p, vec3(6.), vec3(1., 0. ,2.));
    Surface sphere = Surface(sdfSphere(p, vec3(1., 0.1,1.), 1.), COLOR_RED);
    Surface box = Surface(sdfRect(p, vec3(0.5), vec3(3., 0., 0)), COLOR_YELLO);
    Surface sphere2 = Surface(sdfSphere(p, vec3(-0.7, 0.1,0.), 0.7), COLOR_YELLO);

    // Surface res = opSmoothSubtraction(sphere, sphere2, 0.2);
    // Surface res = opSubtraction(sphere, sphere2);
    Surface res = opDisplace(p, sphere);
    res = opUnion(plane, res);
    res = opUnion(res, box);
    return res;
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

        k.xyy * map(p + k.xyy * h).sd + 
        k.yyx * map(p + k.yyx * h).sd +
        k.yxy * map(p + k.yxy * h).sd +
        k.xxx * map(p + k.xxx * h).sd
    );
}

Surface rayMarch(in vec3 ro, in vec3 rd){
    float d = 0.0;
    Surface co;
    for (int i = 0; i < STEP; i++){
        vec3 p = ro + rd * d;
        co = map(p);
        float dist = co.sd;
        if (dist < MinDistance || dist > MaxDistance)
            break;
        d += dist;
    }
    co.sd = d;
    return co;
}

mat3 setCamera(vec3 target, vec3 ro, float cameraRotation){
    vec3 z = normalize(target - ro);
    vec3 cp = vec3(sin(cameraRotation), cos(cameraRotation), 0.);
    vec3 x = cross(z, cp);
    vec3 y = cross(x,z);
    return mat3(x, y, z);
}

float softshadow(vec3 ro, vec3 rd, float k){
    float res = 1.0;
    float ph = 1e20;
    float t = MinDistance;
    for( int i=0; i<STEP && t<MaxDistance; i++ )
    {
        float h = map(ro + rd*t).sd;
        if( h<0.001 )
            return 0.0;
        float y = h*h/(2.0*ph);
        float d = sqrt(h*h-y*y);
        res = min( res, d/(k*max(0.0,t-y)) );
        ph = h;
        t += h;
    }
    return res;
}


vec3 render(in vec2 uv, vec2 px, vec2 py){
    // vec3 ro = vec3(2.*cos(iTime), 0., 2.* sin(iTime)); // camera position
    vec3 ro = vec3(0.,3., 5.);
    if(iMouse.z > 0.01){
        float theta = iMouse.x / iResolution.x * 2. * PI;
        ro = vec3(5.*cos(theta), 3. * (-3.*iMouse.y/iResolution.y + 1.), 5.*sin(theta));
    }

    mat3 cam = setCamera(vec3(0, 0., 0), ro, 0.);
    
    float fl = 2.;
    vec3 rd = cam * normalize(vec3(uv, fl)); 

    Surface res = rayMarch(ro, rd);

    vec3 bg = vec3(0.41, 0.83, 0.96);
    vec3 col = bg - rd.y * vec3(0.5); 
    if (res.sd < MaxDistance){
        vec3 p = ro + rd * res.sd;
        vec3 n = calcNormal(p);
        vec3 light = vec3(-2., 2.5, 1.);
        float dif = clamp(dot(n, normalize(light - p)), 0., 1.);

        p += 0.01 * n;
        dif *= softshadow(p, normalize(light - p), 0.1);

        float amb = 0.5 + 0.5 * dot(n, vec3(0.,1.,0.));

        vec3 color = res.col;
        // if (res.y > 1.9 && res.y < 2.1) {
        //     color = vec3(1., 0., 0.);
        // } else if (res.y > 3.4 && res.y < 4.1){
        //     // plane
        //     // color = mix(vec3(0.0), vec3(0.23), mod(floor(p.x) + floor(p.z), 2.0));

        //     vec3 rdx = normalize(cam * vec3(px, fl));
        //     vec3 rdy = normalize(cam * vec3(py, fl));
        //     vec3 ddx = ro.y * (rd/rd.y - rdx/rdx.y);
        //     vec3 ddy = ro.y * (rd/rd.y - rdy/rdy.y);
        //     float grid = checkersGrad(p.xz, ddx.xz, ddy.xz);
        //     color = vec3(.1) + vec3(.2) * grid;

        // }else if (res.y > 2.3 && res.y < 3.4){
        //     color = vec3(0.93, 0.97, 0.33);
        // }else if (res.y > -0.1 && res.y < 1.1){
        //     color = mix(vec3(1., 0., 0.), vec3(1., 1., 0.), res.y);
        // }

        if (color.x > 1. && color.y > 1. && color.z > 1.){
            vec3 rdx = normalize(cam * vec3(px, fl));
            vec3 rdy = normalize(cam * vec3(py, fl));
            vec3 ddx = ro.y * (rd/rd.y - rdx/rdx.y);
            vec3 ddy = ro.y * (rd/rd.y - rdy/rdy.y);
            float grid = checkersGrad(p.xz, ddx.xz, ddy.xz);
            color = vec3(.1) + vec3(.2) * grid;
        }

        col = amb * color + dif * vec3(.7);
    }
    
    return sqrt(col);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec3 color = vec3(0.0);
    for (int m = 0; m < AA; m++){
        for (int n = 0; n < AA; n++){
            vec2 offset = (vec2(float(m), float(n)) - 0.5 * float(AA))/float(AA) * 2.;
            
            // filtering the checkerboard pattern
            vec2 px = fixedUV(fragCoord + vec2(1., 0.) + offset);
            vec2 py = fixedUV(fragCoord + vec2(0., 1.) + offset);
            color += render(fixedUV(fragCoord + offset), px, py);
        }
    }
    color /= float(AA) * float(AA);

    fragColor = vec4(color, 1.);
}