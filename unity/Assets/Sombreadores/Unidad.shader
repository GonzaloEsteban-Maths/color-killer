// El de todas las unidades: color de la textura con la luz del sol y sus sombras, mas dos cosas que cambian por unidad
// sin gastar un material por cada una (Renderer.SetShaderUserValue): deshacerse (bits 0-7) y destello de golpe (bits 8-15).
Shader "Primal Defense/Unidad"
{
    Properties
    {
        [MainTexture] _BaseMap ("Textura", 2D) = "white" {}
        [MainColor] _BaseColor ("Color", Color) = (1, 1, 1, 1)
        _Destello ("Color del destello", Color) = (1, 0.93, 0.78, 1)
        _Borde ("Borde al deshacerse", Color) = (0.55, 0.42, 0.27, 1)
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            half4 _BaseColor, _Destello, _Borde;
        CBUFFER_END

        float Dado(float3 p) { p = frac(p * 0.3183099 + 0.1); p *= 17.0; return frac(p.x * p.y * p.z * (p.x + p.y + p.z)); }
        float Ruido(float3 x)
        {
            float3 i = floor(x), f = frac(x);
            f = f * f * (3.0 - 2.0 * f);
            return lerp(lerp(lerp(Dado(i), Dado(i + float3(1,0,0)), f.x), lerp(Dado(i + float3(0,1,0)), Dado(i + float3(1,1,0)), f.x), f.y),
                        lerp(lerp(Dado(i + float3(0,0,1)), Dado(i + float3(1,0,1)), f.x), lerp(Dado(i + float3(0,1,1)), Dado(i + float3(1,1,1)), f.x), f.y), f.z);
        }
        // Lo que falta para que este punto desaparezca; negativo es que ya no esta
        float Queda(float3 mundo)
        {
            float d = (unity_RendererUserValue & 255u) / 255.0;
            if (d <= 0.0) return 1.0;
            float q = Ruido(mundo * 9.0) * 0.7 + Ruido(mundo * 23.0) * 0.3 - d * 1.02;
            clip(q);
            return q;
        }
        ENDHLSL

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #pragma multi_compile_fragment _ _SCREEN_SPACE_OCCLUSION
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            struct A { float4 p : POSITION; float3 n : NORMAL; float2 uv : TEXCOORD0; };
            struct F { float4 p : SV_POSITION; float2 uv : TEXCOORD0; float3 mundo : TEXCOORD1; half3 n : TEXCOORD2; };
            F Vert(A i)
            {
                F o;
                o.mundo = TransformObjectToWorld(i.p.xyz);
                o.p = TransformWorldToHClip(o.mundo);
                o.n = TransformObjectToWorldNormal(i.n);
                o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 Frag(F i) : SV_Target
            {
                float queda = Queda(i.mundo);
                half3 color = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).rgb * _BaseColor.rgb;
                half3 n = normalize(i.n);
                Light sol = GetMainLight(TransformWorldToShadowCoord(i.mundo));
                half3 ambiente = SampleSH(n);
                #if defined(_SCREEN_SPACE_OCCLUSION)
                    ambiente *= SampleAmbientOcclusion(GetNormalizedScreenSpaceUV(i.p));
                #endif
                half3 luz = sol.color * (saturate(dot(n, sol.direction)) * sol.shadowAttenuation) + ambiente;
                color *= luz;
                color = lerp(_Borde.rgb, color, smoothstep(0.0, 0.07, queda));
                half destello = ((unity_RendererUserValue >> 8) & 255u) / 255.0;
                return half4(lerp(color, _Destello.rgb, destello), 1);
            }
            ENDHLSL
        }
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            struct A { float4 p : POSITION; float3 n : NORMAL; };
            struct F { float4 p : SV_POSITION; float3 mundo : TEXCOORD0; };
            F Vert(A i)
            {
                F o;
                o.mundo = TransformObjectToWorld(i.p.xyz);
                o.p = ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(o.mundo, TransformObjectToWorldNormal(i.n), _LightDirection)));
                return o;
            }
            half4 Frag(F i) : SV_Target { Queda(i.mundo); return 0; }
            ENDHLSL
        }
        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode" = "DepthOnly" }
            ColorMask R
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            struct F { float4 p : SV_POSITION; float3 mundo : TEXCOORD0; };
            F Vert(float4 p : POSITION) { F o; o.mundo = TransformObjectToWorld(p.xyz); o.p = TransformWorldToHClip(o.mundo); return o; }
            half4 Frag(F i) : SV_Target { Queda(i.mundo); return i.p.z; }
            ENDHLSL
        }
        Pass
        {
            Name "DepthNormals"
            Tags { "LightMode" = "DepthNormals" }
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            struct A { float4 p : POSITION; float3 n : NORMAL; };
            struct F { float4 p : SV_POSITION; float3 mundo : TEXCOORD0; half3 n : TEXCOORD1; };
            F Vert(A i) { F o; o.mundo = TransformObjectToWorld(i.p.xyz); o.p = TransformWorldToHClip(o.mundo); o.n = TransformObjectToWorldNormal(i.n); return o; }
            half4 Frag(F i) : SV_Target { Queda(i.mundo); return half4(normalize(i.n), 0); }
            ENDHLSL
        }
    }
}
