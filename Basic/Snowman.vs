const int MAX_MARCHING_STEPS = 255;
const float MIN_DIST = 0.0;
const float MAX_DIST = 100.0;
const float PRECISION = 0.001;
const float EPSILON = 0.0005;
const float PI = 3.14159265359;
const float SPEED = 4.;
const vec3 COLOR_BACKGROUND = vec3(.741, .675, .82);
const vec3 COLOR_AMBIENT = vec3(0.0, 0.20, 0.8) * 0.3;
const vec3 COLOR_BODY = vec3(1.15);
const vec3 COLOR_EYE = vec3(0);
const vec3 COLOR_NOSE = vec3(0.8, 0.3, 0.1);
const vec3 COLOR_ARM = vec3(0.2);
const vec3 COLOR_HAT = vec3(0.4);

struct Surface {
  float sd; //signed distance
  vec3 col; // diffuse color
};

mat3 rotateZ(float theta) {
  float c = cos(theta);
  float s = sin(theta);
  return mat3(
    vec3(c, -s, 0),
    vec3(s, c, 0),
    vec3(0, 0, 1)
  );
}

mat3 wiggle() {
  return rotateZ(mix(-0.01, 0.01, cos(iTime * SPEED)));
}

mat2 rotate2d(float theta) {
  float s = sin(theta), c = cos(theta);
  return mat2(c, -s, s, c);
}

float sdSphere(vec3 p, float r, vec3 offset) {
  return length(p - offset) - r;
}

float sdCone(vec3 p, vec2 c, float h, vec3 offset) {
  p -= offset;
  float q = length(p.xy);
  return max(dot(c.xy, vec2(q, p.z)), -h - p.z);
}

float sdCapsule(vec3 p, vec3 a, vec3 b, float r, vec3 offset) {
  p -= offset;
  vec3 pa = p - a, ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h) - r;
}

float sdCappedCylinder( vec3 p, float h, float r, vec3 offset ){
  p -= offset;
  vec2 d = abs(vec2(length(p.xz),p.y)) - vec2(r,h);
  return min(max(d.x,d.y),0.0) + length(max(d,0.0));
}

float opUnion(float d1, float d2) {
  return min(d1, d2);
}

Surface opUnion(Surface d1, Surface d2){
  if (d2.sd < d1.sd) return d2;
  return d1;
}

Surface opSmoothUnion(Surface d1, Surface d2, float k) {
  Surface s;
  float h = clamp(0.5 + 0.5 * (d2.sd - d1.sd) / k, 0.0, 1.0);
  s.sd = mix(d2.sd, d1.sd, h) - k * h * (1.0 - h);
  s.col = mix(d2.col, d1.col, h) - k * h * (1.0 - h);
  return s;
}

vec3 opFlipX(vec3 p){
  p.x *= -1.;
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

Surface sdFloor(vec3 p){
  float snowFloor = p.y + 2.;
  vec3 snowFloorCol = vec3(1.);
  return Surface(snowFloor, snowFloorCol);
}

Surface sdBody(vec3 p){
  Surface bottomSnowball = Surface(sdSphere(p, 1., vec3(0., -1., 0.)), COLOR_BODY);
  Surface topSnowball = Surface(sdSphere(p, 0.75, vec3(0., 0.5, 0.)), COLOR_BODY);
  return opSmoothUnion(bottomSnowball, topSnowball, 0.2);
}

Surface sdArm(vec3 p) {
  float mainBranch = sdCapsule(p, vec3(0., 0.5, 0.), vec3(0.8, 0., 0.), 0.05, vec3(-1.5, -0.5, 0.));
  float smallBranchBottom = sdCapsule(p, vec3(0., 0.1, 0.), vec3(0.5, 0., 0.), 0.05, vec3(-2., 0., 0.));
  float smallBranchTop = sdCapsule(p, vec3(0, 0.4, 0), vec3(0.3, -0.1, 0.), 0.05, vec3(-1.8, 0.1, 0));

  float d = opUnion(mainBranch, smallBranchBottom);
  d = opUnion(d, smallBranchTop);
  return Surface(d, COLOR_ARM);
}

Surface sdEye(vec3 p){
  return Surface(sdSphere(p, .1, vec3(-0.2, 0.6, 0.7)), COLOR_EYE);
}

Surface sdNose(vec3 p){
  float noseAngle = radians(75.);
  float nose = sdCone(p, vec2(sin(noseAngle), cos(noseAngle)), 0.5, vec3(0., 0.4, 1.1));
  return Surface(opUnion(noseAngle, nose), COLOR_NOSE);
}

Surface sdHat(vec3 p){
  float hatBottom = sdCappedCylinder(p, 0.05, 0.5, vec3(0., 1.2, 0.));
  float hatTop = sdCappedCylinder(p, 0.3, 0.3, vec3(0., 1.5, 0.));
  return Surface(opUnion(hatBottom, hatTop), COLOR_HAT);
}

Surface sdSnowman(vec3 p){
  Surface leftEye = sdEye(p);
  Surface rightEye = sdEye(opFlipX(p));
  Surface nose = sdNose(p);
  Surface leftArm = sdArm(p);
  Surface rightArm = sdArm(opFlipX(p));
  Surface hat = sdHat(p);

  Surface res = sdBody(p);
  res = opUnion(res, leftEye);
  res = opUnion(res, rightEye);
  res = opUnion(res, nose);
  res = opUnion(res, leftArm);
  res = opUnion(res, rightArm);
  res = opUnion(res, hat);
  return res;
}

Surface scene(vec3 p) {
  return opUnion(sdSnowman(opRep(p, vec3(5., 0, 5)) * wiggle()), sdFloor(p));
}

Surface rayMarch(vec3 ro, vec3 rd) {
  float depth = MIN_DIST;
  float d; // distance ray has travelled
  Surface co;

  for(int i = 0; i < MAX_MARCHING_STEPS; i++) {
    vec3 p = ro + depth * rd;
    co = scene(p);
    d = co.sd;
    depth += d;
    if(d < PRECISION || depth > MAX_DIST)
      break;
  }

  co.sd = depth;

  return co;
}

vec3 calcNormal(in vec3 p) {
  vec2 e = vec2(1, -1) * EPSILON;
  return normalize(
    e.xyy * scene(p + e.xyy).sd +
    e.yyx * scene(p + e.yyx).sd +
    e.yxy * scene(p + e.yxy).sd +
    e.xxx * scene(p + e.xxx).sd);
}

mat3 camera(vec3 cameraPos, vec3 lookAtPoint) {
  vec3 cd = normalize(lookAtPoint - cameraPos);
  vec3 cr = normalize(cross(vec3(0, 1, 0), cd));
  vec3 cu = normalize(cross(cd, cr));

  return mat3(-cr, cu, -cd);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
  vec2 uv = (fragCoord - .5 * iResolution.xy) / iResolution.y;
  vec2 mouseUV = iMouse.xy / iResolution.xy;

  if(mouseUV == vec2(0.0))
    mouseUV = vec2(0.5); // trick to center mouse on page load

  vec3 col = vec3(0);
  vec3 lp = vec3(0); // lookat point
  vec3 ro = vec3(0, 0, 3); // ray origin that represents camera position

  float cameraRadius = 2.;
  ro.yz = ro.yz * cameraRadius * rotate2d(mix(-PI / 2., PI / 2., mouseUV.y));
  ro.xz = ro.xz * rotate2d(mix(-PI, PI, mouseUV.x)) + vec2(lp.x, lp.z);

  vec3 rd = camera(ro, lp) * normalize(vec3(uv, -1)); // ray direction

  Surface co = rayMarch(ro, rd); // signed distance value to closest object

  float d = co.sd;
  if(d > MAX_DIST) {
    col = COLOR_BACKGROUND; // ray didn't hit anything
  } else {
    vec3 p = ro + rd * d; // point discovered from ray marching
    vec3 normal = calcNormal(p); // surface normal

    vec3 lightPosition = vec3(0, 2, 2.);
    vec3 lightDirection = normalize(lightPosition - p) * .65; // The 0.65 is used to decrease the light intensity a bit

    float dif = clamp(dot(normal, lightDirection), 0., 1.) * 0.5 + 0.5; // diffuse reflection mapped to values between 0.5 and 1.0

    col = dif * co.col + COLOR_AMBIENT;
    col = mix(col, COLOR_BACKGROUND, 1.0 - exp(-0.000005 * co.sd * co.sd * co.sd));
  }

  fragColor = vec4(col, 1.0);
}