using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

// Monta la escena de combate. Menu: Primal Defense > Combate (abre y juega) y Rehacer escena de combate.
public static class EscenaDeCombate
{
    const string Escena = "Assets/Escenas/Combate.unity", Carpeta = "Assets/Escenas/Combate/";

    [MenuItem("Primal Defense/Combate", priority = 0)]
    public static void Abrir()
    {
        if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        if (!File.Exists(Escena)) Montar();
        EditorSceneManager.OpenScene(Escena);
        EditorApplication.ExecuteMenuItem("Window/General/Game");
        EditorApplication.EnterPlaymode();
    }

    [MenuItem("Primal Defense/Rehacer escena de combate")]
    public static void Rehacer()
    {
        if (EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) Montar();
    }

    public static void Montar()
    {
        Directory.CreateDirectory(Carpeta);
        AssetDatabase.Refresh();
        var escena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        EscenaPrueba.PonerSuelo();
        var suelo = GameObject.Find("Suelo");
        suelo.transform.localScale = new Vector3(24f, 1f, 24f);
        suelo.GetComponent<Renderer>().sharedMaterial = Pintura("suelo", "Primal Defense/Suelo de prueba");
        EscenaPrueba.PonerLuz();

        var camara = new GameObject("Camara") { tag = "MainCamera" }.AddComponent<Camera>();
        camara.gameObject.AddComponent<AudioListener>();
        camara.orthographic = true;                            // provisional, como en la escena de prueba
        camara.clearFlags = CameraClearFlags.SolidColor;
        camara.backgroundColor = new Color(0.15f, 0.2f, 0.12f);

        var combate = new GameObject("Combate").AddComponent<EscenaCombate>();
        combate.camara = camara;
        combate.guerrero = new EscenaCombate.Aspecto { prefab = Prefab("guerrero_maza"), materiales = new[] { Piel("guerrero_maza"), Piel("maza_a") }, correNatural = 3.44f, caeA = 0.75f, muerteDura = 1.2f, altoBarra = 2.25f };
        combate.raptor = new EscenaCombate.Aspecto { prefab = Prefab("raptor"), materiales = new[] { Piel("raptor") }, correNatural = 5f, ritmoAtaque = 0.43f / 0.30f, caeA = 0.7f, muerteDura = 1.2f, atras = 0.8f, altoBarra = 2.5f };
        combate.trozos = Pintura("trozos", "Primal Defense/Efecto");
        combate.planos = Pintura("planos", "Primal Defense/Efecto", luz: 0f, caras: 0);
        combate.polvo = Pintura("polvo", "Primal Defense/Efecto", profundidad: 0, cola: 2003, suave: 1f);
        combate.manchas = Pintura("manchas", "Primal Defense/Efecto", luz: 1f, caras: 2, profundidad: 0, cola: 2001);
        combate.barras = Pintura("barras", "Primal Defense/Efecto", luz: 0f, caras: 0, profundidad: 1, cola: 2002);
        EditorSceneManager.SaveScene(escena, Escena);
        if (EditorBuildSettings.scenes.All(s => s.path != Escena))
            EditorBuildSettings.scenes = EditorBuildSettings.scenes.Append(new EditorBuildSettingsScene(Escena, true)).ToArray();
        AssetDatabase.SaveAssets();
    }

    static GameObject Prefab(string nombre) => AssetDatabase.LoadAssetAtPath<GameObject>($"Assets/Modelos/{nombre}/{nombre}.prefab");

    static Material Pintura(string nombre, string sombreador, float luz = 1f, int caras = 2, int profundidad = 1, int cola = -1, float suave = 0f)
    {
        string ruta = Carpeta + nombre + ".mat";
        var m = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        if (m == null) AssetDatabase.CreateAsset(m = new Material(Shader.Find(sombreador)), ruta);
        m.shader = Shader.Find(sombreador);
        m.enableInstancing = true;
        m.renderQueue = cola;
        if (m.HasFloat("_Luz")) { m.SetFloat("_Luz", luz); m.SetFloat("_Caras", caras); m.SetFloat("_Profundidad", profundidad); m.SetFloat("_Suave", suave); }
        EditorUtility.SetDirty(m);
        return m;
    }

    static Material Piel(string nombre)
    {
        var m = Pintura("piel_" + nombre, "Primal Defense/Unidad");
        m.SetTexture("_BaseMap", AssetDatabase.LoadAssetAtPath<Texture2D>($"Assets/Modelos/{nombre}/{nombre}.png"));
        return m;
    }

    // El juego suelto, solo con esta escena, para medir la fluidez sin el peso del editor
    public static string Compilar(string ruta, bool desarrollo = false) =>
        BuildPipeline.BuildPlayer(new[] { Escena }, ruta, BuildTarget.StandaloneWindows64, desarrollo ? BuildOptions.Development : BuildOptions.None).summary.result.ToString();
}
