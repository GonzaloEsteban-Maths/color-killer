// Suelo provisional de pruebas: manchas de musgo y de tierra de la paleta de Spec.md, con el borde marcado.
Shader "Primal Defense/Suelo de prueba"
{
    Properties
    {
        _Musgo ("Musgo", Color) = (0.3, 0.33, 0.145, 1)
        _MusgoClaro ("Musgo claro", Color) = (0.345, 0.37, 0.165, 1)
        _Tierra ("Tierra", Color) = (0.34, 0.285, 0.185, 1)
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry-10" }
        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            half4 _Musgo, _MusgoClaro, _Tierra;
        CBUFFER_END
        ENDHLSL
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            #pragma multi_compile_fragment _ _SHADOWS_SOFT _SHADOWS_SOFT_LOW _SHADOWS_SOFT_MEDIUM _SHADOWS_SOFT_HIGH
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            struct F { float4 p : SV_POSITION; float3 mundo : TEXCOORD0; };
            F Vert(float4 p : POSITION) { F o; o.mundo = TransformObjectToWorld(p.xyz); o.p = TransformWorldToHClip(o.mundo); return o; }
            float Dado(float2 p) { float3 q = frac(float3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return frac((q.x + q.y) * q.z); }
            float Ruido(float2 x)
            {
                float2 i = floor(x), f = frac(x);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(lerp(Dado(i), Dado(i + float2(1,0)), f.x), lerp(Dado(i + float2(0,1)), Dado(i + 1), f.x), f.y);
            }
            half4 Frag(F i) : SV_Target
            {
                float2 m = i.mundo.xz + 200.0;
                float fino = Ruido(m * 2.3) * 0.16;
                float a = Ruido(m * 0.22) * 0.6 + Ruido(m * 0.61 + 7) * 0.3 + fino;
                float b = Ruido(m * 0.13 + 31) * 0.65 + Ruido(m * 0.7 + 3) * 0.25 + fino;
                half3 color = lerp(_Musgo.rgb, _MusgoClaro.rgb, smoothstep(0.5, 0.66, a));
                color = lerp(color, _Tierra.rgb, smoothstep(0.66, 0.78, b));
                Light sol = GetMainLight(TransformWorldToShadowCoord(i.mundo));
                return half4(color * (sol.color * (saturate(sol.direction.y) * sol.shadowAttenuation) + SampleSH(half3(0, 1, 0))), 1);
            }
            ENDHLSL
        }
        Pass
        {
            Tags { "LightMode" = "DepthOnly" }
            ColorMask R
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            float4 Vert(float4 p : POSITION) : SV_POSITION { return TransformObjectToHClip(p.xyz); }
            half4 Frag(float4 p : SV_POSITION) : SV_Target { return p.z; }
            ENDHLSL
        }
        Pass
        {
            Tags { "LightMode" = "DepthNormals" }
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            float4 Vert(float4 p : POSITION) : SV_POSITION { return TransformObjectToHClip(p.xyz); }
            half4 Frag(float4 p : SV_POSITION) : SV_Target { return half4(0, 1, 0, 0); }
            ENDHLSL
        }
    }
}
