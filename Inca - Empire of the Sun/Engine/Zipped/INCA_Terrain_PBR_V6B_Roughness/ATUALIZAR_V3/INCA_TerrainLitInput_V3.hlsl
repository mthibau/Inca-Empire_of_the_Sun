#ifndef UNIVERSAL_TERRAIN_LIT_INPUT_INCLUDED
#define UNIVERSAL_TERRAIN_LIT_INPUT_INCLUDED

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/CommonMaterial.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/SurfaceInput.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/DebugMipmapStreamingMacros.hlsl"

CBUFFER_START(UnityPerMaterial)
    float4 _INCAMapOrigin, _INCAMapSize;
    float _INCAFlipX, _INCAFlipZ, _INCAColor, _INCADetail, _INCANormal, _INCAMacroNormal, _INCAAO, _INCAFade;
    float _INCABiomeBlend, _INCAEdgeVariation, _INCAEdgeSize;
    float _INCAAntiTiling, _INCAPatchSize, _INCASecondaryScale;
    float _INCAQuechuaSize;
    float _INCASuniSize;
    float _INCAPunaSize;
    float _INCAMaterialPatch, _INCAMaterialBlend, _INCAMaterialWarp, _INCAPreview;
    float _INCAQLeafy, _INCAQSparse, _INCAQAerial, _INCAQRocky, _INCAQDry, _INCAQDryRocks, _INCAQGroundRocks;
    float _INCASLeafy, _INCASSparse, _INCASAerial, _INCASRocky, _INCASDry, _INCASDryRocks, _INCASGroundRocks;
    float _INCAPLeafy, _INCAPSparse, _INCAPAerial, _INCAPRocky, _INCAPDry, _INCAPDryRocks, _INCAPGroundRocks;
    float _INCAQuechuaNormalStrength;
    float _INCASuniNormalStrength;
    float _INCAAerialRocksNormalStrength, _INCAAerialRocksSize;
    float _INCARockyTerrainNormalStrength, _INCARockyTerrainSize;
    float _INCADryGroundNormalStrength, _INCADryGroundSize;
    float _INCAPunaNormalStrength;
    float _INCARocksGroundNormalStrength, _INCARocksGroundSize;

    float _INCARoughnessInfluenceA, _INCARoughnessInfluenceB;
    float _INCARockyTerrainBaseRoughnessOffset;
    float _INCARockGround02RoughnessOffset;
    float _INCASnowRoughnessOffset;
    float _INCARedMudRoughnessOffset;
    float _INCAMudForestRoughnessOffset;
    float _INCAForestLeaves03RoughnessOffset;
    float _INCAForestLeaves04RoughnessOffset;
    float _INCADryDecayLeavesRoughnessOffset;

    // INCA V6 extension: material values only; no new keywords.
    float _INCAV6VariationSize, _INCAV6VariationAmount, _INCAV6VariationWarp, _INCAV6Luminance;
    float _INCAJSnow, _INCAJRockyBase, _INCAJRocky, _INCAJRockGround02;
    float _INCAYRedMud, _INCAYSparse, _INCAYDryRocks, _INCAYAerial;
    float _INCARLeaves03, _INCARMudForest, _INCARLeaves04, _INCARDryLeaves;
    float _INCACDry, _INCACDryRocks, _INCACRockGround02;
    float _INCAOMudForest, _INCAOLeaves04, _INCAOLeaves03, _INCAODryLeaves;
    float _INCARockyTerrainBaseSize, _INCARockyTerrainBaseNormalStrength;
    float _INCARockGround02Size, _INCARockGround02NormalStrength;
    float _INCASnowSize, _INCASnowNormalStrength;
    float _INCARedMudSize, _INCARedMudNormalStrength;
    float _INCAMudForestSize, _INCAMudForestNormalStrength;
    float _INCAForestLeaves03Size, _INCAForestLeaves03NormalStrength;
    float _INCAForestLeaves04Size, _INCAForestLeaves04NormalStrength;
    float _INCADryDecayLeavesSize, _INCADryDecayLeavesNormalStrength;

    float4 _MainTex_ST;
    half4 _BaseColor;
    half _Cutoff;

    UNITY_TEXTURE_STREAMING_DEBUG_VARS_FOR_TEX(_Control);
    float4 _Splat0_TexelSize, _Splat1_TexelSize, _Splat2_TexelSize, _Splat3_TexelSize;
    UNITY_TEXTURE_STREAMING_DEBUG_VARS_FOR_TEX(_Splat0);
    UNITY_TEXTURE_STREAMING_DEBUG_VARS_FOR_TEX(_Splat1);
    UNITY_TEXTURE_STREAMING_DEBUG_VARS_FOR_TEX(_Splat2);
    UNITY_TEXTURE_STREAMING_DEBUG_VARS_FOR_TEX(_Splat3);
CBUFFER_END

#define _Surface 0.0 // Terrain is always opaque

CBUFFER_START(_Terrain)
    half _NormalScale0, _NormalScale1, _NormalScale2, _NormalScale3;
    half _Metallic0, _Metallic1, _Metallic2, _Metallic3;
    half _Smoothness0, _Smoothness1, _Smoothness2, _Smoothness3;
    half4 _DiffuseRemapScale0, _DiffuseRemapScale1, _DiffuseRemapScale2, _DiffuseRemapScale3;
    half4 _MaskMapRemapOffset0, _MaskMapRemapOffset1, _MaskMapRemapOffset2, _MaskMapRemapOffset3;
    half4 _MaskMapRemapScale0, _MaskMapRemapScale1, _MaskMapRemapScale2, _MaskMapRemapScale3;

    float4 _Control_ST;
    float4 _Control_TexelSize;
    half _DiffuseHasAlpha0, _DiffuseHasAlpha1, _DiffuseHasAlpha2, _DiffuseHasAlpha3;
    half _LayerHasMask0, _LayerHasMask1, _LayerHasMask2, _LayerHasMask3;
    half _SmoothnessSource0, _SmoothnessSource1, _SmoothnessSource2, _SmoothnessSource3;
    half4 _Splat0_ST, _Splat1_ST, _Splat2_ST, _Splat3_ST;
    half _HeightTransition;
    half _NumLayersCount;
    float _TerrainBasemapDistance;

#ifdef UNITY_INSTANCING_ENABLED
    float4 _TerrainHeightmapRecipSize;   // float4(1.0f/width, 1.0f/height, 1.0f/(width-1), 1.0f/(height-1))
#endif
    float4 _TerrainHeightmapScale;       // float4(hmScale.x, hmScale.y / (float)(kMaxHeight), hmScale.z, 0.0f)
    #ifdef SCENESELECTIONPASS
    int _ObjectId;
    int _PassValue;
    #endif
CBUFFER_END

TEXTURE2D(_INCAQuechuaMask); SAMPLER(sampler_INCAQuechuaMask);
TEXTURE2D(_INCASuniMask);
TEXTURE2D(_INCAPunaMask);
TEXTURE2D(_INCAQuechuaDiffuse); SAMPLER(sampler_INCAQuechuaDiffuse);
TEXTURE2D(_INCAQuechuaNormal);
TEXTURE2D(_INCAQuechuaRoughness);
TEXTURE2D(_INCASuniDiffuse);
TEXTURE2D(_INCASuniNormal);
TEXTURE2D(_INCASuniRoughness);
TEXTURE2D(_INCAPunaDiffuse);
TEXTURE2D(_INCAPunaNormal);
TEXTURE2D(_INCAPunaRoughness);
TEXTURE2D(_INCAAerialRocksDiffuse);
TEXTURE2D(_INCAAerialRocksNormal);
TEXTURE2D(_INCAAerialRocksRoughness);
TEXTURE2D(_INCARockyTerrainDiffuse);
TEXTURE2D(_INCARockyTerrainNormal);
TEXTURE2D(_INCARockyTerrainRoughness);
TEXTURE2D(_INCADryGroundDiffuse);
TEXTURE2D(_INCADryGroundNormal);
TEXTURE2D(_INCADryGroundRoughness);
TEXTURE2D(_INCARocksGroundDiffuse);
TEXTURE2D(_INCARocksGroundNormal);
TEXTURE2D(_INCARocksGroundRoughness);

TEXTURE2D(_INCARoughnessPackA);
TEXTURE2D(_INCARoughnessPackB);

TEXTURE2D(_INCAJancaMask);
TEXTURE2D(_INCAYungaMask);
TEXTURE2D(_INCARupaRupaMask);
TEXTURE2D(_INCAChalaMask);
TEXTURE2D(_INCAOmaguaMask);
TEXTURE2D(_INCARockyTerrainBaseDiffuse);
TEXTURE2D(_INCARockyTerrainBaseNormal);
TEXTURE2D(_INCARockGround02Diffuse);
TEXTURE2D(_INCARockGround02Normal);
TEXTURE2D(_INCASnowDiffuse);
TEXTURE2D(_INCASnowNormal);
TEXTURE2D(_INCARedMudDiffuse);
TEXTURE2D(_INCARedMudNormal);
TEXTURE2D(_INCAMudForestDiffuse);
TEXTURE2D(_INCAMudForestNormal);
TEXTURE2D(_INCAForestLeaves03Diffuse);
TEXTURE2D(_INCAForestLeaves03Normal);
TEXTURE2D(_INCAForestLeaves04Diffuse);
TEXTURE2D(_INCAForestLeaves04Normal);
TEXTURE2D(_INCADryDecayLeavesDiffuse);
TEXTURE2D(_INCADryDecayLeavesNormal);

TEXTURE2D(_Control);    SAMPLER(sampler_Control);
TEXTURE2D(_Splat0);     SAMPLER(sampler_Splat0);
TEXTURE2D(_Splat1);     SAMPLER(sampler_Splat1);
TEXTURE2D(_Splat2);     SAMPLER(sampler_Splat2);
TEXTURE2D(_Splat3);     SAMPLER(sampler_Splat3);

TEXTURE2D(_Normal0);     SAMPLER(sampler_Normal0);
TEXTURE2D(_Normal1);     SAMPLER(sampler_Normal1);
TEXTURE2D(_Normal2);     SAMPLER(sampler_Normal2);
TEXTURE2D(_Normal3);     SAMPLER(sampler_Normal3);

TEXTURE2D(_Mask0);      SAMPLER(sampler_Mask0);
TEXTURE2D(_Mask1);      SAMPLER(sampler_Mask1);
TEXTURE2D(_Mask2);      SAMPLER(sampler_Mask2);
TEXTURE2D(_Mask3);      SAMPLER(sampler_Mask3);

TEXTURE2D(_MainTex);       SAMPLER(sampler_MainTex);
TEXTURE2D(_SpecGlossMap);  SAMPLER(sampler_SpecGlossMap);
TEXTURE2D(_MetallicTex);   SAMPLER(sampler_MetallicTex);

#if defined(UNITY_INSTANCING_ENABLED) && defined(_TERRAIN_INSTANCED_PERPIXEL_NORMAL)
#define ENABLE_TERRAIN_PERPIXEL_NORMAL
#endif

#ifdef UNITY_INSTANCING_ENABLED
TYPED_TEXTURE2D(float4, _TerrainHeightmapTexture);
TEXTURE2D(_TerrainNormalmapTexture);
SAMPLER(sampler_TerrainNormalmapTexture);
#endif

UNITY_INSTANCING_BUFFER_START(Terrain)
UNITY_DEFINE_INSTANCED_PROP(float4, _TerrainPatchInstanceData)  // float4(xBase, yBase, skipScale, ~)
UNITY_INSTANCING_BUFFER_END(Terrain)

#ifdef _ALPHATEST_ON
TEXTURE2D(_TerrainHolesTexture);
SAMPLER(sampler_TerrainHolesTexture);

float SampleTerrainHolesTexture(float2 uv)
{
    return SAMPLE_TEXTURE2D(_TerrainHolesTexture, sampler_TerrainHolesTexture, uv).r;
}

void ClipHoles(float2 uv)
{
    float hole = SampleTerrainHolesTexture(uv);
    // Fixes bug where compression is enabled and 0 isn't actually 0 but low like 1/2047. (UUM-61913)
    float epsilon = 0.0005f;
    clip(hole < epsilon ? -1 : 1);
}
#endif

#define SampleLayerAlbedo(i) (SAMPLE_TEXTURE2D(_Splat##i, sampler_Splat0, splat##i##uv) * half4(_DiffuseRemapScale##i.rgb, 1.0h))

#ifdef _NORMALMAP
    #define SampleLayerNormal(i) UnpackNormalScale(SAMPLE_TEXTURE2D(_Normal##i, sampler_Normal0, splat##i##uv), _NormalScale##i)
#else
    #define SampleLayerNormal(i) half3(0.0, 0.0, 1.0)
#endif

#ifdef _MASKMAP
    #define SampleLayerMasks(i) (_MaskMapRemapOffset##i + _MaskMapRemapScale##i * lerp(0.5h, SAMPLE_TEXTURE2D(_Mask##i, sampler_Mask0, splat##i##uv), _LayerHasMask##i));
#else
    #define SampleLayerMasks(i) (_MaskMapRemapOffset##i + _MaskMapRemapScale##i * 0.5h);
#endif

half4 SampleMetallicSpecGloss(float2 uv, half albedoAlpha)
{
    half4 specGloss;
    specGloss = SAMPLE_TEXTURE2D(_MetallicTex, sampler_MetallicTex, uv);
    specGloss.a = albedoAlpha;
    return specGloss;
}

inline void InitializeStandardLitSurfaceData(float2 uv, out SurfaceData outSurfaceData)
{
    outSurfaceData = (SurfaceData)0;
    half4 albedoSmoothness = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, uv);
    outSurfaceData.alpha = 1;

    half4 specGloss = SampleMetallicSpecGloss(uv, albedoSmoothness.a);
    outSurfaceData.albedo = albedoSmoothness.rgb;

    outSurfaceData.metallic = specGloss.r;
    outSurfaceData.specular = half3(0.0h, 0.0h, 0.0h);

    outSurfaceData.smoothness = specGloss.a;
    outSurfaceData.normalTS = SampleNormal(uv, TEXTURE2D_ARGS(_BumpMap, sampler_BumpMap));
    outSurfaceData.occlusion = 1;
    outSurfaceData.emission = 0;
}

void TerrainInstancing(inout float4 positionOS, inout float3 normal, inout float2 uv)
{
#ifdef UNITY_INSTANCING_ENABLED
    float2 patchVertex = positionOS.xy;
    float4 instanceData = UNITY_ACCESS_INSTANCED_PROP(Terrain, _TerrainPatchInstanceData);

    float2 sampleCoords = (patchVertex.xy + instanceData.xy) * instanceData.z; // (xy + float2(xBase,yBase)) * skipScale
    float height = UnpackHeightmap(_TerrainHeightmapTexture.Load(int3(sampleCoords, 0)));

    positionOS.xz = sampleCoords * _TerrainHeightmapScale.xz;
    positionOS.y = height * _TerrainHeightmapScale.y;

#ifdef ENABLE_TERRAIN_PERPIXEL_NORMAL
    normal = float3(0, 1, 0);
#else
    normal = _TerrainNormalmapTexture.Load(int3(sampleCoords, 0)).rgb * 2 - 1;
#endif
    uv = sampleCoords * _TerrainHeightmapRecipSize.zw;
#endif
}

void TerrainInstancing(inout float4 positionOS, inout float3 normal)
{
    float2 uv = { 0, 0 };
    TerrainInstancing(positionOS, normal, uv);
}

void TerrainInstancing(inout float4 positionOS)
{
    float3 normal = { 0, 0, 0 };
    TerrainInstancing(positionOS, normal);
}
#endif
