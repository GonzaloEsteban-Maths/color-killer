// Trozos, gotas, polvo y manchas del gestor de efectos. Color por pieza y luz del sol, sin sombras ni transparencias caras.
Shader "Primal Defense/Efecto"
{
    Properties
    {
        [Enum(No, 0, Si, 1)] _Profundidad ("Tapa lo de detras", Float) = 1
        [Enum(UnityEngine.Rendering.CullMode)] _Caras ("Caras que no se ven", Float) = 2
        _Luz ("Cuanto le da la luz", Range(0, 1)) = 1
        _Suave ("Borde que se pierde (polvo)", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite [_Profundidad]
            Cull [_Caras]
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_instancing
            #pragma instancing_options assumeuniformscaling maxcount:256
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Profundidad, _Caras, _Luz, _Suave;
            CBUFFER_END
            UNITY_INSTANCING_BUFFER_START(Pieza)
                UNITY_DEFINE_INSTANCED_PROP(float4, _Tinte)
            UNITY_INSTANCING_BUFFER_END(Pieza)
            struct A { float4 p : POSITION; float3 n : NORMAL; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct F { float4 p : SV_POSITION; half4 color : COLOR; };
            F Vert(A i)
            {
                F o;
                UNITY_SETUP_INSTANCE_ID(i);
                o.p = TransformObjectToHClip(i.p.xyz);
                half4 tinte = UNITY_ACCESS_INSTANCED_PROP(Pieza, _Tinte);
                half3 n = normalize(TransformObjectToWorldNormal(i.n));
                Light sol = GetMainLight();
                half3 luz = sol.color * saturate(dot(n, sol.direction)) + SampleSH(n);
                o.color = half4(tinte.rgb * lerp(half3(1, 1, 1), luz, _Luz), tinte.a * lerp(1.0, smoothstep(0.1, 0.9, abs(dot(n, UNITY_MATRIX_V[2].xyz))), _Suave));
                return o;
            }
            half4 Frag(F i) : SV_Target { return i.color; }
            ENDHLSL
        }
    }
}
