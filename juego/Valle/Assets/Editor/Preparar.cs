using UnityEngine;
using UnityEditor;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

[InitializeOnLoad]
static class Preparar {
    static Preparar() { EditorApplication.delayCall += Configurar; }
    public static void Configurar() {
        if (EditorApplication.isPlayingOrWillChangePlaymode) return;
        var ruta = "Assets/ValleURP.asset";
        var urp = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(ruta);
        if (!urp) {
            var datos = ScriptableObject.CreateInstance<UniversalRendererData>();
            AssetDatabase.CreateAsset(datos, "Assets/RenderValle.asset");
            urp = UniversalRenderPipelineAsset.Create(datos);
            urp.supportsHDR = true;
            urp.shadowDistance = 35;
            var ajustes = new SerializedObject(urp);
            ajustes.FindProperty("m_MainLightShadowsSupported").boolValue = true;
            ajustes.FindProperty("m_SoftShadowsSupported").boolValue = true;
            ajustes.ApplyModifiedPropertiesWithoutUndo();
            AssetDatabase.CreateAsset(urp, ruta);
        }
        GraphicsSettings.defaultRenderPipeline = urp;
        QualitySettings.renderPipeline = urp;
        AssetDatabase.SaveAssets();
    }
}

