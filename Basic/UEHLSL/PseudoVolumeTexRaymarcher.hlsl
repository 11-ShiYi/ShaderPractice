float3 LocalCamVec = -normalize( mul(Parameters.CameraVector, (float3x3)LWCToFloat(GetPrimitiveData(Parameters).WorldToLocal) ));
float numFrames = XYFrames * XYFrames;
float StepSize = 1. / MaxSteps;
float ShadowStepSize = 1. / ShadowSteps;

float accumdist = 0.;
float transmittance = 1.;
float curdensity = 0.;
float3 lightenergy = 0.;


for (int i = 0; i < MaxSteps; i++){
    float alphabetsample = PseudoVolumeTexture(Tex, TexSampler, saturate(CurPos), XYFrames, numFrames).r;
    float heartsample = PseudoVolumeTexture(HeartTex, TexSampler, saturate(CurPos), XYFrames, numFrames).r;
    float stage = fmod(t, 4.0);
    float cursample = lerp(alphabetsample, heartsample, saturate(stage));
    cursample = lerp(cursample, alphabetsample, saturate(stage - 2.0));


    float4 noisesample = Texture3DSample(NoiseTex, TexSampler, (CurPos * .5) + NoiseOffset );
    // cursample -= max(noisesample.g * (0.5 - cursample), 0.);
    
    if (cursample > 0.01){
        float3 lpos = CurPos;
        float shadowdist = 0.;

        for (int j = 0; j < ShadowSteps; j++){
            lpos += LightVec * ShadowStepSize;
            float alphabetlsample = PseudoVolumeTexture(Tex, TexSampler, saturate(lpos), XYFrames, numFrames).r;
            float heartlsample = PseudoVolumeTexture(HeartTex, TexSampler, saturate(lpos), XYFrames, numFrames).r;
            float lsample = lerp(alphabetlsample, heartlsample, saturate(stage));
            lsample = lerp(lsample, alphabetlsample, saturate(stage - 2.0));


            shadowdist += lsample * ShadowStepSize;

        }

        curdensity = 1 - exp(-cursample * DensityScale * StepSize);
        lightenergy += exp(-shadowdist * ShadowDensityScale) * curdensity * transmittance;
        transmittance *= 1. - curdensity;

    }

    // // This code is sdf 
    // cursample = max(0., -(length(CurPos - 0.5) - 0.5));

    // accumdist += cursample * StepSize;
    CurPos += LocalCamVec * StepSize;
}
return float4(lightenergy, transmittance);