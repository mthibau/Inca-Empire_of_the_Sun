
#ifndef UNIVERSAL_TERRAIN_LIT_PASSES_INCLUDED
#define UNIVERSAL_TERRAIN_LIT_PASSES_INCLUDED

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/GBufferOutput.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DBuffer.hlsl"

struct Attributes
{
    float4 positionOS : POSITION;
    float3 normalOS : NORMAL;
    float2 texcoord : TEXCOORD0;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct Varyings
{
    float4 uvMainAndLM              : TEXCOORD0; // xy: control, zw: lightmap
    #ifndef TERRAIN_SPLAT_BASEPASS
        float4 uvSplat01                : TEXCOORD1; // xy: splat0, zw: splat1
        float4 uvSplat23                : TEXCOORD2; // xy: splat2, zw: splat3
    #endif

    #if defined(_NORMALMAP) && !defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
        half4 normal                    : TEXCOORD3;    // xyz: normal, w: viewDir.x
        half4 tangent                   : TEXCOORD4;    // xyz: tangent, w: viewDir.y
        half4 bitangent                 : TEXCOORD5;    // xyz: bitangent, w: viewDir.z
    #else
        half3 normal                    : TEXCOORD3;
        half3 vertexSH                  : TEXCOORD4; // SH
    #endif

    #ifdef _ADDITIONAL_LIGHTS_VERTEX
        half4 fogFactorAndVertexLight   : TEXCOORD6; // x: fogFactor, yzw: vertex light
    #else
        half  fogFactor                 : TEXCOORD6;
    #endif

    float3 positionWS               : TEXCOORD7;

    #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
        float4 shadowCoord              : TEXCOORD8;
    #endif

#if defined(DYNAMICLIGHTMAP_ON)
    float2 dynamicLightmapUV        : TEXCOORD9;
#endif

#ifdef USE_APV_PROBE_OCCLUSION
    float4 probeOcclusion           : TEXCOORD10;
#endif

    float4 clipPos                  : SV_POSITION;
    UNITY_VERTEX_OUTPUT_STEREO
};

void InitializeInputData(Varyings IN, half3 normalTS, out InputData inputData)
{
    inputData = (InputData)0;

    inputData.positionWS = IN.positionWS;
    inputData.positionCS = IN.clipPos;

    #if defined(_NORMALMAP) && !defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
        half3 viewDirWS = half3(IN.normal.w, IN.tangent.w, IN.bitangent.w);
        inputData.tangentToWorld = half3x3(-IN.tangent.xyz, IN.bitangent.xyz, IN.normal.xyz);
        inputData.normalWS = TransformTangentToWorld(normalTS, inputData.tangentToWorld);
        half3 SH = 0;
    #elif defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
        half3 viewDirWS = GetWorldSpaceNormalizeViewDir(IN.positionWS);
        float2 sampleCoords = (IN.uvMainAndLM.xy / _TerrainHeightmapRecipSize.zw + 0.5f) * _TerrainHeightmapRecipSize.xy;
        half3 normalWS = TransformObjectToWorldNormal(normalize(SAMPLE_TEXTURE2D(_TerrainNormalmapTexture, sampler_TerrainNormalmapTexture, sampleCoords).rgb * 2 - 1));
        half3 tangentWS = cross(GetObjectToWorldMatrix()._13_23_33, normalWS);
        inputData.normalWS = TransformTangentToWorld(normalTS, half3x3(-tangentWS, cross(normalWS, tangentWS), normalWS));
        half3 SH = IN.vertexSH;
    #else
        half3 viewDirWS = GetWorldSpaceNormalizeViewDir(IN.positionWS);
        inputData.normalWS = IN.normal;
        half3 SH = IN.vertexSH;
    #endif

    inputData.normalWS = NormalizeNormalPerPixel(inputData.normalWS);
    inputData.viewDirectionWS = viewDirWS;

    #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
        inputData.shadowCoord = IN.shadowCoord;
    #elif defined(MAIN_LIGHT_CALCULATE_SHADOWS)
        inputData.shadowCoord = TransformWorldToShadowCoord(inputData.positionWS);
    #else
        inputData.shadowCoord = float4(0, 0, 0, 0);
    #endif

    #ifdef _ADDITIONAL_LIGHTS_VERTEX
        inputData.fogCoord = InitializeInputDataFog(float4(IN.positionWS, 1.0), IN.fogFactorAndVertexLight.x);
        inputData.vertexLighting = IN.fogFactorAndVertexLight.yzw;
    #else
    inputData.fogCoord = InitializeInputDataFog(float4(IN.positionWS, 1.0), IN.fogFactor);
    #endif

    inputData.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(IN.clipPos);

    #if defined(DEBUG_DISPLAY)
    #if defined(DYNAMICLIGHTMAP_ON)
    inputData.dynamicLightmapUV = IN.dynamicLightmapUV;
    #endif
    #if defined(LIGHTMAP_ON)
    inputData.staticLightmapUV = IN.uvMainAndLM.zw;
    #else
    inputData.vertexSH = SH;
    #endif
    #if defined(USE_APV_PROBE_OCCLUSION)
    inputData.probeOcclusion = IN.probeOcclusion;
    #endif
    #endif
}

void InitializeBakedGIData(Varyings IN, inout InputData inputData)
{
    #if defined(_NORMALMAP) && !defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
    half3 SH = 0;
    #else
    half3 SH = IN.vertexSH;
    #endif

#if defined(_SCREEN_SPACE_IRRADIANCE)
    inputData.bakedGI = SAMPLE_GI(_ScreenSpaceIrradiance, inputData.positionCS.xy, inputData.normalWS);
#elif defined(DYNAMICLIGHTMAP_ON)
    inputData.bakedGI = SAMPLE_GI(IN.uvMainAndLM.zw, IN.dynamicLightmapUV, SH, inputData.normalWS);
    inputData.shadowMask = SAMPLE_SHADOWMASK(IN.uvMainAndLM.zw);
#elif !defined(LIGHTMAP_ON) && (defined(PROBE_VOLUMES_L1) || defined(PROBE_VOLUMES_L2))
    inputData.bakedGI = SAMPLE_GI(SH,
        GetAbsolutePositionWS(inputData.positionWS),
        inputData.normalWS,
        inputData.viewDirectionWS,
        inputData.positionCS.xy,
        IN.probeOcclusion,
        inputData.shadowMask);
#else
    inputData.bakedGI = SAMPLE_GI(IN.uvMainAndLM.zw, SH, inputData.normalWS);
    inputData.shadowMask = SAMPLE_SHADOWMASK(IN.uvMainAndLM.zw);
#endif
}

#ifndef TERRAIN_SPLAT_BASEPASS

void NormalMapMix(float4 uvSplat01, float4 uvSplat23, inout half4 splatControl, inout half3 mixedNormal)
{
    #if defined(_NORMALMAP)
        half3 nrm = half(0.0);
        nrm += splatControl.r * UnpackNormalScale(SAMPLE_TEXTURE2D(_Normal0, sampler_Normal0, uvSplat01.xy), _NormalScale0);
        nrm += splatControl.g * UnpackNormalScale(SAMPLE_TEXTURE2D(_Normal1, sampler_Normal0, uvSplat01.zw), _NormalScale1);
        nrm += splatControl.b * UnpackNormalScale(SAMPLE_TEXTURE2D(_Normal2, sampler_Normal0, uvSplat23.xy), _NormalScale2);
        nrm += splatControl.a * UnpackNormalScale(SAMPLE_TEXTURE2D(_Normal3, sampler_Normal0, uvSplat23.zw), _NormalScale3);

        // avoid risk of NaN when normalizing.
        #if !HALF_IS_FLOAT
            nrm.z += half(0.01);
        #else
            nrm.z += 1e-5f;
        #endif

        mixedNormal = normalize(nrm.xyz);
    #endif
}

void SplatmapMix(float4 uvMainAndLM, float4 uvSplat01, float4 uvSplat23, inout half4 splatControl, out half weight, out half4 mixedDiffuse, out half4 defaultSmoothness, inout half3 mixedNormal)
{
    half4 diffAlbedo[4];

    diffAlbedo[0] = SAMPLE_TEXTURE2D(_Splat0, sampler_Splat0, uvSplat01.xy);
    diffAlbedo[1] = SAMPLE_TEXTURE2D(_Splat1, sampler_Splat0, uvSplat01.zw);
    diffAlbedo[2] = SAMPLE_TEXTURE2D(_Splat2, sampler_Splat0, uvSplat23.xy);
    diffAlbedo[3] = SAMPLE_TEXTURE2D(_Splat3, sampler_Splat0, uvSplat23.zw);

    half4 diffuseAlpha = half4(diffAlbedo[0].a, diffAlbedo[1].a, diffAlbedo[2].a, diffAlbedo[3].a);
    half4 smoothnessConstants = half4(_Smoothness0, _Smoothness1, _Smoothness2, _Smoothness3);
    half4 smoothnessSources = half4(_SmoothnessSource0, _SmoothnessSource1, _SmoothnessSource2, _SmoothnessSource3);

    // Process each layer's smoothness based on its source mode.
    defaultSmoothness.r = (smoothnessSources.r < 0.5) ? diffuseAlpha.r * smoothnessConstants.r : // kConstantMultipliedByDiffuseAlpha
                          (smoothnessSources.r < 1.5) ? diffuseAlpha.r :                         // kDiffuseAlphaChannel
                          smoothnessConstants.r;                                                 // kConstant
    
    defaultSmoothness.g = (smoothnessSources.g < 0.5) ? diffuseAlpha.g * smoothnessConstants.g :
                          (smoothnessSources.g < 1.5) ? diffuseAlpha.g :
                          smoothnessConstants.g;
    
    defaultSmoothness.b = (smoothnessSources.b < 0.5) ? diffuseAlpha.b * smoothnessConstants.b :
                          (smoothnessSources.b < 1.5) ? diffuseAlpha.b :
                          smoothnessConstants.b;
    
    defaultSmoothness.a = (smoothnessSources.a < 0.5) ? diffuseAlpha.a * smoothnessConstants.a :
                          (smoothnessSources.a < 1.5) ? diffuseAlpha.a :
                          smoothnessConstants.a;

#ifndef _TERRAIN_BLEND_HEIGHT // density blending
    if(_NumLayersCount <= 4)
    {
        // 20.0 is the number of steps in inputAlphaMask (Density mask. We decided 20 empirically)
        half4 opacityAsDensity = saturate((half4(diffAlbedo[0].a, diffAlbedo[1].a, diffAlbedo[2].a, diffAlbedo[3].a) - (1 - splatControl)) * 20.0);
        opacityAsDensity += 0.001h * splatControl;      // if all weights are zero, default to what the blend mask says
        half4 useOpacityAsDensityParam = { _DiffuseRemapScale0.w, _DiffuseRemapScale1.w, _DiffuseRemapScale2.w, _DiffuseRemapScale3.w }; // 1 is off
        splatControl = lerp(opacityAsDensity, splatControl, useOpacityAsDensityParam);
    }
#endif

    // Now that splatControl has changed, we can compute the final weight and normalize
    weight = dot(splatControl, 1.0h);

#ifdef TERRAIN_SPLAT_ADDPASS
    clip(weight <= 0.005h ? -1.0h : 1.0h);
#endif

#ifndef _TERRAIN_BASEMAP_GEN
    // Normalize weights before lighting and restore weights in final modifier functions so that the overal
    // lighting result can be correctly weighted.
    splatControl /= (weight + HALF_MIN);
#endif

    mixedDiffuse = 0.0h;
    mixedDiffuse += diffAlbedo[0] * half4(_DiffuseRemapScale0.rgb * splatControl.rrr, 1.0h);
    mixedDiffuse += diffAlbedo[1] * half4(_DiffuseRemapScale1.rgb * splatControl.ggg, 1.0h);
    mixedDiffuse += diffAlbedo[2] * half4(_DiffuseRemapScale2.rgb * splatControl.bbb, 1.0h);
    mixedDiffuse += diffAlbedo[3] * half4(_DiffuseRemapScale3.rgb * splatControl.aaa, 1.0h);

    NormalMapMix(uvSplat01, uvSplat23, splatControl, mixedNormal);
}

#endif

#ifdef _TERRAIN_BLEND_HEIGHT
void HeightBasedSplatModify(inout half4 splatControl, in half4 masks[4])
{
    // heights are in mask blue channel, we multiply by the splat Control weights to get combined height
    half4 splatHeight = half4(masks[0].b, masks[1].b, masks[2].b, masks[3].b) * splatControl.rgba;
    half maxHeight = max(splatHeight.r, max(splatHeight.g, max(splatHeight.b, splatHeight.a)));

    // Ensure that the transition height is not zero.
    half transition = max(_HeightTransition, 1e-5);

    // This sets the highest splat to "transition", and everything else to a lower value relative to that, clamping to zero
    // Then we clamp this to zero and normalize everything
    half4 weightedHeights = splatHeight + transition - maxHeight.xxxx;
    weightedHeights = max(0, weightedHeights);

    // We need to add an epsilon here for active layers (hence the blendMask again)
    // so that at least a layer shows up if everything's too low.
    weightedHeights = (weightedHeights + 1e-6) * splatControl;

    // Normalize (and clamp to epsilon to keep from dividing by zero)
    half sumHeight = max(dot(weightedHeights, half4(1, 1, 1, 1)), 1e-6);
    splatControl = weightedHeights / sumHeight.xxxx;
}
#endif

void SplatmapFinalColor(inout half4 color, half fogCoord)
{
    color.rgb *= color.a;

    #ifndef TERRAIN_GBUFFER // Technically we don't need fogCoord, but it is still passed from the vertex shader.

    #ifdef TERRAIN_SPLAT_ADDPASS
        color.rgb = MixFogColor(color.rgb, half3(0,0,0), fogCoord);
    #else
        color.rgb = MixFog(color.rgb, fogCoord);
    #endif

    #endif
}

void SetupTerrainDebugTextureData(inout InputData inputData, float2 uv)
{
    #if defined(DEBUG_DISPLAY)
        #if defined(TERRAIN_SPLAT_ADDPASS)
            if (_DebugMipInfoMode != DEBUGMIPINFOMODE_NONE)
            {
                discard; // Layer 4 & beyond are done additively, doesn't make sense for the mipmap streaming debug views -> stop.
            }
        #endif

        switch (_DebugMipMapTerrainTextureMode)
        {
            case DEBUGMIPMAPMODETERRAINTEXTURE_CONTROL:
                SETUP_DEBUG_TEXTURE_DATA_FOR_TEX(inputData, TRANSFORM_TEX(uv, _Control), _Control);
                break;
            case DEBUGMIPMAPMODETERRAINTEXTURE_LAYER0:
                SETUP_DEBUG_TEXTURE_DATA_FOR_TEX(inputData, TRANSFORM_TEX(uv, _Splat0), _Splat0);
                break;
            case DEBUGMIPMAPMODETERRAINTEXTURE_LAYER1:
                SETUP_DEBUG_TEXTURE_DATA_FOR_TEX(inputData, TRANSFORM_TEX(uv, _Splat1), _Splat1);
                break;
            case DEBUGMIPMAPMODETERRAINTEXTURE_LAYER2:
                SETUP_DEBUG_TEXTURE_DATA_FOR_TEX(inputData, TRANSFORM_TEX(uv, _Splat2), _Splat2);
                break;
            case DEBUGMIPMAPMODETERRAINTEXTURE_LAYER3:
                SETUP_DEBUG_TEXTURE_DATA_FOR_TEX(inputData, TRANSFORM_TEX(uv, _Splat3), _Splat3);
                break;
            default:
                break;
        }

        // TERRAIN_STREAM_INFO: no streamInfo will have been set (no MeshRenderer); set status to "6" to reflect in the debug status that this is a terrain
        // also, set the per-material status to "4" to indicate warnings
        inputData.streamInfo = TERRAIN_STREAM_INFO;
    #endif
}

///////////////////////////////////////////////////////////////////////////////
//                  Vertex and Fragment functions                            //
///////////////////////////////////////////////////////////////////////////////

// Used in Standard Terrain shader
Varyings SplatmapVert(Attributes v)
{
    Varyings o = (Varyings)0;

    UNITY_SETUP_INSTANCE_ID(v);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    TerrainInstancing(v.positionOS, v.normalOS, v.texcoord);

    VertexPositionInputs Attributes = GetVertexPositionInputs(v.positionOS.xyz);

    o.uvMainAndLM.xy = v.texcoord;
    o.uvMainAndLM.zw = v.texcoord * unity_LightmapST.xy + unity_LightmapST.zw;

    #ifndef TERRAIN_SPLAT_BASEPASS
        o.uvSplat01.xy = TRANSFORM_TEX(v.texcoord, _Splat0);
        o.uvSplat01.zw = TRANSFORM_TEX(v.texcoord, _Splat1);
        o.uvSplat23.xy = TRANSFORM_TEX(v.texcoord, _Splat2);
        o.uvSplat23.zw = TRANSFORM_TEX(v.texcoord, _Splat3);
    #endif

#if defined(DYNAMICLIGHTMAP_ON)
    o.dynamicLightmapUV = v.texcoord * unity_DynamicLightmapST.xy + unity_DynamicLightmapST.zw;
#endif

    #if defined(_NORMALMAP) && !defined(ENABLE_TERRAIN_PERPIXEL_NORMAL)
        half3 viewDirWS = GetWorldSpaceNormalizeViewDir(Attributes.positionWS);
        float4 vertexTangent = float4(cross(float3(0, 0, 1), v.normalOS), 1.0);
        VertexNormalInputs normalInput = GetVertexNormalInputs(v.normalOS, vertexTangent);

        o.normal = half4(normalInput.normalWS, viewDirWS.x);
        o.tangent = half4(normalInput.tangentWS, viewDirWS.y);
        o.bitangent = half4(normalInput.bitangentWS, viewDirWS.z);
    #else
        o.normal = TransformObjectToWorldNormal(v.normalOS);
        OUTPUT_SH4(Attributes.positionWS, o.normal.xyz, GetWorldSpaceNormalizeViewDir(Attributes.positionWS), o.vertexSH, o.probeOcclusion);
    #endif

    half fogFactor = 0;
    #if !defined(_FOG_FRAGMENT)
        fogFactor = ComputeFogFactor(Attributes.positionCS.z);
    #endif

    #ifdef _ADDITIONAL_LIGHTS_VERTEX
        o.fogFactorAndVertexLight.x = fogFactor;
        o.fogFactorAndVertexLight.yzw = VertexLighting(Attributes.positionWS, o.normal.xyz);
    #else
        o.fogFactor = fogFactor;
    #endif

    o.positionWS = Attributes.positionWS;
    o.clipPos = Attributes.positionCS;

    #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
        o.shadowCoord = GetShadowCoord(Attributes);
    #endif

    return o;
}

void ComputeMasks(out half4 masks[4], half4 hasMask, float4 uvSplat01, float4 uvSplat23)
{
    masks[0] = 0.5h;
    masks[1] = 0.5h;
    masks[2] = 0.5h;
    masks[3] = 0.5h;

#ifdef _MASKMAP
    masks[0] = lerp(masks[0], SAMPLE_TEXTURE2D(_Mask0, sampler_Mask0, uvSplat01.xy), hasMask.x);
    masks[1] = lerp(masks[1], SAMPLE_TEXTURE2D(_Mask1, sampler_Mask0, uvSplat01.zw), hasMask.y);
    masks[2] = lerp(masks[2], SAMPLE_TEXTURE2D(_Mask2, sampler_Mask0, uvSplat23.xy), hasMask.z);
    masks[3] = lerp(masks[3], SAMPLE_TEXTURE2D(_Mask3, sampler_Mask0, uvSplat23.zw), hasMask.w);
#endif

    masks[0] *= _MaskMapRemapScale0.rgba;
    masks[0] += _MaskMapRemapOffset0.rgba;
    masks[1] *= _MaskMapRemapScale1.rgba;
    masks[1] += _MaskMapRemapOffset1.rgba;
    masks[2] *= _MaskMapRemapScale2.rgba;
    masks[2] += _MaskMapRemapOffset2.rgba;
    masks[3] *= _MaskMapRemapScale3.rgba;
    masks[3] += _MaskMapRemapOffset3.rgba;
}

#if defined(INCA_PBR_V3_SURFACE)
// INCA V3: stable continuous value noise. World-space coordinates prevent
// per-tile resets; use it for visual transitions only, not biome classification.
float IncaHash21(float2 p)
{
    p = frac(p * float2(0.1031, 0.11369));
    p += dot(p, p.yx + 19.19);
    return frac(p.x * p.y);
}

float IncaValueNoise(float2 p)
{
    float2 cell = floor(p);
    float2 t = frac(p);
    t = t * t * (3.0 - 2.0 * t);
    float a = IncaHash21(cell);
    float b = IncaHash21(cell + float2(1.0, 0.0));
    float c = IncaHash21(cell + float2(0.0, 1.0));
    float d = IncaHash21(cell + float2(1.0, 1.0));
    return lerp(lerp(a, b, t.x), lerp(c, d, t.x), t.y);
}

// Secondary UV rotated 37 degrees and at a different, noninteger scale.
// Rotate secondary sampled tangent-space normal back to the primary UV basis.
float2 IncaRotateUV(float2 p)
{
    return float2(0.79863551 * p.x - 0.60181502 * p.y,
                  0.60181502 * p.x + 0.79863551 * p.y);
}

half2 IncaUnrotateNormal(half2 p)
{
    return half2(0.79863551h * p.x + 0.60181502h * p.y,
                -0.60181502h * p.x + 0.79863551h * p.y);
}


// INCA V6: a continuous, normalized mixture, never a nearest-site choice.
// All coordinates are absolute planar world XZ, independent of the Terrain tile.
struct IncaMaterialMix
{
    float4 a, b, c;
    float3 d;
};
float IncaSum(IncaMaterialMix w)
{
    return dot(w.a,float4(1,1,1,1)) + dot(w.b,float4(1,1,1,1))
         + dot(w.c,float4(1,1,1,1)) + dot(w.d,float3(1,1,1));
}
float IncaV6Variation(float baseWeight, float2 worldP, float2 seed, float pixelRatio)
{
    [branch] if (baseWeight <= 0.0) return 0.0;
    float n0 = IncaValueNoise(IncaRotateUV(worldP)+seed)*2.0-1.0;
    float n1 = IncaValueNoise(IncaRotateUV(IncaRotateUV(worldP*3.37))+seed*1.79+float2(7.3,19.1))*2.0-1.0;
    float f0 = 1.0-smoothstep(0.35,1.2,pixelRatio);
    float f1 = 1.0-smoothstep(0.35,1.2,pixelRatio*3.37);
    float v = n0*0.64*f0+n1*0.36*f1;
    // Amount < 1 guarantees a positive contribution for every nonzero base weight.
    return baseWeight*(1.0+clamp(_INCAV6VariationAmount,0.0,0.95)*v);
}
IncaMaterialMix IncaDistribution(float2 worldXZ, float4 masks0, float4 masks1, float footprint, out float coverage)
{
    float sumJ = max(0.0,_INCAJSnow) + max(0.0,_INCAJRockyBase) + max(0.0,_INCAJRocky) + max(0.0,_INCAJRockGround02);
    float activeJ = (sumJ > 0.0001) ? masks0.x : 0.0;
    float scaleJ = activeJ / max(sumJ,0.0001);
    float sumP = max(0.0,_INCAPLeafy) + max(0.0,_INCAPSparse) + max(0.0,_INCAPAerial) + max(0.0,_INCAPRocky) + max(0.0,_INCAPDry) + max(0.0,_INCAPDryRocks) + max(0.0,_INCAPGroundRocks);
    float activeP = (sumP > 0.0001) ? masks0.y : 0.0;
    float scaleP = activeP / max(sumP,0.0001);
    float sumS = max(0.0,_INCASLeafy) + max(0.0,_INCASSparse) + max(0.0,_INCASAerial) + max(0.0,_INCASRocky) + max(0.0,_INCASDry) + max(0.0,_INCASDryRocks) + max(0.0,_INCASGroundRocks);
    float activeS = (sumS > 0.0001) ? masks0.z : 0.0;
    float scaleS = activeS / max(sumS,0.0001);
    float sumQ = max(0.0,_INCAQLeafy) + max(0.0,_INCAQSparse) + max(0.0,_INCAQAerial) + max(0.0,_INCAQRocky) + max(0.0,_INCAQDry) + max(0.0,_INCAQDryRocks) + max(0.0,_INCAQGroundRocks);
    float activeQ = (sumQ > 0.0001) ? masks0.w : 0.0;
    float scaleQ = activeQ / max(sumQ,0.0001);
    float sumY = max(0.0,_INCAYRedMud) + max(0.0,_INCAYSparse) + max(0.0,_INCAYDryRocks) + max(0.0,_INCAYAerial);
    float activeY = (sumY > 0.0001) ? masks1.x : 0.0;
    float scaleY = activeY / max(sumY,0.0001);
    float sumR = max(0.0,_INCARLeaves03) + max(0.0,_INCARMudForest) + max(0.0,_INCARLeaves04) + max(0.0,_INCARDryLeaves);
    float activeR = (sumR > 0.0001) ? masks1.y : 0.0;
    float scaleR = activeR / max(sumR,0.0001);
    float sumC = max(0.0,_INCACDry) + max(0.0,_INCACDryRocks) + max(0.0,_INCACRockGround02);
    float activeC = (sumC > 0.0001) ? masks1.z : 0.0;
    float scaleC = activeC / max(sumC,0.0001);
    float sumO = max(0.0,_INCAOMudForest) + max(0.0,_INCAOLeaves04) + max(0.0,_INCAOLeaves03) + max(0.0,_INCAODryLeaves);
    float activeO = (sumO > 0.0001) ? masks1.w : 0.0;
    float scaleO = activeO / max(sumO,0.0001);
    coverage = saturate(activeJ+activeP+activeS+activeQ+activeY+activeR+activeC+activeO);
    IncaMaterialMix baseW;
    baseW.a.x = max(0.0,_INCAPLeafy)*scaleP + max(0.0,_INCASLeafy)*scaleS + max(0.0,_INCAQLeafy)*scaleQ;
    baseW.a.y = max(0.0,_INCAPSparse)*scaleP + max(0.0,_INCASSparse)*scaleS + max(0.0,_INCAQSparse)*scaleQ + max(0.0,_INCAYSparse)*scaleY;
    baseW.a.z = max(0.0,_INCAPAerial)*scaleP + max(0.0,_INCASAerial)*scaleS + max(0.0,_INCAQAerial)*scaleQ + max(0.0,_INCAYAerial)*scaleY;
    baseW.a.w = max(0.0,_INCAJRocky)*scaleJ + max(0.0,_INCAPRocky)*scaleP + max(0.0,_INCASRocky)*scaleS + max(0.0,_INCAQRocky)*scaleQ;
    baseW.b.x = max(0.0,_INCAPDry)*scaleP + max(0.0,_INCASDry)*scaleS + max(0.0,_INCAQDry)*scaleQ + max(0.0,_INCACDry)*scaleC;
    baseW.b.y = max(0.0,_INCAPDryRocks)*scaleP + max(0.0,_INCASDryRocks)*scaleS + max(0.0,_INCAQDryRocks)*scaleQ + max(0.0,_INCAYDryRocks)*scaleY + max(0.0,_INCACDryRocks)*scaleC;
    baseW.b.z = max(0.0,_INCAPGroundRocks)*scaleP + max(0.0,_INCASGroundRocks)*scaleS + max(0.0,_INCAQGroundRocks)*scaleQ;
    baseW.b.w = max(0.0,_INCAJRockyBase)*scaleJ;
    baseW.c.x = max(0.0,_INCAJRockGround02)*scaleJ + max(0.0,_INCACRockGround02)*scaleC;
    baseW.c.y = max(0.0,_INCAJSnow)*scaleJ;
    baseW.c.z = max(0.0,_INCAYRedMud)*scaleY;
    baseW.c.w = max(0.0,_INCARMudForest)*scaleR + max(0.0,_INCAOMudForest)*scaleO;
    baseW.d.x = max(0.0,_INCARLeaves03)*scaleR + max(0.0,_INCAOLeaves03)*scaleO;
    baseW.d.y = max(0.0,_INCARLeaves04)*scaleR + max(0.0,_INCAOLeaves04)*scaleO;
    baseW.d.z = max(0.0,_INCARDryLeaves)*scaleR + max(0.0,_INCAODryLeaves)*scaleO;
    float size = max(_INCAV6VariationSize,2.0);
    float2 p = worldXZ/size;
    float2 warp = float2(IncaValueNoise(p*0.73+float2(5.1,17.6)),
                        IncaValueNoise(p*0.73+float2(28.2,6.4)))*2.0-1.0;
    p += warp*min(max(_INCAV6VariationWarp,0.0)/size,0.75);
    float ratio = footprint/size;
    IncaMaterialMix result;
    result.a.x = IncaV6Variation(baseW.a.x,p,float2(5.70,91.30),ratio);
    result.a.y = IncaV6Variation(baseW.a.y,p,float2(19.41,108.69),ratio);
    result.a.z = IncaV6Variation(baseW.a.z,p,float2(33.12,126.08),ratio);
    result.a.w = IncaV6Variation(baseW.a.w,p,float2(46.83,143.47),ratio);
    result.b.x = IncaV6Variation(baseW.b.x,p,float2(60.54,160.86),ratio);
    result.b.y = IncaV6Variation(baseW.b.y,p,float2(74.25,178.25),ratio);
    result.b.z = IncaV6Variation(baseW.b.z,p,float2(87.96,195.64),ratio);
    result.b.w = IncaV6Variation(baseW.b.w,p,float2(101.67,213.03),ratio);
    result.c.x = IncaV6Variation(baseW.c.x,p,float2(115.38,230.42),ratio);
    result.c.y = IncaV6Variation(baseW.c.y,p,float2(129.09,247.81),ratio);
    result.c.z = IncaV6Variation(baseW.c.z,p,float2(142.80,265.20),ratio);
    result.c.w = IncaV6Variation(baseW.c.w,p,float2(156.51,282.59),ratio);
    result.d.x = IncaV6Variation(baseW.d.x,p,float2(170.22,299.98),ratio);
    result.d.y = IncaV6Variation(baseW.d.y,p,float2(183.93,317.37),ratio);
    result.d.z = IncaV6Variation(baseW.d.z,p,float2(197.64,334.76),ratio);
    float total = IncaSum(result);
    float inv = rcp(max(total,0.00001));
    result.a *= inv; result.b *= inv; result.c *= inv; result.d *= inv;
    return result;
}

// Explicit gradients are essential when sampling within per-pixel branches.
// All textures deliberately share a single Repeat sampler, to stay within the
// graphics API's sampler limit even with fifteen independent PBR texture sets.
// V6B: recover eight roughness maps in two RGBA textures; each channel retains its own UV scale.
#define INCA_ROUGH_MAP(PREFIX, UV, DX, DY) SAMPLE_TEXTURE2D_GRAD(PREFIX##Roughness,sampler_INCAQuechuaDiffuse,UV,DX,DY).r
#define INCA_ROUGH_A_R(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackA,sampler_INCAQuechuaDiffuse,UV,DX,DY).r, saturate(_INCARoughnessInfluenceA)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_A_G(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackA,sampler_INCAQuechuaDiffuse,UV,DX,DY).g, saturate(_INCARoughnessInfluenceA)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_A_B(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackA,sampler_INCAQuechuaDiffuse,UV,DX,DY).b, saturate(_INCARoughnessInfluenceA)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_A_A(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackA,sampler_INCAQuechuaDiffuse,UV,DX,DY).a, saturate(_INCARoughnessInfluenceA)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_B_R(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackB,sampler_INCAQuechuaDiffuse,UV,DX,DY).r, saturate(_INCARoughnessInfluenceB)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_B_G(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackB,sampler_INCAQuechuaDiffuse,UV,DX,DY).g, saturate(_INCARoughnessInfluenceB)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_B_B(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackB,sampler_INCAQuechuaDiffuse,UV,DX,DY).b, saturate(_INCARoughnessInfluenceB)) + PREFIX##RoughnessOffset)
#define INCA_ROUGH_B_A(PREFIX, UV, DX, DY) saturate(lerp(0.85h, SAMPLE_TEXTURE2D_GRAD(_INCARoughnessPackB,sampler_INCAQuechuaDiffuse,UV,DX,DY).a, saturate(_INCARoughnessInfluenceB)) + PREFIX##RoughnessOffset)
#define INCA_SAMPLE_MATERIAL(PREFIX, WEIGHT, OFFSET, READ_ROUGH) \
    [branch] if ((WEIGHT) > 0.0001) \
    { \
        float invSize = rcp(max(PREFIX##Size,0.01)); \
        float2 uvA = worldXZ*invSize; \
        float2 gradX = worldDX*invSize; \
        float2 gradY = worldDY*invSize; \
        half nStrength = (half)(_INCANormal*PREFIX##NormalStrength); \
        half3 ca = SAMPLE_TEXTURE2D_GRAD(PREFIX##Diffuse,sampler_INCAQuechuaDiffuse,uvA,gradX,gradY).rgb; \
        half3 na = UnpackNormalScale(SAMPLE_TEXTURE2D_GRAD(PREFIX##Normal,sampler_INCAQuechuaDiffuse,uvA,gradX,gradY),nStrength); \
        half ra = READ_ROUGH(PREFIX,uvA,gradX,gradY); \
        [branch] if (blend2 > 0.001h) \
        { \
            float invSec = rcp(max(_INCASecondaryScale,1.0)); \
            float2 uvB = IncaRotateUV(uvA)*invSec + OFFSET; \
            float2 dxB = IncaRotateUV(gradX)*invSec; \
            float2 dyB = IncaRotateUV(gradY)*invSec; \
            half3 cb = SAMPLE_TEXTURE2D_GRAD(PREFIX##Diffuse,sampler_INCAQuechuaDiffuse,uvB,dxB,dyB).rgb; \
            half3 nb = UnpackNormalScale(SAMPLE_TEXTURE2D_GRAD(PREFIX##Normal,sampler_INCAQuechuaDiffuse,uvB,dxB,dyB),nStrength); \
            nb.xy = IncaUnrotateNormal(nb.xy); \
            half rb = READ_ROUGH(PREFIX,uvB,dxB,dyB); \
            ca = lerp(ca,cb,blend2); \
            na = normalize(lerp(na,nb,blend2)); \
            ra = lerp(ra,rb,blend2); \
        } \
        dc += (WEIGHT)*ca; \
        refColor += (WEIGHT)*SAMPLE_TEXTURE2D_LOD(PREFIX##Diffuse,sampler_INCAQuechuaDiffuse,float2(0.5,0.5),16.0).rgb; \
        dn += (WEIGHT)*na; \
        rough += (WEIGHT)*ra; \
        sampledWeight += (WEIGHT); \
    }


#endif // INCA_PBR_V3_SURFACE

// Used in Standard Terrain shader
#ifdef TERRAIN_GBUFFER
GBufferFragOutput SplatmapFragment(Varyings IN)
#else
void SplatmapFragment(
    Varyings IN
    , out half4 outColor : SV_Target0
#ifdef _WRITE_RENDERING_LAYERS
    , out uint outRenderingLayers : SV_Target1
#endif
    )
#endif
{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(IN);
#ifdef _ALPHATEST_ON
    ClipHoles(IN.uvMainAndLM.xy);
#endif

    half3 normalTS = half3(0.0h, 0.0h, 1.0h);
#ifdef TERRAIN_SPLAT_BASEPASS
    half3 albedo = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, IN.uvMainAndLM.xy).rgb;
    half smoothness = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, IN.uvMainAndLM.xy).a;
    half metallic = SAMPLE_TEXTURE2D(_MetallicTex, sampler_MetallicTex, IN.uvMainAndLM.xy).r;
    half alpha = 1;
    half occlusion = 1;
#else

    half4 hasMask = half4(_LayerHasMask0, _LayerHasMask1, _LayerHasMask2, _LayerHasMask3);
    half4 masks[4];
    ComputeMasks(masks, hasMask, IN.uvSplat01, IN.uvSplat23);

    float2 splatUV = (IN.uvMainAndLM.xy * (_Control_TexelSize.zw - 1.0f) + 0.5f) * _Control_TexelSize.xy;
    half4 splatControl = SAMPLE_TEXTURE2D(_Control, sampler_Control, splatUV);

    half alpha = dot(splatControl, 1.0h);
#ifdef _TERRAIN_BLEND_HEIGHT
    // disable Height Based blend when there are more than 4 layers (multi-pass breaks the normalization)
    if (_NumLayersCount <= 4)
        HeightBasedSplatModify(splatControl, masks);
#endif

    half weight;
    half4 mixedDiffuse;
    half4 defaultSmoothness;
    SplatmapMix(IN.uvMainAndLM, IN.uvSplat01, IN.uvSplat23, splatControl, weight, mixedDiffuse, defaultSmoothness, normalTS);
    half3 albedo = mixedDiffuse.rgb;

    half4 defaultMetallic = half4(_Metallic0, _Metallic1, _Metallic2, _Metallic3);
    half4 defaultOcclusion = half4(_MaskMapRemapScale0.g, _MaskMapRemapScale1.g, _MaskMapRemapScale2.g, _MaskMapRemapScale3.g) +
                            half4(_MaskMapRemapOffset0.g, _MaskMapRemapOffset1.g, _MaskMapRemapOffset2.g, _MaskMapRemapOffset3.g);

    half4 maskSmoothness = half4(masks[0].a, masks[1].a, masks[2].a, masks[3].a);
    defaultSmoothness = lerp(defaultSmoothness, maskSmoothness, hasMask);
    half smoothness = dot(splatControl, defaultSmoothness);

    half4 maskMetallic = half4(masks[0].r, masks[1].r, masks[2].r, masks[3].r);
    defaultMetallic = lerp(defaultMetallic, maskMetallic, hasMask);
    half metallic = dot(splatControl, defaultMetallic);

    half4 maskOcclusion = half4(masks[0].g, masks[1].g, masks[2].g, masks[3].g);
    defaultOcclusion = lerp(defaultOcclusion, maskOcclusion, hasMask);
    half occlusion = dot(splatControl, defaultOcclusion);
    #if defined(INCA_PBR_V3_SURFACE)
    // INCA V6: preserve macro TerrainLayer and manually aligned biome orientation.
    float2 worldXZ = IN.positionWS.xz;
    float2 worldDX = ddx(worldXZ);
    float2 worldDY = ddy(worldXZ);
    float2 mapSize = max(_INCAMapSize.xy, float2(1.0, 1.0));
    float2 biomeNoiseUV = worldXZ / max(_INCAEdgeSize, 1.0);
    float2 warp = float2(IncaValueNoise(biomeNoiseUV + float2(5.3, 19.1)),
                        IncaValueNoise(biomeNoiseUV + float2(47.7, 8.2))) * 2.0 - 1.0;
    float2 mapUV = saturate((worldXZ + warp * _INCAEdgeVariation - _INCAMapOrigin.xy) / mapSize);
    mapUV = lerp(mapUV, 1.0 - mapUV, step(0.5, float2(_INCAFlipX, _INCAFlipZ)));

    // Request a minimum texture filtering footprint in meters, implemented
    // with mipmapped masks rather than expensive repeated mask taps.
    // Preserve regular screen derivatives when they already cover a larger area.
    // All eight masks MUST have mipmaps and Trilinear filtering.
    float2 maskDX = ddx(mapUV);
    float2 maskDY = ddy(mapUV);
    float footprint = max(length(maskDX * mapSize), length(maskDY * mapSize));
    if (_INCABiomeBlend > footprint)
    {
        maskDX = float2(_INCABiomeBlend / mapSize.x, 0.0);
        maskDY = float2(0.0, _INCABiomeBlend / mapSize.y);
    }
    float4 masks0 = float4(
        SAMPLE_TEXTURE2D_GRAD(_INCAJancaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCAPunaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCASuniMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCAQuechuaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r);
    float4 masks1 = float4(
        SAMPLE_TEXTURE2D_GRAD(_INCAYungaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCARupaRupaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCAChalaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r,
        SAMPLE_TEXTURE2D_GRAD(_INCAOmaguaMask, sampler_INCAQuechuaMask, mapUV, maskDX, maskDY).r);
    masks0=saturate(masks0); masks1=saturate(masks1);
    float fadeEnd = max(1.0,min(_INCAFade,_TerrainBasemapDistance*0.9));
    half distanceFade = (half)(1.0-smoothstep(fadeEnd*0.5,fadeEnd,distance(_WorldSpaceCameraPos,IN.positionWS)));
    // Keep exactly the V3 macro normal and AO response, also when PBR is off.
    normalTS = normalize(lerp(half3(0,0,1),normalTS,_INCAMacroNormal));
    occlusion = lerp(1.0h,occlusion,_INCAAO);
    float maskSum = dot(masks0,float4(1,1,1,1))+dot(masks1,float4(1,1,1,1));
    [branch] if (_INCAPreview > 0.5 || (distanceFade*_INCADetail*min(maskSum,1.0) > 0.001))
    {
        float coverage;
        float footprintWS = max(length(worldDX),length(worldDY));
        IncaMaterialMix mixW = IncaDistribution(worldXZ,masks0,masks1,footprintWS,coverage);
        if (_INCAPreview > 0.5)
        {
            float3 preview = 0.0;
            float previewCoverage;
            if (_INCAPreview < 1.5)
            {
                preview = masks0.x*float3(0.90,0.93,0.97) + masks0.y*float3(0.50,0.45,0.82)
                        + masks0.z*float3(0.85,0.52,0.08) + masks0.w*float3(0.12,0.68,0.12)
                        + masks1.x*float3(0.83,0.29,0.10) + masks1.y*float3(0.03,0.34,0.16)
                        + masks1.z*float3(0.95,0.76,0.35) + masks1.w*float3(0.03,0.57,0.53);
                preview /= max(maskSum,0.0001);
                previewCoverage = saturate(maskSum);
            }
            else
            {
                preview += mixW.a.x*float3(0.12,0.67,0.12);
                preview += mixW.a.y*float3(0.68,0.78,0.14);
                preview += mixW.a.z*float3(0.4,0.43,0.47);
                preview += mixW.a.w*float3(0.18,0.26,0.7);
                preview += mixW.b.x*float3(0.86,0.46,0.17);
                preview += mixW.b.y*float3(0.64,0.3,0.5);
                preview += mixW.b.z*float3(0.86,0.84,0.77);
                preview += mixW.b.w*float3(0.4,0.36,0.3);
                preview += mixW.c.x*float3(0.72,0.57,0.46);
                preview += mixW.c.y*float3(0.9,0.95,1);
                preview += mixW.c.z*float3(0.8,0.35,0.19);
                preview += mixW.c.w*float3(0.21,0.12,0.08);
                preview += mixW.d.x*float3(0.29,0.5,0.16);
                preview += mixW.d.y*float3(0.09,0.42,0.2);
                preview += mixW.d.z*float3(0.5,0.25,0.09);
                previewCoverage = coverage;
            }
            albedo = lerp(half3(0.04,0.04,0.04),(half3)preview,(half)previewCoverage);
            normalTS=half3(0,0,1); occlusion=1; smoothness=0; metallic=0;
        }
        else
        {
            half strength = saturate(distanceFade*_INCADetail*(half)coverage);
            [branch] if (strength > 0.001h)
            {
                float2 patchUV = worldXZ / max(_INCAPatchSize,0.5);
                half patchNoise = (half)(IncaValueNoise(IncaRotateUV(patchUV))*0.75 +
                    IncaValueNoise(IncaRotateUV(patchUV)*1.91+float2(25.3,9.6))*0.25);
                half blend2 = smoothstep(0.15h,0.85h,patchNoise)*saturate(_INCAAntiTiling);
                half3 dc=0; float3 refColor=0; half3 dn=0; half rough=0; float sampledWeight=0;
                INCA_SAMPLE_MATERIAL(_INCAQuechua, mixW.a.x, (float2(17.10,31.70)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCASuni, mixW.a.y, (float2(30.80,53.00)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCAAerialRocks, mixW.a.z, (float2(44.50,74.30)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCARockyTerrain, mixW.a.w, (float2(58.20,95.60)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCADryGround, mixW.b.x, (float2(71.90,116.90)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCAPuna, mixW.b.y, (float2(85.60,138.20)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCARocksGround, mixW.b.z, (float2(99.30,159.50)), INCA_ROUGH_MAP)
                INCA_SAMPLE_MATERIAL(_INCARockyTerrainBase, mixW.b.w, (float2(113.00,180.80)), INCA_ROUGH_A_R)
                INCA_SAMPLE_MATERIAL(_INCARockGround02, mixW.c.x, (float2(126.70,202.10)), INCA_ROUGH_A_G)
                INCA_SAMPLE_MATERIAL(_INCASnow, mixW.c.y, (float2(140.40,223.40)), INCA_ROUGH_A_B)
                INCA_SAMPLE_MATERIAL(_INCARedMud, mixW.c.z, (float2(154.10,244.70)), INCA_ROUGH_A_A)
                INCA_SAMPLE_MATERIAL(_INCAMudForest, mixW.c.w, (float2(167.80,266.00)), INCA_ROUGH_B_R)
                INCA_SAMPLE_MATERIAL(_INCAForestLeaves03, mixW.d.x, (float2(181.50,287.30)), INCA_ROUGH_B_G)
                INCA_SAMPLE_MATERIAL(_INCAForestLeaves04, mixW.d.y, (float2(195.20,308.60)), INCA_ROUGH_B_B)
                INCA_SAMPLE_MATERIAL(_INCADryDecayLeaves, mixW.d.z, (float2(208.90,329.90)), INCA_ROUGH_B_A)
                if (sampledWeight > 0.0001)
                {
                    dc /= sampledWeight; refColor /= sampledWeight;
                    dn = normalize(dn); rough /= sampledWeight;
                    // High-frequency deviation from each texture's coarsest mip:
                    // neutral on average, no wholesale mixing of the Gaea color with brown/green PBR albedo.
                    float3 delta = (float3)dc - refColor;
                    float lumDelta = dot(delta,float3(0.2126,0.7152,0.0722));
                    float3 chromaDelta = delta - lumDelta;
                    float3 colorDelta = lumDelta*_INCAV6Luminance + chromaDelta*_INCAColor;
                    half3 detailColor = (half3)saturate((float3)albedo + colorDelta);
                    albedo = lerp(albedo,detailColor,strength);
                    normalTS = normalize(half3(normalTS.xy + dn.xy*strength,max(0.1h,normalTS.z)));
                    smoothness = lerp(smoothness,1.0h-rough,strength);
                }
            }
        }
    }
    #endif // INCA_PBR_V3_SURFACE
#endif

    InputData inputData;
    InitializeInputData(IN, normalTS, inputData);
    SetupTerrainDebugTextureData(inputData, IN.uvMainAndLM.xy);

#if defined(_DBUFFER)
    half3 specular = half3(0.0h, 0.0h, 0.0h);
    ApplyDecal(IN.clipPos,
        albedo,
        specular,
        inputData.normalWS,
        metallic,
        occlusion,
        smoothness);
#endif

    InitializeBakedGIData(IN, inputData);

#ifdef TERRAIN_GBUFFER

    BRDFData brdfData;
    InitializeBRDFData(albedo, metallic, /* specular */ half3(0.0h, 0.0h, 0.0h), smoothness, alpha, brdfData);

    // Baked lighting.
    half4 color;
    Light mainLight = GetMainLight(inputData.shadowCoord, inputData.positionWS, inputData.shadowMask);
    MixRealtimeAndBakedGI(mainLight, inputData.normalWS, inputData.bakedGI, inputData.shadowMask);
    color.rgb = GlobalIllumination(brdfData, (BRDFData)0, 0, inputData.bakedGI, occlusion, inputData.positionWS,
                                   inputData.normalWS, inputData.viewDirectionWS, inputData.normalizedScreenSpaceUV);
    color.a = alpha;
    SplatmapFinalColor(color, inputData.fogCoord);

    // Dynamic lighting: emulate SplatmapFinalColor() by scaling gbuffer material properties. This will not give the same results
    // as forward renderer because we apply blending pre-lighting instead of post-lighting.
    // Blending of smoothness and normals is also not correct but close enough?
    brdfData.albedo.rgb *= alpha;
    brdfData.diffuse.rgb *= alpha;
    brdfData.specular.rgb *= alpha;
    brdfData.reflectivity *= alpha;
    inputData.normalWS = inputData.normalWS * alpha;
    smoothness *= alpha;

    return PackGBuffersBRDFData(brdfData, inputData, smoothness, color.rgb, occlusion);
#else

    half4 color = UniversalFragmentPBR(inputData, albedo, metallic, /* specular */ half3(0.0h, 0.0h, 0.0h), smoothness, occlusion, /* emission */ half3(0, 0, 0), alpha);

    SplatmapFinalColor(color, inputData.fogCoord);

    outColor = half4(color.rgb, 1.0h);

#ifdef _WRITE_RENDERING_LAYERS
    outRenderingLayers = EncodeMeshRenderingLayer();
#endif
#endif
}

// Shadow pass

// Shadow Casting Light geometric parameters. These variables are used when applying the shadow Normal Bias and are set by UnityEngine.Rendering.Universal.ShadowUtils.SetupShadowCasterConstantBuffer in com.unity.render-pipelines.universal/Runtime/ShadowUtils.cs
// For Directional lights, _LightDirection is used when applying shadow Normal Bias.
// For Spot lights and Point lights, _LightPosition is used to compute the actual light direction because it is different at each shadow caster geometry vertex.
float3 _LightDirection;
float3 _LightPosition;

struct AttributesLean
{
    float4 position     : POSITION;
    float3 normalOS       : NORMAL;
    float2 texcoord     : TEXCOORD0;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct VaryingsLean
{
    float4 clipPos      : SV_POSITION;
    float2 texcoord     : TEXCOORD0;
    UNITY_VERTEX_OUTPUT_STEREO
};

VaryingsLean ShadowPassVertex(AttributesLean v)
{
    VaryingsLean o = (VaryingsLean)0;
    UNITY_SETUP_INSTANCE_ID(v);
    TerrainInstancing(v.position, v.normalOS, v.texcoord);

    float3 positionWS = TransformObjectToWorld(v.position.xyz);
    float3 normalWS = TransformObjectToWorldNormal(v.normalOS);

#if _CASTING_PUNCTUAL_LIGHT_SHADOW
    float3 lightDirectionWS = normalize(_LightPosition - positionWS);
#else
    float3 lightDirectionWS = _LightDirection;
#endif

    float4 clipPos = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDirectionWS));

#if UNITY_REVERSED_Z
    clipPos.z = min(clipPos.z, UNITY_NEAR_CLIP_VALUE);
#else
    clipPos.z = max(clipPos.z, UNITY_NEAR_CLIP_VALUE);
#endif

    o.clipPos = clipPos;

    o.texcoord = v.texcoord;

    return o;
}

half4 ShadowPassFragment(VaryingsLean IN) : SV_TARGET
{
#ifdef _ALPHATEST_ON
    ClipHoles(IN.texcoord);
#endif
    return 0;
}

// Depth pass

VaryingsLean DepthOnlyVertex(AttributesLean v)
{
    VaryingsLean o = (VaryingsLean)0;
    UNITY_SETUP_INSTANCE_ID(v);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    TerrainInstancing(v.position, v.normalOS);
    o.clipPos = TransformObjectToHClip(v.position.xyz);
    o.texcoord = v.texcoord;
    return o;
}

half4 DepthOnlyFragment(VaryingsLean IN) : SV_TARGET
{
#ifdef _ALPHATEST_ON
    ClipHoles(IN.texcoord);
#endif
#ifdef SCENESELECTIONPASS
    // We use depth prepass for scene selection in the editor, this code allow to output the outline correctly
    return half4(_ObjectId, _PassValue, 1.0, 1.0);
#endif
    return IN.clipPos.z;
}

#endif
