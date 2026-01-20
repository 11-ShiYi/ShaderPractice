struct Wave{
    float2 uv;
    Texture2D tex;
    float res;
    float2 inViewSize;
    float width;
    SamplerState texSampler;

float sampleTexture(Texture2D tex, float x, float res){
     float x1 = floor(x * res) / res;
     float y1 = Texture2DSample(tex, texSampler, float2(x1, 0.)).r;

     float x2 = ceil(x * res) / res;
     float y2 = Texture2DSample(tex, texSampler, float2(x2, 0.)).r;

     float interp = frac(x * res);
     
     return lerp(y1, y2, interp);
 }

float segment(in float2 p, in float2 a, in float2 b, in float w){
    float f = 0.;
    float2 ba = b - a;
    float2 pa = p - a;
    float proj = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.);
    float d = length(proj*ba - pa);
    // if (d < w){
    //     f = 1.;
    // }
    f = smoothstep(w, .95*w, d);
    
    return f;
}

float3 plot(float2 uv, float width, float2 inViewSize, Texture2D tex, float res){
    float3 f = 0.;
    // float n = 100.;
    // for (float x = 0.; x < 100.; x += 1.){
    //     float fx = x/n;
    //     float nfx = (x + 1.)/n;
    //     f += segment(uv, float2(fx, sampleTexture(tex, fx, res)), float2(nfx, sampleTexture(tex, nfx, res)) , 2. * width);
    // }
    //f = Texture2DSample(tex, Sampler, uv);

    return f;
}

};

Wave wave;
//float3 color = wave.plot(uv, width, inViewSize, tex, res);

float3 color = 0.;
float n = 100.;
for (float x = 0.; x < 100.; x += 1.){
    float fx = x/n;
    float nfx = (x + 1.) / n;
    
    float x1 = floor(fx * res) / res;
    float y1 = Texture2DSample(tex, texSampler, float2(x1, 0.)).r;
    float x2 = ceil(fx * res) / res;
    float y2 = Texture2DSample(tex, texSampler, float2(x2, 0.)).r;
    float interp = frac(fx * res);
    float f = lerp(y1, y2, interp);

    float nx1 = floor(nfx * res) / res;
    float ny1 = Texture2DSample(tex, texSampler, float2(nx1, 0.)).r;
    float nx2 = ceil(nfx * res) / res;
    float ny2 = Texture2DSample(tex, texSampler, float2(nx2, 0.)).r;
    float ninterp = frac(nfx * res);
    float nf = lerp(ny1, ny2, ninterp);
    
    color += wave.segment(uv, float2(fx, f), float2(nfx, nf), 2. * width);

}
// color = Texture2DSample(tex, texSampler, uv);

return color;