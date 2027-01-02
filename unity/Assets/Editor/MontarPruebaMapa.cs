using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

// Monta la escena de prueba gris "Prueba_la-boca-de-la-marea.unity" leyendo el FBX y JSON del mapa.
// Menu: Primal Defense > Prueba La Boca de la Marea (abre y juega) y Rehacer prueba La Boca de la Marea.
public static class MontarPruebaMapa
{
    const string Escena = "Assets/Escenas/Prueba_la-boca-de-la-marea.unity";
    const string CarpetaMats = "Assets/Escenas/PruebaMapa/";
    const string RutaFbx = "Assets/Mapas/la-boca-de-la-marea/la-boca-de-la-marea.fbx";
    const string RutaJson = "Assets/Mapas/la-boca-de-la-marea/la-boca-de-la-marea.json";

    [MenuItem("Primal Defense/Prueba La Boca de la Marea", priority = 2)]
    public static void AbrirYJugar()
    {
        if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        if (!File.Exists(Escena)) Montar();
        EditorSceneManager.OpenScene(Escena);
        EditorApplication.ExecuteMenuItem("Window/General/Game");
        EditorApplication.EnterPlaymode();
    }

    [MenuItem("Primal Defense/Rehacer prueba La Boca de la Marea")]
    public static void Rehacer()
    {
        if (!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        Montar();
    }

    public static void Montar()
    {
        Directory.CreateDirectory(CarpetaMats);
        AssetDatabase.Refresh();

        // Importar FBX a escala real (1 unidad = 1 metro)
        var imp = AssetImporter.GetAtPath(RutaFbx) as ModelImporter;
        if (imp != null)
        {
            bool sucio = false;
            if (Mathf.Abs(imp.globalScale - 1f) > 0.001f) { imp.globalScale = 1f; sucio = true; }
            if (!imp.useFileScale) { imp.useFileScale = true; sucio = true; }
            if (sucio) imp.SaveAndReimport();
        }

        var escena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

        // Sol desde arriba a la izquierda (NO -> sombras hacia SE)
        var sol = new GameObject("Sol").AddComponent<Light>();
        sol.type = LightType.Directional;
        sol.color = new Color(1f, 0.945f, 0.815f);
        sol.intensity = 1.65f;
        sol.shadows = LightShadows.Soft;
        sol.transform.rotation = Quaternion.LookRotation(new Vector3(0.6f, -0.85f, -0.55f));
        RenderSettings.sun = sol;
        RenderSettings.ambientMode = AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.50f, 0.52f, 0.54f);

        // Camara RTS fija a 45 grados
        var camara = new GameObject("Camara") { tag = "MainCamera" }.AddComponent<Camera>();
        camara.gameObject.AddComponent<AudioListener>();
        camara.orthographic = true;
        camara.orthographicSize = 34f;
        camara.clearFlags = CameraClearFlags.SolidColor;
        camara.backgroundColor = new Color(0.11f, 0.25f, 0.28f);
        camara.farClipPlane = 240f;
        camara.transform.rotation = Quaternion.Euler(45f, 0f, 0f);

        // Instanciar mapa FBX completo y orientarlo para que Este = +X, Norte = +Z (igual que camara_juego.png)
        var prefabMapa = AssetDatabase.LoadAssetAtPath<GameObject>(RutaFbx);
        var raizMapa = (GameObject)PrefabUtility.InstantiatePrefab(prefabMapa);
        raizMapa.name = "Mapa_la-boca-de-la-marea";
        raizMapa.transform.SetPositionAndRotation(Vector3.zero, Quaternion.Euler(0f, 180f, 0f));

        // Añadir MeshCollider en terreno y rampas para raycast y horneado exacto de navegacion
        foreach (var mf in raizMapa.GetComponentsInChildren<MeshFilter>())
        {
            string nom = mf.gameObject.name;
            if (nom.StartsWith("LBM_Terreno_") || nom.StartsWith("LBM_Rampa_") || nom.StartsWith("Terreno_") || nom.StartsWith("Rampa_"))
            {
                var mc = mf.gameObject.GetComponent<MeshCollider>();
                if (mc == null) mc = mf.gameObject.AddComponent<MeshCollider>();
                mc.sharedMesh = mf.sharedMesh;
            }
        }

        // Plano de agua para pleamar (semitransparente)
        var agua = GameObject.CreatePrimitive(PrimitiveType.Plane);
        agua.name = "Agua_Pleamar";
        Object.DestroyImmediate(agua.GetComponent<Collider>());
        agua.GetComponent<Renderer>().sharedMaterial = CrearMatAgua();
        agua.SetActive(false);

        // Controlador principal
        var ctrl = new GameObject("Controlador_PruebaMapa").AddComponent<EscenaPruebaMapa>();
        ctrl.jsonMapa = AssetDatabase.LoadAssetAtPath<TextAsset>(RutaJson);
        ctrl.raizMapa = raizMapa;
        ctrl.planoAgua = agua;
        ctrl.camara = camara;
        ctrl.barrasMat = CrearMatBarras();
        ctrl.matSencilloBase = CrearMatSencilloBase();

        ctrl.guerrero = new EscenaPruebaMapa.Aspecto
        {
            prefab = Prefab("guerrero_maza"),
            materiales = new[] { Piel("guerrero_maza"), Piel("maza_a") },
            correNatural = 3.44f,
            ritmoAtaque = 1f,
            altoBarra = 2.25f
        };
        ctrl.raptor = new EscenaPruebaMapa.Aspecto
        {
            prefab = Prefab("raptor"),
            materiales = new[] { Piel("raptor") },
            correNatural = 5.0f,
            ritmoAtaque = 0.43f / 0.30f,
            atras = 0.8f,
            altoBarra = 2.5f
        };
        ctrl.gallimimus = new EscenaPruebaMapa.Aspecto
        {
            prefab = Prefab("gallimimus"),
            materiales = new[] { Piel("gallimimus") },
            correNatural = 5.7f,
            ritmoAtaque = 0.43f / 0.30f,
            altoBarra = 3.1f
        };
        ctrl.triceratops = new EscenaPruebaMapa.Aspecto
        {
            prefab = Prefab("triceratops"),
            materiales = new[] { Piel("triceratops") },
            correNatural = 3.4f,
            ritmoAtaque = 1f,
            altoBarra = 4.2f
        };

        EditorSceneManager.SaveScene(escena, Escena);
        if (EditorBuildSettings.scenes.All(s => s.path != Escena))
            EditorBuildSettings.scenes = EditorBuildSettings.scenes.Append(new EditorBuildSettingsScene(Escena, true)).ToArray();
        AssetDatabase.SaveAssets();
        Debug.Log($"ESCENA MONTADA: {Escena}");
    }

    static GameObject Prefab(string nombre) =>
        AssetDatabase.LoadAssetAtPath<GameObject>($"Assets/Modelos/{nombre}/{nombre}.prefab");

    static Material Piel(string nombre)
    {
        string ruta = CarpetaMats + "piel_" + nombre + ".mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        var sh = Shader.Find("Primal Defense/Unidad");
        if (m == null) AssetDatabase.CreateAsset(m = new Material(sh), ruta);
        m.shader = sh;
        m.SetTexture("_BaseMap", AssetDatabase.LoadAssetAtPath<Texture2D>($"Assets/Modelos/{nombre}/{nombre}.png"));
        m.enableInstancing = true;
        EditorUtility.SetDirty(m);
        return m;
    }

    static Material CrearMatBarras()
    {
        string ruta = CarpetaMats + "barras.mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        var sh = Shader.Find("Primal Defense/Efecto");
        if (m == null) AssetDatabase.CreateAsset(m = new Material(sh), ruta);
        m.shader = sh;
        m.enableInstancing = true;
        m.renderQueue = 2002;
        if (m.HasFloat("_Luz"))
        {
            m.SetFloat("_Luz", 0f);
            m.SetFloat("_Caras", 0f);
            m.SetFloat("_Profundidad", 1f);
            m.SetFloat("_Suave", 0f);
        }
        EditorUtility.SetDirty(m);
        return m;
    }

    static Material CrearMatSencilloBase()
    {
        string ruta = CarpetaMats + "sencillo_base.mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        var sh = Shader.Find("Universal Render Pipeline/Unlit");
        if (sh == null) sh = Shader.Find("Primal Defense/Efecto");
        if (m == null) AssetDatabase.CreateAsset(m = new Material(sh), ruta);
        m.shader = sh;
        if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", Color.white);
        EditorUtility.SetDirty(m);
        return m;
    }

    static Material CrearMatAgua()
    {
        string ruta = CarpetaMats + "agua_pleamar.mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        var sh = Shader.Find("Universal Render Pipeline/Lit");
        if (m == null) AssetDatabase.CreateAsset(m = new Material(sh), ruta);
        m.shader = sh;
        m.SetFloat("_Surface", 1f); // Transparent
        m.SetFloat("_Blend", 0f);
        m.SetInt("_SrcBlend", (int)BlendMode.SrcAlpha);
        m.SetInt("_DstBlend", (int)BlendMode.OneMinusSrcAlpha);
        m.SetInt("_ZWrite", 0);
        m.renderQueue = 3000;
        m.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
        m.SetColor("_BaseColor", new Color(0.20f, 0.44f, 0.48f, 0.58f));
        m.SetFloat("_Smoothness", 0.2f);
        EditorUtility.SetDirty(m);
        return m;
    }

    // Compila solo esta escena para medir FPS y comprobar rutas sin el peso del editor.
    public static void CompilarPrueba()
    {
        Montar();
        string[] args = System.Environment.GetCommandLineArgs();
        int idx = System.Array.IndexOf(args, "-salida");
        string salida = (idx >= 0 && idx + 1 < args.Length) ? args[idx + 1] : "Build/PruebaMapa.exe";
        Directory.CreateDirectory(Path.GetDirectoryName(salida));
        var res = BuildPipeline.BuildPlayer(new[] { Escena }, salida, BuildTarget.StandaloneWindows64, BuildOptions.None);
        Debug.Log($"BUILD RESULT: {res.summary.result}, errors: {res.summary.totalErrors}, warnings: {res.summary.totalWarnings}");
        if (res.summary.result != UnityEditor.Build.Reporting.BuildResult.Succeeded)
            EditorApplication.Exit(1);
    }
}
