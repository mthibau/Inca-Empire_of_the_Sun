Shader "INCA/Terrain PBR V1"
{
    Properties
    {
        _MacroColor("Gaea FullColor", 2D) = "white" {}
        _MacroNormal("Gaea Normal", 2D) = "bump" {}
        _MacroMask("Gaea Mask", 2D) = "white" {}

        _DetailColor("PBR Diffuse", 2D) = "gray" {}
        _DetailNormal("PBR Normal", 2D) = "bump" {}
        _DetailRoughness("PBR Roughness", 2D) = "white" {}

        _TileOrigin("Tile Origin XZ", Vector) = (0,0,0,0)
        _TileSize("Tile Size XZ", Vector) = (3000,3000,0,0)

        _DetailSize("Detail Size (m)", Float) = 5
        _DetailStrength("Micro Detail Strength", Range(0,1)) = 0.65
        _NormalStrength("Normal Strength", Range(0,2)) = 1
        _FadeDistance("Detail Fade Distance", Float) = 150
    }

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "UniversalPipeline"
            "RenderType" = "Opaque"
            "Queue" = "Geometry"
        }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForwardOnly" }

            HLSLPROGRAM

            #pragma target 3.5
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile_fragment _ _SHADOWS_SOFT

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            TEXTURE2D(_MacroColor);
            SAMPLER(sampler_MacroColor);

            TEXTURE2D(_MacroNormal);
            SAMPLER(sampler_MacroNormal);

            TEXTURE2D(_MacroMask);
            SAMPLER(sampler_MacroMask);

            TEXTURE2D(_DetailColor);
            SAMPLER(sampler_DetailColor);

            TEXTURE2D(_DetailNormal);
            SAMPLER(sampler_DetailNormal);

            TEXTURE2D(_DetailRoughness);
            SAMPLER(sampler_DetailRoughness);

            CBUFFER_START(UnityPerMaterial)
                float4 _TileOrigin;
                float4 _TileSize;
                float _DetailSize;
                float _DetailStrength;
                float _NormalStrength;
                float _FadeDistance;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float fog : TEXCOORD2;
            };

            Varyings vert(Attributes input)
            {
                Varyings output;

                output.positionWS =
                    TransformObjectToWorld(input.positionOS.xyz);

                output.positionCS =
                    TransformWorldToHClip(output.positionWS);

                output.normalWS =
                    TransformObjectToWorldNormal(input.normalOS);

                output.fog =
                    ComputeFogFactor(output.positionCS.z);

                return output;
            }

            half4 frag(Varyings input) : SV_Target
            {
                float2 macroUV = saturate(
                    (input.positionWS.xz - _TileOrigin.xy)
                    / max(_TileSize.xy, 1.0)
                );

                float2 detailUV =
                    input.positionWS.xz / max(_DetailSize, 0.01);

                float cameraDistance =
                    distance(_WorldSpaceCameraPos, input.positionWS);

                half fade = 1.0 - smoothstep(
                    max(_FadeDistance, 1.0) * 0.5,
                    max(_FadeDistance, 1.0),
                    cameraDistance
                );

                half strength = fade * _DetailStrength;

                half3 macroColor = SAMPLE_TEXTURE2D(
                    _MacroColor, sampler_MacroColor, macroUV
                ).rgb;

                half3 detailColor = SAMPLE_TEXTURE2D(
                    _DetailColor, sampler_DetailColor, detailUV
                ).rgb;

                half4 macroMask = SAMPLE_TEXTURE2D(
                    _MacroMask, sampler_MacroMask, macroUV
                );

                half3 macroNormal = UnpackNormal(
                    SAMPLE_TEXTURE2D(
                        _MacroNormal, sampler_MacroNormal, macroUV
                    )
                );

                half3 detailNormal = UnpackNormalScale(
                    SAMPLE_TEXTURE2D(
                        _DetailNormal,
                        sampler_DetailNormal,
                        detailUV
                    ),
                    _NormalStrength
                );

                half3 normalTS = normalize(half3(
                    macroNormal.xy + detailNormal.xy * strength,
                    max(0.05, macroNormal.z *
                        lerp(1.0, detailNormal.z, strength))
                ));

                float3 N = normalize(input.normalWS);

                float3 T = normalize(
                    float3(1,0,0) - N * N.x
                    + float3(0,0,0.00001)
                );

                float3 B = normalize(cross(T,N));

                N = normalize(
                    T * normalTS.x +
                    B * normalTS.y +
                    N * normalTS.z
                );

                half roughness = SAMPLE_TEXTURE2D(
                    _DetailRoughness,
                    sampler_DetailRoughness,
                    detailUV
                ).r;

                SurfaceData surface = (SurfaceData)0;

                surface.albedo = lerp(
                    macroColor,
                    macroColor * detailColor * 2.0,
                    strength
                );

                surface.metallic = 0;
                surface.smoothness = lerp(
                    macroMask.a,
                    1.0 - roughness,
                    strength
                );

                surface.occlusion = macroMask.g;
                surface.normalTS = half3(0,0,1);
                surface.alpha = 1;

                InputData lighting = (InputData)0;

                lighting.positionWS = input.positionWS;
                lighting.normalWS = N;

                lighting.viewDirectionWS =
                    GetWorldSpaceNormalizeViewDir(input.positionWS);

                lighting.shadowCoord =
                    TransformWorldToShadowCoord(input.positionWS);

                lighting.bakedGI = SampleSH(N);

                lighting.normalizedScreenSpaceUV =
                    GetNormalizedScreenSpaceUV(input.positionCS);

                lighting.shadowMask = half4(1,1,1,1);
                lighting.fogCoord = input.fog;

                half4 color =
                    UniversalFragmentPBR(lighting, surface);

                color.rgb = MixFog(color.rgb, input.fog);

                return color;
            }

            ENDHLSL
        }

        UsePass "Universal Render Pipeline/Lit/ShadowCaster"
        UsePass "Universal Render Pipeline/Lit/DepthOnly"
    }

    FallBack Off
}
