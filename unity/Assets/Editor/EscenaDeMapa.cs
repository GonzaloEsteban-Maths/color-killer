using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

// Monta la prueba en gris de Los Siete Tocones. Menu: Primal Defense > Probar Los Siete Tocones (abre y juega).
public static class EscenaDeMapa
{
    const string Nombre = "los-siete-tocones", Escena = "Assets/Escenas/Prueba_los-siete-tocones.unity", Carpeta = "Assets/Escenas/Prueba_los-siete-tocones/", Mapa = "Assets/Mapas/los-siete-tocones/";

    [MenuItem("Primal Defense/Probar Los Siete Tocones", priority = 1)]
    public static void Abrir()
    {
        if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        if (!File.Exists(Escena)) Montar();
        EditorSceneManager.OpenScene(Escena);
        EditorApplication.ExecuteMenuItem("Window/General/Game");
        EditorApplication.EnterPlaymode();
    }

    [MenuItem("Primal Defense/Rehacer prueba de Los Siete Tocones")]
    public static void Rehacer() { if (EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) Montar(); }

    public static void Montar()
    {
        Directory.CreateDirectory(Carpeta);
        hechos.Clear();
        // El mapa se trae siempre de arte/mapas, que es el original
        foreach (var ext in new[] { ".fbx", ".json" })
        {
            string de = $"../arte/mapas/{Nombre}/{Nombre}{ext}";
            if (File.Exists(de)) File.Copy(de, Mapa + Nombre + ext, true);
        }
        AssetDatabase.Refresh();
        var imp = (ModelImporter)AssetImporter.GetAtPath(Mapa + Nombre + ".fbx");
        if (!imp.isReadable || imp.importAnimation) { imp.isReadable = true; imp.importAnimation = false; imp.animationType = ModelImporterAnimationType.None; imp.SaveAndReimport(); }

        var escena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        EscenaPrueba.PonerLuz();
        var camara = new GameObject("Camara") { tag = "MainCamera" }.AddComponent<Camera>();
        camara.gameObject.AddComponent<AudioListener>();
        camara.orthographic = true;
        camara.clearFlags = CameraClearFlags.SolidColor;
        camara.backgroundColor = new Color(0.07f, 0.06f, 0.05f);

        var mapa = (GameObject)PrefabUtility.InstantiatePrefab(AssetDatabase.LoadAssetAtPath<GameObject>(Mapa + Nombre + ".fbx"));
        mapa.name = "Mapa";
        foreach (var r in mapa.GetComponentsInChildren<Renderer>(true))
        {
            if (r.name.StartsWith("REF_")) r.gameObject.SetActive(false);   // figuras para comparar tamanos
            r.sharedMaterials = r.sharedMaterials.Select(m => Liso(m.name.Replace("M_", "suelo_"), m.HasProperty("_BaseColor") ? m.GetColor("_BaseColor") : m.color)).ToArray();
        }

        var p = new GameObject("Prueba").AddComponent<EscenaMapa>();
        p.json = AssetDatabase.LoadAssetAtPath<TextAsset>(Mapa + Nombre + ".json");
        p.mapa = mapa.transform;
        p.camara = camara;
        var tri = new AspectoMapa { prefab = Prefab("triceratops"), materiales = new[] { Piel("triceratops") }, correNatural = 3.4f, altoBarra = 3.9f };
        p.aspectos = new[]
        {
            new AspectoMapa { prefab = Prefab("guerrero_maza"), materiales = new[] { Piel("guerrero_maza"), Piel("maza_a") }, correNatural = 3.44f, altoBarra = 2.25f },
            new AspectoMapa { prefab = Prefab("lancero"), materiales = new[] { Piel("lancero") }, altoBarra = 2.25f, animado = false },
            new AspectoMapa { prefab = Prefab("raptor"), materiales = new[] { Piel("raptor") }, correNatural = 5f, ritmoAtaque = 0.43f / 0.30f, atras = 0.8f, altoBarra = 2.5f },
            new AspectoMapa { prefab = Prefab("gallimimus"), materiales = new[] { Piel("gallimimus") }, correNatural = 5.7f, ritmoAtaque = 0.43f / 0.30f, atras = 0.8f, altoBarra = 3.4f },
            tri,
            new AspectoMapa { prefab = tri.prefab, materiales = tri.materiales, correNatural = tri.correNatural, altoBarra = tri.altoBarra, escala = 10f / 8f },
            new AspectoMapa { prefab = tri.prefab, materiales = tri.materiales, correNatural = tri.correNatural, altoBarra = tri.altoBarra, escala = 12.4f / 8f },
        };
        foreach (var a in p.aspectos) Ligero(a);
        p.trozos = Pintura("trozos", "Primal Defense/Efecto");
        p.planos = Pintura("planos", "Primal Defense/Efecto", luz: 0f, caras: 0);
        p.polvo = Pintura("polvo", "Primal Defense/Efecto", profundidad: 0, cola: 2003, suave: 1f);
        p.manchas = Pintura("manchas", "Primal Defense/Efecto", profundidad: 0, cola: 2001);
        p.lineas = Pintura("lineas", "Primal Defense/Efecto", luz: 0f, caras: 0, profundidad: 1, cola: 2002);
        p.gris = Liso("gris", new Color(0.45f, 0.41f, 0.36f));
        p.azul = Liso("azul", new Color(0.12f, 0.3f, 0.75f));
        p.fuego = Liso("fuego", new Color(1f, 0.58f, 0.18f));
        p.apagado = Liso("apagado", new Color(0.24f, 0.16f, 0.125f));
        EditorSceneManager.SaveScene(escena, Escena);
        if (EditorBuildSettings.scenes.All(s => s.path != Escena))
            EditorBuildSettings.scenes = EditorBuildSettings.scenes.Append(new EditorBuildSettingsScene(Escena, true)).ToArray();
        AssetDatabase.SaveAssets();
    }

    static GameObject Prefab(string nombre) => AssetDatabase.LoadAssetAtPath<GameObject>($"Assets/Modelos/{nombre}/{nombre}.prefab");

    static Material Crear(string nombre, string sombreador)
    {
        string ruta = Carpeta + nombre + ".mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        if (m == null) AssetDatabase.CreateAsset(m = new Material(Shader.Find(sombreador)), ruta);
        m.shader = Shader.Find(sombreador);
        m.enableInstancing = true;
        EditorUtility.SetDirty(m);
        return m;
    }

    static Material Liso(string nombre, Color c)
    {
        var m = Crear(nombre, "Universal Render Pipeline/Lit");
        m.SetColor("_BaseColor", c); m.SetFloat("_Smoothness", 0f); m.SetFloat("_SpecularHighlights", 0f); m.EnableKeyword("_SPECULARHIGHLIGHTS_OFF");
        return m;
    }

    static Material Pintura(string nombre, string sombreador, float luz = 1f, int caras = 2, int profundidad = 1, int cola = -1, float suave = 0f)
    {
        var m = Crear(nombre, sombreador);
        m.renderQueue = cola;
        if (m.HasFloat("_Luz")) { m.SetFloat("_Luz", luz); m.SetFloat("_Caras", caras); m.SetFloat("_Profundidad", profundidad); m.SetFloat("_Suave", suave); }
        return m;
    }

    static Material Piel(string nombre)
    {
        var m = Crear("piel_" + nombre, "Primal Defense/Unidad");
        m.SetTexture("_BaseMap", AssetDatabase.LoadAssetAtPath<Texture2D>($"Assets/Modelos/{nombre}/{nombre}.png"));
        return m;
    }

    // La version para verlo de lejos. Las tres que usan el triceratops comparten la misma
    static void Ligero(AspectoMapa a)
    {
        string nombre = a.prefab.name, ruta = Carpeta + "lejos_" + nombre + ".asset";
        a.horneado = hechos.TryGetValue(nombre, out var h) && h != null ? h : hechos[nombre] = HornearAnimaciones.Hacer(a.prefab, ruta, 2000, 700);
        a.materialesLejos = a.materiales.Select(m =>
        {
            var l = Crear(m.name.Replace("piel_", "lejos_piel_"), "Primal Defense/Unidad horneada");
            l.SetTexture("_BaseMap", m.GetTexture("_BaseMap")); l.SetTexture("_Posiciones", a.horneado.posiciones); l.SetTexture("_Normales", a.horneado.normales); l.SetFloat("_Puntos", a.horneado.puntos);
            return l;
        }).ToArray();
    }
    static readonly System.Collections.Generic.Dictionary<string, Horneado> hechos = new System.Collections.Generic.Dictionary<string, Horneado>();

    public static string Compilar(string ruta) =>
        BuildPipeline.BuildPlayer(new[] { Escena }, ruta, BuildTarget.StandaloneWindows64, BuildOptions.None).summary.result.ToString();
}
