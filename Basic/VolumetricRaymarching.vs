#define STEPS 100
const float MARCH_SIZE = 0.08;

mat3 m = mat3( 0.00,  0.80,  0.60,
              -0.80,  0.36, -0.48,
              -0.60, -0.48,  0.64 );
float hash( float n )
{
    return fract(sin(n)*43758.5453);
}
float noise( in vec3 x )
{
    vec3 p = floor(x);
    vec3 f = fract(x);

    f = f*f*(3.0-2.0*f);

    float n = p.x + p.y*57.0 + 113.0*p.z;

    float res = mix(mix(mix( hash(n+  0.0), hash(n+  1.0),f.x),
                        mix( hash(n+ 57.0), hash(n+ 58.0),f.x),f.y),
                    mix(mix( hash(n+113.0), hash(n+114.0),f.x),
                        mix( hash(n+170.0), hash(n+171.0),f.x),f.y),f.z);
    return res;
}

float fbm( vec3 p )
{
    p = p + 1. * 0.5 * vec3(0.1, -0.05, -0.02);
    float f;
    f  = 0.5000*noise( p ); p = m*p*2.02;
    f += 0.2500*noise( p ); p = m*p*2.03;
    f += 0.12500*noise( p ); p = m*p*2.01;
    f += 0.06250*noise( p );
    return f;
}

float sdSphere(vec3 p, float radius){
    return length(p) - radius;
}

float sdTorus(vec3 p, vec2 r){
    float x = length(p.xz) - r.x;
    return length(vec2(x, p.y)) - r.y;
}

float scene(vec3 p){
    float s1 = sdSphere(p, 1.0);
    float s2 = sdTorus(p, vec2(1.3, 0.2));
    float t = mod(iTime, 4.0);
    float distance = mix(s1, s2, clamp(t, 0.0, 1.0));
    distance = mix(distance, s1, clamp(t-2.0, 0.0, 1.));

    float f = fbm(p);

    return -distance + f;
}

vec3 raymarch(vec3 ro, vec3 rd){
    vec3 sunDir = normalize(vec3(1., 0., 0.));

    float d = .0;
    vec3 res = vec3(.0);
    float prevDen = 0.;
    for (int i = 0; i < STEPS; i++){
        vec3 p = ro + d * rd;
        float density = scene(p);
        if (density > .0) {
            float diffuse = clamp( (scene(p) - scene(p + 0.3 * sunDir)) / 0.3, 0.0, 1.0 );
            vec3 lin = vec3(.6, .6, .75) * 1.1 + 0.8 * vec3(1.0,0.6,0.3) * diffuse;

            float currentCol = density * (1.-density);
            res += currentCol * (1. - prevDen) * lin;
            prevDen += density*(1. - prevDen);
        }
        
        d += MARCH_SIZE;
    }
    return res;
}

// vec4 raymarch(vec3 rayOrigin, vec3 rayDirection) {
//   float depth = 0.0;
//   vec3 p = rayOrigin + depth * rayDirection;

//   vec4 res = vec4(0.0);

//   for (int i = 0; i < STEPS; i++) {
//     float density = scene(p);

//     // We only draw the density if it's greater than 0
//     if (density > 0.0) {
//       vec4 color = vec4(mix(vec3(1.0,1.0,1.0), vec3(0.0, 0.0, 0.0), density), density );
//       color.rgb *= color.a;
//       res += color * (1.0 - res.a);
//     }

//     depth += MARCH_SIZE;
//     p = rayOrigin + depth * rayDirection;
//   }

//   return res;
// }

void mainImage(out vec4 fragColor, in vec2 fragCoord){
    vec2 uv = 8. * (fragCoord - 0.5 * iResolution.xy) / min(iResolution.x, iResolution.y); 



    vec3 ro = vec3(0., 2., -5.);
    vec3 rd = normalize(vec3(uv, 0.) - ro);
    // vec4 res = raymarch(ro, rd);
    vec3 res = raymarch(ro, rd);
    

    fragColor = vec4(res, 1.);
}