Shader "INCA/Terrain PBR V3"
{
    Properties
    {
        [Header(INCA V6 Global Biome Masks)]
        _INCAQuechuaMask("Quechua Mask", 2D) = "black" {}
        _INCASuniMask("Suni Mask", 2D) = "black" {}
        _INCAPunaMask("Puna Mask", 2D) = "black" {}
        _INCAJancaMask("Janca Mask", 2D) = "black" {}
        _INCAYungaMask("Yunga Mask", 2D) = "black" {}
        _INCARupaRupaMask("Rupa Rupa Mask", 2D) = "black" {}
        _INCAChalaMask("Chala Mask", 2D) = "black" {}
        _INCAOmaguaMask("Omagua Mask", 2D) = "black" {}
        _INCAMapOrigin("Map Origin XZ", Vector) = (0,0,0,0)
        _INCAMapSize("Map Size XZ", Vector) = (6000,6000,0,0)
        _INCAFlipX("Mask Flip X", Range(0,1)) = 0
        _INCAFlipZ("Mask Flip Z", Range(0,1)) = 0
        _INCAColor("PBR Color Influence", Range(0,1)) = 0.2
        _INCADetail("Micro Detail Strength", Range(0,1)) = 0.65
        _INCANormal("PBR Normal Strength", Range(0,2)) = 1
        _INCAMacroNormal("Gaea Normal Strength", Range(0,1)) = 0.25
        _INCAAO("AO Strength", Range(0,1)) = 0.35
        _INCAFade("Detail Fade Distance (m)", Float) = 300
        [Header(Biome Transitions)]
        _INCABiomeBlend("Biome Blend Width (m)", Range(0,150)) = 30
        _INCAEdgeVariation("Biome Edge Variation (m)", Range(0,50)) = 10
        _INCAEdgeSize("Biome Variation Size (m)", Float) = 85
        [Header(Anti Tiling)]
        _INCAAntiTiling("Anti Tiling Strength", Range(0,1)) = 0.85
        _INCAPatchSize("Variation Patch Size (m)", Float) = 18
        _INCASecondaryScale("Secondary Texture Scale", Range(1,3)) = 1.63
        [Header(Continuous Material Distribution)]
        [HideInInspector] _INCAMaterialPatch("Material Patch Size (m)", Range(5,200)) = 45
        [HideInInspector] _INCAMaterialBlend("Material Blend Width (m)", Range(0.1,30)) = 7
        [HideInInspector] _INCAMaterialWarp("Material Edge Variation (m)", Range(0,25)) = 4
        _INCAV6VariationSize("Material Variation Size (m)", Range(2,100)) = 14
        _INCAV6VariationAmount("Material Variation Amount", Range(0,0.95)) = 0.75
        _INCAV6VariationWarp("Material Variation Warp (m)", Range(0,10)) = 2.5
        _INCAV6Luminance("PBR Luminance Detail", Range(0,1)) = 0.65
        [Enum(Off,0,Biomes,1,Materials,2)] _INCAPreview("Distribution Preview", Float) = 0
        [Header(Quechua Material Percentages)]
        _INCAQLeafy("Leafy Grass (%)", Range(0,100)) = 45
        _INCAQSparse("Sparse Grass (%)", Range(0,100)) = 25
        _INCAQAerial("Aerial Rocks 02 (%)", Range(0,100)) = 15
        _INCAQRocky("Rocky Terrain 02 (%)", Range(0,100)) = 5
        _INCAQDry("Dry Ground 01 (%)", Range(0,100)) = 10
        _INCAQDryRocks("Dry Ground Rocks (%)", Range(0,100)) = 0
        _INCAQGroundRocks("Rocks Ground 01 (%)", Range(0,100)) = 0
        [Header(Suni Material Percentages)]
        _INCASLeafy("Leafy Grass (%)", Range(0,100)) = 0
        _INCASSparse("Sparse Grass (%)", Range(0,100)) = 35
        _INCASAerial("Aerial Rocks 02 (%)", Range(0,100)) = 25
        _INCASRocky("Rocky Terrain 02 (%)", Range(0,100)) = 15
        _INCASDry("Dry Ground 01 (%)", Range(0,100)) = 5
        _INCASDryRocks("Dry Ground Rocks (%)", Range(0,100)) = 20
        _INCASGroundRocks("Rocks Ground 01 (%)", Range(0,100)) = 0
        [Header(Puna Material Percentages)]
        _INCAPLeafy("Leafy Grass (%)", Range(0,100)) = 0
        _INCAPSparse("Sparse Grass (%)", Range(0,100)) = 35
        _INCAPAerial("Aerial Rocks 02 (%)", Range(0,100)) = 0
        _INCAPRocky("Rocky Terrain 02 (%)", Range(0,100)) = 15
        _INCAPDry("Dry Ground 01 (%)", Range(0,100)) = 5
        _INCAPDryRocks("Dry Ground Rocks (%)", Range(0,100)) = 25
        _INCAPGroundRocks("Rocks Ground 01 (%)", Range(0,100)) = 20
        [Header(Leafy Grass)]
        [NoScaleOffset] _INCAQuechuaDiffuse("Leafy Grass Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAQuechuaNormal("Leafy Grass Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCAQuechuaRoughness("Leafy Grass Roughness", 2D) = "white" {}
        _INCAQuechuaSize("Leafy Grass Repeat Size (m)", Float) = 2
        _INCAQuechuaNormalStrength("Leafy Grass Normal Strength", Range(0,2)) = 0.7
        [Header(Sparse Grass)]
        [NoScaleOffset] _INCASuniDiffuse("Sparse Grass Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCASuniNormal("Sparse Grass Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCASuniRoughness("Sparse Grass Roughness", 2D) = "white" {}
        _INCASuniSize("Sparse Grass Repeat Size (m)", Float) = 3
        _INCASuniNormalStrength("Sparse Grass Normal Strength", Range(0,2)) = 0.8
        [Header(Aerial Rocks 02)]
        [NoScaleOffset] _INCAAerialRocksDiffuse("Aerial Rocks 02 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAAerialRocksNormal("Aerial Rocks 02 Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCAAerialRocksRoughness("Aerial Rocks 02 Roughness", 2D) = "white" {}
        _INCAAerialRocksSize("Aerial Rocks 02 Repeat Size (m)", Float) = 5
        _INCAAerialRocksNormalStrength("Aerial Rocks 02 Normal Strength", Range(0,2)) = 1
        [Header(Rocky Terrain 02)]
        [NoScaleOffset] _INCARockyTerrainDiffuse("Rocky Terrain 02 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCARockyTerrainNormal("Rocky Terrain 02 Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCARockyTerrainRoughness("Rocky Terrain 02 Roughness", 2D) = "white" {}
        _INCARockyTerrainSize("Rocky Terrain 02 Repeat Size (m)", Float) = 6
        _INCARockyTerrainNormalStrength("Rocky Terrain 02 Normal Strength", Range(0,2)) = 1
        [Header(Dry Ground 01)]
        [NoScaleOffset] _INCADryGroundDiffuse("Dry Ground 01 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCADryGroundNormal("Dry Ground 01 Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCADryGroundRoughness("Dry Ground 01 Roughness", 2D) = "white" {}
        _INCADryGroundSize("Dry Ground 01 Repeat Size (m)", Float) = 2
        _INCADryGroundNormalStrength("Dry Ground 01 Normal Strength", Range(0,2)) = 0.5
        [Header(Dry Ground Rocks)]
        [NoScaleOffset] _INCAPunaDiffuse("Dry Ground Rocks Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAPunaNormal("Dry Ground Rocks Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCAPunaRoughness("Dry Ground Rocks Roughness", 2D) = "white" {}
        _INCAPunaSize("Dry Ground Rocks Repeat Size (m)", Float) = 3
        _INCAPunaNormalStrength("Dry Ground Rocks Normal Strength", Range(0,2)) = 0.8
        [Header(Rocks Ground 01)]
        [NoScaleOffset] _INCARocksGroundDiffuse("Rocks Ground 01 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCARocksGroundNormal("Rocks Ground 01 Normal", 2D) = "bump" {}
        [NoScaleOffset] _INCARocksGroundRoughness("Rocks Ground 01 Roughness", 2D) = "white" {}
        _INCARocksGroundSize("Rocks Ground 01 Repeat Size (m)", Float) = 3
        _INCARocksGroundNormalStrength("Rocks Ground 01 Normal Strength", Range(0,2)) = 1

        [Header(Janca Material Percentages)]
        _INCAJRocky("Rocky Terrain 02 (%)", Range(0,100)) = 20
        _INCAJRockyBase("Rocky Terrain (%)", Range(0,100)) = 25
        _INCAJRockGround02("Rock Ground 02 (%)", Range(0,100)) = 15
        _INCAJSnow("Snow 01 (%)", Range(0,100)) = 40
        [Header(Yunga Material Percentages)]
        _INCAYSparse("Sparse Grass (%)", Range(0,100)) = 10
        _INCAYAerial("Aerial Rocks 02 (%)", Range(0,100)) = 20
        _INCAYDryRocks("Dry Ground Rocks (%)", Range(0,100)) = 35
        _INCAYRedMud("Red Mud Stones (%)", Range(0,100)) = 35
        [Header(Rupa Rupa Material Percentages)]
        _INCARMudForest("Mud Forest (%)", Range(0,100)) = 25
        _INCARLeaves03("Forest Leaves 03 (%)", Range(0,100)) = 35
        _INCARLeaves04("Forest Leaves 04 (%)", Range(0,100)) = 25
        _INCARDryLeaves("Dry Decay Leaves (%)", Range(0,100)) = 15
        [Header(Chala Material Percentages)]
        _INCACDry("Dry Ground 01 (%)", Range(0,100)) = 55
        _INCACDryRocks("Dry Ground Rocks (%)", Range(0,100)) = 30
        _INCACRockGround02("Rock Ground 02 (%)", Range(0,100)) = 15
        [Header(Omagua Material Percentages)]
        _INCAOMudForest("Mud Forest (%)", Range(0,100)) = 45
        _INCAOLeaves03("Forest Leaves 03 (%)", Range(0,100)) = 15
        _INCAOLeaves04("Forest Leaves 04 (%)", Range(0,100)) = 30
        _INCAODryLeaves("Dry Decay Leaves (%)", Range(0,100)) = 10
        [Header(Packed Roughness Maps V6B)]
        [NoScaleOffset] _INCARoughnessPackA("Packed Roughness A (RGBA)", 2D) = "white" {}
        _INCARoughnessInfluenceA("Packed Roughness A Influence", Range(0,1)) = 0
        [NoScaleOffset] _INCARoughnessPackB("Packed Roughness B (RGBA)", 2D) = "white" {}
        _INCARoughnessInfluenceB("Packed Roughness B Influence", Range(0,1)) = 0
        [Header(Rocky Terrain)]
        [NoScaleOffset] _INCARockyTerrainBaseDiffuse("Rocky Terrain Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCARockyTerrainBaseNormal("Rocky Terrain Normal", 2D) = "bump" {}
        _INCARockyTerrainBaseSize("Rocky Terrain Repeat Size (m)", Float) = 7
        _INCARockyTerrainBaseNormalStrength("Rocky Terrain Normal Strength", Range(0,2)) = 1
        _INCARockyTerrainBaseRoughnessOffset("Rocky Terrain Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Rock Ground 02)]
        [NoScaleOffset] _INCARockGround02Diffuse("Rock Ground 02 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCARockGround02Normal("Rock Ground 02 Normal", 2D) = "bump" {}
        _INCARockGround02Size("Rock Ground 02 Repeat Size (m)", Float) = 4
        _INCARockGround02NormalStrength("Rock Ground 02 Normal Strength", Range(0,2)) = 1
        _INCARockGround02RoughnessOffset("Rock Ground 02 Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Snow 01)]
        [NoScaleOffset] _INCASnowDiffuse("Snow 01 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCASnowNormal("Snow 01 Normal", 2D) = "bump" {}
        _INCASnowSize("Snow 01 Repeat Size (m)", Float) = 4
        _INCASnowNormalStrength("Snow 01 Normal Strength", Range(0,2)) = 0.65
        _INCASnowRoughnessOffset("Snow 01 Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Red Mud Stones)]
        [NoScaleOffset] _INCARedMudDiffuse("Red Mud Stones Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCARedMudNormal("Red Mud Stones Normal", 2D) = "bump" {}
        _INCARedMudSize("Red Mud Stones Repeat Size (m)", Float) = 3
        _INCARedMudNormalStrength("Red Mud Stones Normal Strength", Range(0,2)) = 0.85
        _INCARedMudRoughnessOffset("Red Mud Stones Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Mud Forest)]
        [NoScaleOffset] _INCAMudForestDiffuse("Mud Forest Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAMudForestNormal("Mud Forest Normal", 2D) = "bump" {}
        _INCAMudForestSize("Mud Forest Repeat Size (m)", Float) = 2.5
        _INCAMudForestNormalStrength("Mud Forest Normal Strength", Range(0,2)) = 0.7
        _INCAMudForestRoughnessOffset("Mud Forest Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Forest Leaves 03)]
        [NoScaleOffset] _INCAForestLeaves03Diffuse("Forest Leaves 03 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAForestLeaves03Normal("Forest Leaves 03 Normal", 2D) = "bump" {}
        _INCAForestLeaves03Size("Forest Leaves 03 Repeat Size (m)", Float) = 2
        _INCAForestLeaves03NormalStrength("Forest Leaves 03 Normal Strength", Range(0,2)) = 0.65
        _INCAForestLeaves03RoughnessOffset("Forest Leaves 03 Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Forest Leaves 04)]
        [NoScaleOffset] _INCAForestLeaves04Diffuse("Forest Leaves 04 Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCAForestLeaves04Normal("Forest Leaves 04 Normal", 2D) = "bump" {}
        _INCAForestLeaves04Size("Forest Leaves 04 Repeat Size (m)", Float) = 2
        _INCAForestLeaves04NormalStrength("Forest Leaves 04 Normal Strength", Range(0,2)) = 0.65
        _INCAForestLeaves04RoughnessOffset("Forest Leaves 04 Roughness Offset", Range(-0.5,0.5)) = 0
        [Header(Dry Decay Leaves)]
        [NoScaleOffset] _INCADryDecayLeavesDiffuse("Dry Decay Leaves Diffuse", 2D) = "gray" {}
        [Normal][NoScaleOffset] _INCADryDecayLeavesNormal("Dry Decay Leaves Normal", 2D) = "bump" {}
        _INCADryDecayLeavesSize("Dry Decay Leaves Repeat Size (m)", Float) = 2
        _INCADryDecayLeavesNormalStrength("Dry Decay Leaves Normal Strength", Range(0,2)) = 0.65
        _INCADryDecayLeavesRoughnessOffset("Dry Decay Leaves Roughness Offset", Range(-0.5,0.5)) = 0

        [HideInInspector] [ToggleUI] _EnableHeightBlend("EnableHeightBlend", Float) = 0.0
        _HeightTransition("Height Transition", Range(0, 1.0)) = 0.0
        // Layer count is passed down to guide height-blend enable/disable, due
        // to the fact that heigh-based blend will be broken with multipass.
        [HideInInspector] [PerRendererData] _NumLayersCount ("Total Layer Count", Float) = 1.0

        // set by terrain engine
        [HideInInspector] _Control("Control (RGBA)", 2D) = "red" {}
        [HideInInspector] _Splat3("Layer 3 (A)", 2D) = "grey" {}
        [HideInInspector] _Splat2("Layer 2 (B)", 2D) = "grey" {}
        [HideInInspector] _Splat1("Layer 1 (G)", 2D) = "grey" {}
        [HideInInspector] _Splat0("Layer 0 (R)", 2D) = "grey" {}
        [HideInInspector] _Normal3("Normal 3 (A)", 2D) = "bump" {}
        [HideInInspector] _Normal2("Normal 2 (B)", 2D) = "bump" {}
        [HideInInspector] _Normal1("Normal 1 (G)", 2D) = "bump" {}
        [HideInInspector] _Normal0("Normal 0 (R)", 2D) = "bump" {}
        [HideInInspector] _Mask3("Mask 3 (A)", 2D) = "grey" {}
        [HideInInspector] _Mask2("Mask 2 (B)", 2D) = "grey" {}
        [HideInInspector] _Mask1("Mask 1 (G)", 2D) = "grey" {}
        [HideInInspector] _Mask0("Mask 0 (R)", 2D) = "grey" {}
        [HideInInspector][Gamma] _Metallic0("Metallic 0", Range(0.0, 1.0)) = 0.0
        [HideInInspector][Gamma] _Metallic1("Metallic 1", Range(0.0, 1.0)) = 0.0
        [HideInInspector][Gamma] _Metallic2("Metallic 2", Range(0.0, 1.0)) = 0.0
        [HideInInspector][Gamma] _Metallic3("Metallic 3", Range(0.0, 1.0)) = 0.0
        [HideInInspector] _Smoothness0("Smoothness 0", Range(0.0, 1.0)) = 0.5
        [HideInInspector] _Smoothness1("Smoothness 1", Range(0.0, 1.0)) = 0.5
        [HideInInspector] _Smoothness2("Smoothness 2", Range(0.0, 1.0)) = 0.5
        [HideInInspector] _Smoothness3("Smoothness 3", Range(0.0, 1.0)) = 0.5

        // used in fallback on old cards & base map
        [HideInInspector] _MainTex("BaseMap (RGB)", 2D) = "grey" {}
        [HideInInspector] _BaseColor("Main Color", Color) = (1,1,1,1)

        [HideInInspector] _TerrainHolesTexture("Holes Map (RGB)", 2D) = "white" {}

        [ToggleUI] _EnableInstancedPerPixelNormal("Enable Instanced per-pixel normal", Float) = 1.0
    }

    HLSLINCLUDE

    #pragma multi_compile_fragment __ _ALPHATEST_ON

    ENDHLSL

    SubShader
    {
        Tags { "Queue" = "Geometry-100" "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "UniversalMaterialType" = "Lit" "IgnoreProjector" = "False" "TerrainCompatible" = "True"}

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 4.5

            #pragma vertex SplatmapVert
            #pragma fragment SplatmapFragment

            #define _METALLICSPECGLOSSMAP 1
            #define _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A 1

            // -------------------------------------
            // Universal Pipeline keywords
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma multi_compile _ _LIGHT_LAYERS
            #pragma multi_compile _ _CLUSTER_LIGHT_LOOP
            #pragma multi_compile _ EVALUATE_SH_MIXED EVALUATE_SH_VERTEX
#if defined(UNITY_PLATFORM_META_QUEST)
            #pragma multi_compile _ META_QUEST_ORTHO_PROJ
            #pragma multi_compile _ META_QUEST_NO_SPOTLIGHTS_LIGHT_LOOP
#endif
            #pragma multi_compile_fragment _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_ATLAS
            #pragma multi_compile_fragment _ _SCREEN_SPACE_REFLECTION
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
            #pragma multi_compile_fragment _ _SCREEN_SPACE_IRRADIANCE
            #pragma multi_compile_fragment _ _DBUFFER_MRT1 _DBUFFER_MRT2 _DBUFFER_MRT3
            #pragma multi_compile_fragment _ _LIGHT_COOKIES
            #include_with_pragmas "Packages/com.unity.render-pipelines.core/ShaderLibrary/FoveatedRenderingKeywords.hlsl"
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Fog.hlsl"
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/RenderingLayers.hlsl"

            // -------------------------------------
            // Unity defined keywords
            #pragma multi_compile _ DIRLIGHTMAP_COMBINED
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile_fragment _ LIGHTMAP_BICUBIC_SAMPLING
            #pragma multi_compile_fragment _ REFLECTION_PROBE_ROTATION
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/ProbeVolumeVariants.hlsl"
            #pragma multi_compile _ DYNAMICLIGHTMAP_ON
            #pragma multi_compile_fragment _ DEBUG_DISPLAY
            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            #pragma shader_feature_local_fragment _TERRAIN_BLEND_HEIGHT
            #define _NORMALMAP 1
            #pragma shader_feature_local_fragment _MASKMAP
            // Sample normal in pixel shader when doing instancing
            #pragma shader_feature_local _TERRAIN_INSTANCED_PERPIXEL_NORMAL

            #if USE_DYNAMIC_BRANCH_FOG_KEYWORD && SHADER_API_VULKAN && SHADER_API_MOBILE
            #define SKIP_SHADOWS_LIGHT_INDEX_CHECK 1
            #endif

            #define INCA_PBR_V3_SURFACE 1
            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "INCA_TerrainLitPasses_V3.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags{"LightMode" = "ShadowCaster"}

            ZWrite On
            ColorMask 0

            HLSLPROGRAM
            #pragma target 2.0

            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            // -------------------------------------
            // Universal Pipeline keywords

            // This is used during shadow map generation to differentiate between directional and punctual light shadows, as they use different formulas to apply Normal Bias
            #pragma multi_compile_vertex _ _CASTING_PUNCTUAL_LIGHT_SHADOW

            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "INCA_TerrainLitPasses_V3.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "GBuffer"
            Tags{"LightMode" = "UniversalGBuffer"}

            HLSLPROGRAM
            #pragma target 4.5

            // Deferred Rendering Path does not support the OpenGL-based graphics API:
            // Desktop OpenGL, OpenGL ES 3.0, WebGL 2.0.
            #pragma exclude_renderers gles3 glcore

            #pragma vertex SplatmapVert
            #pragma fragment SplatmapFragment

            #define _METALLICSPECGLOSSMAP 1
            #define _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A 1

            // -------------------------------------
            // Universal Pipeline keywords
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            //#pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            //#pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
            #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            #pragma multi_compile_fragment _ _SCREEN_SPACE_REFLECTION
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #pragma multi_compile_fragment _ _DBUFFER_MRT1 _DBUFFER_MRT2 _DBUFFER_MRT3
            #pragma multi_compile_fragment _ _RENDER_PASS_ENABLED
            #pragma multi_compile _ _CLUSTER_LIGHT_LOOP
            #pragma multi_compile _ EVALUATE_SH_MIXED EVALUATE_SH_VERTEX
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/RenderingLayers.hlsl"

            // -------------------------------------
            // Unity defined keywords
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma multi_compile _ DIRLIGHTMAP_COMBINED
            #pragma multi_compile_fragment _ _SCREEN_SPACE_IRRADIANCE
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile_fragment _ LIGHTMAP_BICUBIC_SAMPLING
            #pragma multi_compile_fragment _ REFLECTION_PROBE_ROTATION
            #pragma multi_compile _ DYNAMICLIGHTMAP_ON
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/ProbeVolumeVariants.hlsl"
            #pragma multi_compile_fragment _ _GBUFFER_NORMALS_OCT

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            #pragma shader_feature_local _TERRAIN_BLEND_HEIGHT
            #define _NORMALMAP 1
            #define _MASKMAP 1
            // Sample normal in pixel shader when doing instancing
            #pragma shader_feature_local _TERRAIN_INSTANCED_PERPIXEL_NORMAL
            #define TERRAIN_GBUFFER 1

            #if USE_DYNAMIC_BRANCH_FOG_KEYWORD && SHADER_API_VULKAN && SHADER_API_MOBILE
            #define SKIP_SHADOWS_LIGHT_INDEX_CHECK 1
            #endif

            #define INCA_PBR_V3_SURFACE 1
            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "INCA_TerrainLitPasses_V3.hlsl"
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/GBufferOutputFormat.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags{"LightMode" = "DepthOnly"}

            ZWrite On
            ColorMask R

            HLSLPROGRAM
            #pragma target 2.0

            #pragma vertex DepthOnlyVertex
            #pragma fragment DepthOnlyFragment

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "INCA_TerrainLitPasses_V3.hlsl"
            ENDHLSL
        }

        // This pass is used when drawing to a _CameraNormalsTexture texture
        Pass
        {
            Name "DepthNormals"
            Tags{"LightMode" = "DepthNormals"}

            ZWrite On

            HLSLPROGRAM
            #pragma target 2.0
            #pragma vertex DepthNormalOnlyVertex
            #pragma fragment DepthNormalOnlyFragment

            #define _NORMALMAP 1
            #pragma multi_compile _ _WRITE_SMOOTHNESS
            #pragma multi_compile_fragment _ _GBUFFER_NORMALS_OCT
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/RenderingLayers.hlsl"

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/Terrain/TerrainLitDepthNormalsPass.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "SceneSelectionPass"
            Tags { "LightMode" = "SceneSelectionPass" }

            HLSLPROGRAM
            #pragma target 2.0

            #pragma vertex DepthOnlyVertex
            #pragma fragment DepthOnlyFragment

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap

            #define SCENESELECTIONPASS
            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "INCA_TerrainLitPasses_V3.hlsl"
            ENDHLSL
        }

        // This pass it not used during regular rendering, only for lightmap baking.
        Pass
        {
            Name "Meta"
            Tags{"LightMode" = "Meta"}

            Cull Off

            HLSLPROGRAM
            #pragma vertex TerrainVertexMeta
            #pragma fragment TerrainFragmentMeta

            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling nomatrices nolightprobe nolightmap
            #pragma shader_feature EDITOR_VISUALIZATION
            #define _METALLICSPECGLOSSMAP 1
            #define _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A 1

            #include "INCA_TerrainLitInput_V3.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/Terrain/TerrainLitMetaPass.hlsl"

            ENDHLSL
        }

        UsePass "Hidden/Nature/Terrain/Utilities/PICKING"
    }
    Dependency "AddPassShader" = "Hidden/Universal Render Pipeline/Terrain/Lit (Add Pass)"
    Dependency "BaseMapShader" = "Hidden/Universal Render Pipeline/Terrain/Lit (Base Pass)"
    Dependency "BaseMapGenShader" = "Hidden/Universal Render Pipeline/Terrain/Lit (Basemap Gen)"



    Fallback "Hidden/Universal Render Pipeline/FallbackError"
}
