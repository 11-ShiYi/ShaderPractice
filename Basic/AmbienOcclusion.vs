#define STEP 128
#define MinDistance 0.01
#define MaxDistance 200.0
#define AA 3
#define PI 3.1415926


vec2 fixedUV(vec2 c){
    return 4. * (c-0.5*iResolution.xy) / min(iResolution.x, iResolution.y);
}

mat2 rotate2d(float theta){
    float s = sin(theta), c = cos(theta);
    return mat2(c, -s, s, c);
}

float sdfSphere( vec3 p, float r){
    vec3 origin = vec3(0.0, 0.,0.);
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

vec2 opU(vec2 a, vec2 b){
    return (a.x < b.x)? a: b;
}

vec2 map(vec3 p){
    // float d = sdfSphere(p, 0.7);
    // float d = sdfRect(p, vec3(0.4 + 0.2*cos(iTime), 0.3 + 0.2*sin(iTime) ,0.4));

    // d = min(d, sdfPlane(p));

    vec2 plane = vec2(sdfPlane(p), 1.);
    vec2 sphere = vec2(sdfSphere(p, 0.7), 2.);
    vec2 box = vec2(sdfRect(p, vec3(0.5), vec3(2., 0., 0)), 3.);

    vec2 res = opU(plane, sphere);
    res = opU(res, box);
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

        k.xyy * map(p + k.xyy * h).x + 
        k.yyx * map(p + k.yyx * h).x +
        k.yxy * map(p + k.yxy * h).x +
        k.xxx * map(p + k.xxx * h).x
    );
}

vec2 rayMarch(in vec3 ro, in vec3 rd){
    float d = 0.0;
    vec2 res = vec2(-1.);
    for (int i = 0; i < STEP; i++){
        vec3 p = ro + rd * d;
        res = map(p);
        float dist = res.x;
        if (dist < MinDistance || dist > MaxDistance)
            break;
        d += dist;
    }
    res.x = d;
    return res;
}

mat3 setCamera(vec3 target, vec3 ro, float cameraRotation){
    vec3 z = normalize(target - ro);
    vec3 cp = vec3(sin(cameraRotation), cos(cameraRotation), 0.);
    vec3 x = cross(z, cp);
    vec3 y = cross(x,z);
    return mat3(x, y, z);
}

mat3 camera(vec3 cameraPos, vec3 lookAtPoint){
    vec3 cd = normalize(lookAtPoint - cameraPos); // camera direction
    vec3 cr = normalize(cross(vec3(0, 1, 0), cd)); // camera right
    vec3 cu = normalize(cross(cd, cr)); // canera up

    return mat3(-cr, cu, -cd);
}

float softshadow(vec3 ro, vec3 rd, float k){
    float res = 1.0;
    float ph = 1e20;
    float t = MinDistance;
    for( int i=0; i<STEP && t<MaxDistance; i++ )
    {
        float h = map(ro + rd*t).x;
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

float calcAO(vec3 p, vec3 n){
    float occ = 0.;
    float sca = 1.0;
    for (int i = 0; i < 5; i++){
        float h = 0.01 + 0.03 * float(i);
        float d = map(p + n * h).x;
        occ += (h - d) * sca;
        sca *= .95;
        if (occ > 0.35) break;
    }
    return clamp(1. - 3. * occ, 0., 1.);
}

float calcAO2(vec3 n){ // only for ao between plane and object
    return 0.5 + 0.5 * n.y;
}

vec3 render(in vec2 uv, vec2 px, vec2 py){
    // vec3 ro = vec3(2.*cos(iTime), 0., 2.* sin(iTime)); // camera position
    vec3 ro = vec3(0.,1., 2.);
    vec3 lp = vec3(0., 0., 0.);

    if(iMouse.z > 0.01){
        float theta = iMouse.x / iResolution.x * 2. * PI;
        ro = vec3(2.*cos(theta), 1., 2.*sin(theta));

        vec2 mouseUV = iMouse.xy/iResolution.xy;
        float cameraRadius = 2.0;
        ro.yz = ro.yz * cameraRadius * rotate2d(mix(0., PI/2., mouseUV.y));
        ro.xz = ro.xz * rotate2d(mix(-PI, PI, mouseUV.x)) + vec2(lp.x, lp.z);
    }

    // mat3 cam = setCamera(vec3(0, 0., 0), ro, 0.);
    mat3 cam = camera(ro, lp);
    
    float fl = 1.;
    vec3 rd = cam * normalize(vec3(uv, -fl)); 

    vec2 res = rayMarch(ro, rd);

    vec3 bg = vec3(0.41, 0.83, 0.96);
    vec3 col = bg - rd.y * vec3(0.5);
    if (res.x < MaxDistance){
        vec3 p = ro + rd * res.x;
        vec3 n = calcNormal(p);
        vec3 light = vec3(-2., 2.5, 1.);
        float dif = clamp(dot(n, normalize(light - p)), 0., 1.);

        p += 0.01 * n;
        dif *= softshadow(p, normalize(light - p), 0.1);

        float amb = 0.5 + 0.5 * dot(n, vec3(0.,1.,0.));

        vec3 color = vec3(0.0);
        if (res.y > 1.9 && res.y < 2.1) {
            color = vec3(1., 0., 0.);
        } else if (res.y > 0.9 && res.y < 1.1){
            // plane
            // color = mix(vec3(0.0), vec3(0.23), mod(floor(p.x) + floor(p.z), 2.0));

            vec3 rdx = normalize(cam * vec3(px, -fl));
            vec3 rdy = normalize(cam * vec3(py, -fl));
            vec3 ddx = ro.y * (rd/rd.y - rdx/rdx.y);
            vec3 ddy = ro.y * (rd/rd.y - rdy/rdy.y);
            float grid = checkersGrad(p.xz, ddx.xz, ddy.xz);
            color = vec3(.1) + vec3(.2) * grid;

        }else if (res.y > 2.3 && res.y < 3.4){
            color = vec3(0.93, 0.97, 0.33);
        }

        col = amb * color + dif * vec3(.7);

        float ao = calcAO(p, n);
        col *= ao;
        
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