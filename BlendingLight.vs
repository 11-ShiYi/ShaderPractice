#define STEPS 128
#define MinDistance 0.001
#define MaxDistance 20.0
#define PI 3.1415926

#define RADIANS(x) ((x) * (PI / 180.0))
#define TETRAHEDRON_DIHEDRAL_ANGLE RADIANS(70.53)
#define HEXAHEDRON_DIHEDRAL_ANGLE RADIANS(90.0)
#define OCTAHEDRON_DIHEDRAL_ANGLE RADIANS(109.47)
#define DODECAHEDRON_DIHEDRAL_ANGLE RADIANS(116.57)
#define ICOSAHEDRON_DIHEDRAL_ANGLE RADIANS(138.19)

#define TETRAHEDRON_SCHLAFLI_SYMBOL vec2(3.0, 3.0)
#define HEXAHEDRON_SCHLAFLI_SYMBOL vec2(4.0, 3.0)
#define OCTAHEDRON_SCHLAFLI_SYMBOL vec2(3.0, 4.0)
#define DODECAHEDRON_SCHLAFLI_SYMBOL vec2(5.0, 3.0)
#define ICOSAHEDRON_SCHLAFLI_SYMBOL vec2(3.0, 5.0)

#iChannel0 "file://cubemaps/Yokohama2/yokohama2_{}.jpg"

#iChannel0::Type "CubeMap"

vec2 fixedUV(vec2 c){
    return 2. * (c - 0.5 * iResolution.xy)/min(iResolution.x, iResolution.y);
}

mat2 rotate2d(float theta) {
  float s = sin(theta), c = cos(theta);
  return mat2(c, -s, s, c);
}

float cot(float x) {
	return 1.0 / tan(x);
}

vec3 rotx(vec3 p, float a) {
	float s = sin(a), c = cos(a);
	return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z);
}
vec3 roty(vec3 p, float a) {
	float s = sin(a), c = cos(a);
	return vec3(c * p.x + s * p.z, p.y, -s * p.x + c * p.z);
}
vec3 rotz(vec3 p, float a) {
	float s = sin(a), c = cos(a);
	return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z);
}

float getInradius(vec2 pq, float diha) {
	float tn = tan(diha * 0.5);
	float a = 2.0 * 0.2 / (tan(PI / pq.y) * tn);
	float r = 0.5 * a * cot(PI / pq.x) * tn;

	return r;
}

float tetrahedron(vec3 p) {
	float diha = -RADIANS(180.0 - 70.53); // 180 - "Dihedral angle"
	float tria = -RADIANS(60.0); // triangle angle
	float inra = getInradius(TETRAHEDRON_SCHLAFLI_SYMBOL, TETRAHEDRON_DIHEDRAL_ANGLE);

	float d = p.x - inra;

	p = rotz(p, diha);
	d = max(d, p.x - inra);

	p = rotx(p, tria);
	p = rotz(p, diha);

	d = max(d, p.x - inra);

	p = rotx(p, -tria);
	p = rotz(p, diha);
	d = max(d, p.x - inra);

	return d;
}

float dodecahedron(vec3 p) {
	float d = -1e5;

	float inra = getInradius(DODECAHEDRON_SCHLAFLI_SYMBOL, DODECAHEDRON_DIHEDRAL_ANGLE);

	for (float i = 0.0; i <= 4.0; i++) {
		p = roty(p, 0.81); // 46.40958 degrees
		p = rotx(p, 0.759); // 43.48750 degrees
		p = rotz(p, 0.3915); // 22.43130 degrees

		d = max(d, max(p.x - inra, -p.x - inra));
	}

	p = roty(p, 0.577); // 33.05966 degrees
	p = rotx(p, -0.266); // -15.24068 degrees
	p = rotz(p, -0.848); // -48.58682 degrees

	d = max(d, max(p.x - inra, -p.x - inra));

	return d;
}

float sdBox( vec3 p, vec3 b )
{
  vec3 q = abs(p) - b;
  return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float sdScene( vec3 p){
    float d = sdBox(p, vec3(0.2));
    d = dodecahedron(p);
    return d;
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

        k.xyy * sdScene(p + k.xyy * h) + 
        k.yyx * sdScene(p + k.yyx * h) +
        k.yxy * sdScene(p + k.yxy * h) +
        k.xxx * sdScene(p + k.xxx * h)
    );
}

float rayMarch(in vec3 ro, in vec3 rd, float inside){
    float d = 0.;
    for (int i=0; i<STEPS; i++){
        vec3 p = ro + d * rd;
        float dist = sdScene(p) * inside;
        if (dist < MinDistance || dist > MaxDistance){
            break;
        }
        d += dist;
    }
    return d;
}

mat3 camera(vec3 cameraPos, vec3 lookAtPoint) {
  vec3 cd = normalize(lookAtPoint - cameraPos);
  vec3 cr = normalize(cross(vec3(0, 1, 0), cd));
  vec3 cu = normalize(cross(cd, cr));

  return mat3(-cr, cu, -cd);
}

mat3 setCamera(vec3 ro, vec3 target){
    vec3 z = normalize(target - ro);
    vec3 up = vec3(0., 1., 0.);
    vec3 x = normalize(cross(z, up));
    vec3 y = normalize(cross(x,z));
    return mat3(x, y, z);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord){
    // vec3 color = vec3(0.);

    vec2 uv = fixedUV(fragCoord);
    vec2 mouseUV = iMouse.xy / iResolution.xy;

    vec3 ro = vec3(0., 0., 1.);

    float cameraRadius = 0.5;
    ro.yz = ro.yz * cameraRadius * rotate2d(mix(-PI/2., PI/2., mouseUV.y));
    ro.xz = ro.xz * rotate2d(mix(-PI, PI, mouseUV.x));

    // mat3 cam = camera(ro, vec3(0.));
    mat3 cam = setCamera(ro, vec3(0.));
    vec3 rd = cam * normalize(vec3(uv, 1));

    vec3 color = texture(iChannel0, rd).rgb;

    float d = rayMarch(ro, rd, 1.);

    if (d < MaxDistance){
        vec3 light = vec3(-2., 2.5, 1.);
        float IOR = 1.45;
        vec3 p = ro + rd * d;
        vec3 n = calcNormal(p);

        vec3 pEnter = p - n * 0.001 * 3.;

        vec3 reflectionV = reflect(rd, n);
        vec3 rdIn = refract(rd, n, 1./IOR);
        
        float dIn = rayMarch(pEnter, rdIn, -1.);
        vec3 pExit = pEnter + dIn * rdIn;
        vec3 nExit = -1. * calcNormal(pExit);

        vec3 rdOut = vec3(0.);
        vec3 reflTex = vec3(0.);
        float abbr = 0.01;

        rdOut = refract(rdIn, nExit, IOR-abbr);
        if (dot(rdOut, rdOut) == 0.){
            rdOut = reflect(rdIn, nExit);
        }
        reflTex.r = texture(iChannel0, rdOut).r;

        rdOut = refract(rdIn, nExit, IOR);
        if (dot(rdOut, rdOut) == 0.){
            rdOut = reflect(rdIn, nExit);
        }
        reflTex.g = texture(iChannel0, rdOut).g;

        rdOut = refract(rdIn, nExit, IOR+abbr);
        if (dot(rdOut, rdOut) == 0.){
            rdOut = reflect(rdIn, nExit);
        }
        reflTex.b = texture(iChannel0, rdOut).b;

        // float dif = clamp(dot(n, normalize(light - p)), 0., 1.);
        // float amb = 0.6 + 0.4 * dot(n, vec3(0.,1.,0.));
        
        // color = amb + dif * vec3(7.);

        float density = log2(1.3);
        float opticDist = exp(-dIn * density);
        color = opticDist * reflTex;

        float fresnel = 1. - pow(dot(n, normalize(ro)), 5.);
        color = mix(color, texture(iChannel0, reflectionV).rgb, fresnel);
        //color = n * 0.5 +.5;

    }

    fragColor = vec4(color, 1.);
}