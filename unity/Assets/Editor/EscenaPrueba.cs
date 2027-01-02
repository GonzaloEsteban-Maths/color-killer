using System.IO;
using UnityEditor;
using UnityEditor.Animations;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

// Prepara los modelos de Meshy (tamano real, pies en el suelo, mirando hacia +Z)
// y monta con ellos la escena de prueba. Menu: Primal Defense > Rehacer escena de prueba.
public static class EscenaPrueba
{
    const string Modelos = "Assets/Modelos/";
    const string Escena = "Assets/Escenas/Prueba.unity";

    enum Medida { Alto, Largo }

    struct Figura
    {
        public string nombre;
        public string animado;  // FBX con esqueleto y animaciones, ya a tamano real; vacio si aun no tiene
        public string mano;     // lo que lleva en la mano, si va en la misma malla: el modelo de donde sale su color
        public Medida medida;
        public float metros;
        public float giro;      // grados para que el modelo mire hacia +Z
        public Vector3 sitio;
    }

    static readonly Figura[] Figuras =
    {
        new Figura { nombre = "guerrero_maza", animado = "guerrero_maza_meshy", mano = "maza_a", medida = Medida.Alto,  metros = 1.8f, giro = 0f, sitio = new Vector3(-3f, 0f, -3.5f) },
        new Figura { nombre = "maza_a",        medida = Medida.Alto,  metros = 1.1f, giro = 0f, sitio = new Vector3(-1.4f, 0f, -3.5f) },
        new Figura { nombre = "lancero",       medida = Medida.Alto,  metros = 1.8f, giro = 0f, sitio = new Vector3(0.2f, 0f, -3.5f) },
        new Figura { nombre = "raptor",        animado = "raptor_meshy", medida = Medida.Largo, metros = 4f,   giro = -90f, sitio = new Vector3(-7f, 0f, 2f) },
        new Figura { nombre = "gallimimus",    animado = "gallimimus_meshy", medida = Medida.Largo, metros = 5.5f, giro = 0f, sitio = new Vector3(-1.5f, 0f, 2f) },
        new Figura { nombre = "triceratops",   animado = "triceratops_meshy", medida = Medida.Largo, metros = 8f,   giro = 0f, sitio = new Vector3(5f, 0f, 2f) },
    };

    [MenuItem("Primal Defense/Rehacer escena de prueba")]
    public static void Rehacer()
    {
        if (!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;

        var escena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        PonerSuelo();
        PonerLuz();
        PonerCamara();
        foreach (var f in Figuras)
        {
            var figura = (GameObject)PrefabUtility.InstantiatePrefab(CrearPrefab(f));
            // Miran hacia la camara, algo ladeadas para que se vea su forma.
            figura.transform.SetPositionAndRotation(f.sitio, Quaternion.Euler(0f, 145f, 0f));
        }
        EditorSceneManager.SaveScene(escena, Escena);
        if (!System.Array.Exists(EditorBuildSettings.scenes, s => s.path == Escena))
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Escena, true) };
        AssetDatabase.SaveAssets();
    }

    static GameObject CrearPrefab(Figura f)
    {
        string carpeta = Modelos + f.nombre + "/";
        bool animado = !string.IsNullOrEmpty(f.animado);
        string rutaModelo = carpeta + (animado ? f.animado : f.nombre) + ".fbx";
        var importador = (ModelImporter)AssetImporter.GetAtPath(rutaModelo);
        if (importador.materialImportMode != ModelImporterMaterialImportMode.None)
        {
            importador.materialImportMode = ModelImporterMaterialImportMode.None;
            importador.SaveAndReimport();
        }

        var raiz = new GameObject(f.nombre);
        var modelo = Object.Instantiate(AssetDatabase.LoadAssetAtPath<GameObject>(rutaModelo), raiz.transform);
        modelo.name = "modelo";
        if (!animado) modelo.transform.localRotation = Quaternion.Euler(0f, f.giro, 0f) * modelo.transform.localRotation;

        var material = CrearMaterial(carpeta + f.nombre);
        var materiales = string.IsNullOrEmpty(f.mano) ? new[] { material } : new[] { material, CrearMaterial(Modelos + f.mano + "/" + f.mano) };
        foreach (var r in modelo.GetComponentsInChildren<Renderer>()) r.sharedMaterials = materiales;

        if (animado)
        {
            var animador = modelo.GetComponent<Animator>();
            animador.runtimeAnimatorController = CrearControlador(carpeta + f.nombre, rutaModelo);
            animador.applyRootMotion = false; // a las unidades las mueve el juego
            Debug.Log($"FIGURA {f.nombre}: animada con {f.animado}");
            var hecho = PrefabUtility.SaveAsPrefabAsset(raiz, carpeta + f.nombre + ".prefab");
            Object.DestroyImmediate(raiz);
            return hecho;
        }

        Bounds caja = Caja(modelo);
        float actual = f.medida == Medida.Alto ? caja.size.y : caja.size.z;
        modelo.transform.localScale *= f.metros / actual;
        caja = Caja(modelo);
        modelo.transform.position -= new Vector3(caja.center.x, caja.min.y, caja.center.z);

        caja = Caja(modelo);
        Debug.Log($"FIGURA {f.nombre}: ancho {caja.size.x:F2} alto {caja.size.y:F2} largo {caja.size.z:F2} m, suelo {caja.min.y:F3}");
        var prefab = PrefabUtility.SaveAsPrefabAsset(raiz, carpeta + f.nombre + ".prefab");
        Object.DestroyImmediate(raiz);
        return prefab;
    }

    // Un estado por animacion, sin reglas entre ellos: el juego pide la que toca. Empieza en Idle.
    static AnimatorController CrearControlador(string ruta, string rutaModelo)
    {
        var controlador = AssetDatabase.LoadAssetAtPath<AnimatorController>(ruta + ".controller");
        if (controlador == null) controlador = AnimatorController.CreateAnimatorControllerAtPath(ruta + ".controller");
        var maquina = controlador.layers[0].stateMachine;
        foreach (var clip in ComparadorEsqueletos.Ordenar(EscenaComparar.Clips(rutaModelo)))
        {
            AnimatorState estado = null;
            foreach (var e in maquina.states) if (e.state.name == clip.name) estado = e.state;
            if (estado == null) estado = maquina.AddState(clip.name);
            estado.motion = clip;
            if (clip.name == "Idle") maquina.defaultState = estado;
        }
        EditorUtility.SetDirty(controlador);
        return controlador;
    }

    static Bounds Caja(GameObject objeto)
    {
        var partes = objeto.GetComponentsInChildren<Renderer>();
        Bounds caja = partes[0].bounds;
        foreach (var p in partes) caja.Encapsulate(p.bounds);
        return caja;
    }

    static Material CrearMaterial(string ruta)
    {
        var material = AssetDatabase.LoadAssetAtPath<Material>(ruta + ".mat");
        if (material == null)
        {
            material = new Material(GraphicsSettings.currentRenderPipeline.defaultMaterial);
            AssetDatabase.CreateAsset(material, ruta + ".mat");
        }
        material.SetTexture("_BaseMap", AssetDatabase.LoadAssetAtPath<Texture2D>(ruta + ".png"));
        material.SetColor("_BaseColor", Color.white);
        material.SetFloat("_Metallic", 0f);
        material.SetFloat("_Smoothness", 0.1f);
        material.enableInstancing = true;
        EditorUtility.SetDirty(material);
        return material;
    }

    internal static void PonerSuelo()
    {
        const string ruta = "Assets/Escenas/suelo_prueba.mat";
        var material = AssetDatabase.LoadAssetAtPath<Material>(ruta);
        if (material == null)
        {
            material = new Material(GraphicsSettings.currentRenderPipeline.defaultMaterial);
            AssetDatabase.CreateAsset(material, ruta);
        }
        ColorUtility.TryParseHtmlString("#6B7333", out Color musgo); // musgo medio de Spec.md
        material.SetColor("_BaseColor", musgo);
        material.SetFloat("_Smoothness", 0f);
        EditorUtility.SetDirty(material);

        var suelo = GameObject.CreatePrimitive(PrimitiveType.Plane);
        suelo.name = "Suelo";
        suelo.transform.localScale = new Vector3(6f, 1f, 6f); // 60 x 60 m
        suelo.GetComponent<Renderer>().sharedMaterial = material;
    }

    internal static void PonerLuz()
    {
        // Sol arriba a la izquierda: las sombras caen hacia abajo a la derecha de la pantalla.
        var sol = new GameObject("Sol").AddComponent<Light>();
        sol.type = LightType.Directional;
        sol.color = new Color(1f, 0.95f, 0.85f);
        sol.intensity = 1.6f;
        sol.shadows = LightShadows.Soft;
        sol.transform.rotation = Quaternion.LookRotation(new Vector3(0.6f, -1f, -0.45f));

        RenderSettings.sun = sol;
        RenderSettings.ambientMode = AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.55f, 0.56f, 0.58f);
    }

    static void PonerCamara()
    {
        var camara = new GameObject("Camara") { tag = "MainCamera" }.AddComponent<Camera>();
        camara.gameObject.AddComponent<AudioListener>();
        camara.orthographic = true; // como en Godot; lo definitivo sigue pendiente en Spec.md
        camara.orthographicSize = 6.5f;
        camara.clearFlags = CameraClearFlags.SolidColor;
        camara.backgroundColor = new Color(0.15f, 0.2f, 0.12f);
        camara.farClipPlane = 120f;
        camara.transform.rotation = Quaternion.Euler(45f, 0f, 0f);
        camara.transform.position = new Vector3(0f, 0.8f, 0f) - camara.transform.forward * 40f;
    }

    // Saca una foto de la escena, para comprobarla sin dejar el editor abierto: -foto ruta.png
    public static void RehacerYFoto()
    {
        Rehacer();
        string[] args = System.Environment.GetCommandLineArgs();
        string ruta = args[System.Array.IndexOf(args, "-foto") + 1];
        var lienzo = new RenderTexture(1600, 900, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 };
        var camara = Camera.main;
        camara.targetTexture = lienzo;
        // La primera imagen sale con las texturas a medio cargar: vale la segunda.
        for (int i = 0; i < 2; i++)
            RenderPipeline.SubmitRenderRequest(camara, new RenderPipeline.StandardRequest { destination = lienzo });
        RenderTexture.active = lienzo;
        var foto = new Texture2D(1600, 900, TextureFormat.RGB24, false);
        foto.ReadPixels(new Rect(0, 0, 1600, 900), 0, 0);
        File.WriteAllBytes(ruta, foto.EncodeToPNG());
        camara.targetTexture = null;
        RenderTexture.active = null;
    }
}
