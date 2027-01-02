// Unidades vistas de lejos: la postura sale de una textura en vez de un esqueleto, y se dibujan muchas de una vez.
Shader "Primal Defense/Unidad horneada"
{
    Properties
    {
        [MainTexture] _BaseMap ("Textura", 2D) = "white" {}
        _Posiciones ("Posiciones", 2D) = "black" {}
        _Normales ("Normales", 2D) = "black" {}
        _Puntos ("Puntos", Float) = 1
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        HLSLINCLUDE
        #pragma target 4.5
        #pragma multi_compile_instancing
        #pragma instancing_options assumeuniformscaling maxcount:256
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
        TEXTURE2D_FLOAT(_Posiciones); TEXTURE2D(_Normales);
        CBUFFER_START(UnityPerMaterial)
            float4 _BaseMap_ST;
            float _Puntos;
        CBUFFER_END
        UNITY_INSTANCING_BUFFER_START(Cada)
            UNITY_DEFINE_INSTANCED_PROP(float4, _Postura)     // fotograma, el siguiente, cuanto hay de cada uno
        UNITY_INSTANCING_BUFFER_END(Cada)
        struct A { float4 p : POSITION; float2 uv : TEXCOORD0; float2 punto : TEXCOORD1; UNITY_VERTEX_INPUT_INSTANCE_ID };
        void Postura(A i, out float3 mundo, out float3 n)
        {
            float4 q = UNITY_ACCESS_INSTANCED_PROP(Cada, _Postura);
            uint a = (uint)(q.x * _Puntos + i.punto.x + 0.5), b = (uint)(q.y * _Puntos + i.punto.x + 0.5);
            int3 ca = int3(a & 1023u, a >> 10, 0), cb = int3(b & 1023u, b >> 10, 0);
            mundo = TransformObjectToWorld(lerp(_Posiciones.Load(ca).xyz, _Posiciones.Load(cb).xyz, q.z));
            n = TransformObjectToWorldNormal(lerp(_Normales.Load(ca).xyz, _Normales.Load(cb).xyz, q.z) * 2.0 - 1.0);
        }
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
            struct F { float4 p : SV_POSITION; float2 uv : TEXCOORD0; float3 mundo : TEXCOORD1; half3 n : TEXCOORD2; };
            F Vert(A i)
            {
                F o; UNITY_SETUP_INSTANCE_ID(i);
                float3 n; Postura(i, o.mundo, n);
                o.n = n; o.p = TransformWorldToHClip(o.mundo); o.uv = TRANSFORM_TEX(i.uv, _BaseMap);
                return o;
            }
            half4 Frag(F i) : SV_Target
            {
                half3 n = normalize(i.n);
                Light sol = GetMainLight(TransformWorldToShadowCoord(i.mundo));
                half3 luz = sol.color * (saturate(dot(n, sol.direction)) * sol.shadowAttenuation) + SampleSH(n);
                return half4(SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv).rgb * luz, 1);
            }
            ENDHLSL
        }
        Pass
        {
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            float4 Vert(A i) : SV_POSITION
            {
                UNITY_SETUP_INSTANCE_ID(i);
                float3 m, n; Postura(i, m, n);
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(m, n, _LightDirection)));
            }
            half4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
        Pass
        {
            Tags { "LightMode" = "DepthOnly" }
            ColorMask R
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            float4 Vert(A i) : SV_POSITION { UNITY_SETUP_INSTANCE_ID(i); float3 m, n; Postura(i, m, n); return TransformWorldToHClip(m); }
            half4 Frag(float4 p : SV_POSITION) : SV_Target { return p.z; }
            ENDHLSL
        }
        Pass
        {
            Tags { "LightMode" = "DepthNormals" }
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            struct F { float4 p : SV_POSITION; half3 n : TEXCOORD0; };
            F Vert(A i) { F o; UNITY_SETUP_INSTANCE_ID(i); float3 m, n; Postura(i, m, n); o.p = TransformWorldToHClip(m); o.n = n; return o; }
            half4 Frag(F i) : SV_Target { return half4(normalize(i.n), 0); }
            ENDHLSL
        }
    }
}
