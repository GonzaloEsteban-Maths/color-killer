using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

// Prepara los modelos animados y la escena que compara sus esqueletos.
// Menu: Primal Defense > Comparar esqueletos.
public static class EscenaComparar
{
    const string Escena = "Assets/Escenas/CompararEsqueletos.unity";

    static readonly (string ruta, string[] materiales, string titulo, Vector3 sitio)[] Figuras =
    {
        ("Assets/Modelos/raptor/raptor_meshy.fbx", new[] { "Assets/Modelos/raptor/raptor.mat" }, "Raptor", new Vector3(0f, 0f, 7f)),
        ("Assets/Modelos/gallimimus/gallimimus_meshy.fbx", new[] { "Assets/Modelos/gallimimus/gallimimus.mat" }, "Gallimimus", new Vector3(0f, 0f, 1.5f)),
        ("Assets/Modelos/triceratops/triceratops_meshy.fbx", new[] { "Assets/Modelos/triceratops/triceratops.mat" }, "Triceratops", new Vector3(0f, 0f, -6f)),
        ("Assets/Modelos/guerrero_maza/guerrero_maza_meshy.fbx", new[] { "Assets/Modelos/guerrero_maza/guerrero_maza.mat", "Assets/Modelos/maza_a/maza_a.mat" }, "Guerrero con maza", new Vector3(0f, 0f, 11f)),
    };

    [MenuItem("Primal Defense/Comparar esqueletos")]
    public static void Abrir()
    {
        if (!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        if (!File.Exists(Escena)) Montar();
        EditorSceneManager.OpenScene(Escena);
        EditorApplication.ExecuteMenuItem("Window/General/Game");
        EditorApplication.EnterPlaymode();
    }

    static void Montar()
    {
        foreach (var f in Figuras) Importar(f.ruta);
        var escena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        EscenaPrueba.PonerSuelo();
        EscenaPrueba.PonerLuz();
        var camara = new GameObject("Camara") { tag = "MainCamera" }.AddComponent<Camera>();
        camara.gameObject.AddComponent<AudioListener>();
        camara.clearFlags = CameraClearFlags.SolidColor;
        camara.backgroundColor = new Color(0.45f, 0.55f, 0.62f);
        camara.fieldOfView = 40f;

        var comparador = new GameObject("Comparador").AddComponent<ComparadorEsqueletos>();
        comparador.camara = camara;
        comparador.animales = Figuras.Select(f =>
        {
            var animal = (GameObject)PrefabUtility.InstantiatePrefab(AssetDatabase.LoadAssetAtPath<GameObject>(f.ruta));
            animal.transform.position = f.sitio;
            animal.GetComponentInChildren<SkinnedMeshRenderer>().sharedMaterials = f.materiales.Select(AssetDatabase.LoadAssetAtPath<Material>).ToArray();
            return new ComparadorEsqueletos.Animal
            {
                titulo = f.titulo,
                animator = animal.GetComponent<Animator>(),
                clips = ComparadorEsqueletos.Ordenar(Clips(f.ruta)),
            };
        }).ToArray();
        EditorSceneManager.SaveScene(escena, Escena);
    }

    internal static AnimationClip[] Clips(string ruta) =>
        AssetDatabase.LoadAllAssetsAtPath(ruta).OfType<AnimationClip>().Where(c => !c.name.StartsWith("__")).ToArray();

    static void Importar(string ruta)
    {
        var modelo = (ModelImporter)AssetImporter.GetAtPath(ruta);
        modelo.materialImportMode = ModelImporterMaterialImportMode.None;
        modelo.animationType = ModelImporterAnimationType.Generic;
        modelo.avatarSetup = ModelImporterAvatarSetup.CreateFromThisModel;
        modelo.animationCompression = ModelImporterAnimationCompression.Optimal;
        modelo.animationRotationError = 0.1f;
        modelo.animationPositionError = 0.1f;
        var clips = modelo.defaultClipAnimations;
        foreach (var c in clips)
        {
            c.name = c.takeName.Split('|').Last();
            c.loopTime = c.name == "Idle" || c.name == "Run";
        }
        modelo.clipAnimations = clips;
        modelo.SaveAndReimport();
    }

    // Comprueba sin abrir el editor: -foto carpeta
    public static void Comprobar()
    {
        Montar();
        string[] args = System.Environment.GetCommandLineArgs();
        string carpeta = args[System.Array.IndexOf(args, "-foto") + 1];
        var comparador = Object.FindAnyObjectByType<ComparadorEsqueletos>();
        var camara = comparador.camara;
        var mira = Quaternion.Euler(12f, 90f, 0f);
        camara.transform.SetPositionAndRotation(comparador.centro - mira * Vector3.forward * 15f, mira);
        var lienzo = new RenderTexture(1600, 800, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 };
        var malla = new Mesh();
        for (int c = 0; c < 4; c++)
        {
            foreach (var a in comparador.animales)
            {
                var clip = a.clips[c];
                var piel = a.animator.GetComponentInChildren<SkinnedMeshRenderer>();
                float bajo = 99f, alto = -99f, fin = 0f;
                for (int i = 0; i <= 24; i++)
                {
                    clip.SampleAnimation(a.animator.gameObject, clip.length * i / 24f);
                    piel.BakeMesh(malla, true);
                    fin = malla.vertices.Min(v => piel.transform.TransformPoint(v).y);
                    bajo = Mathf.Min(bajo, fin);
                    alto = Mathf.Max(alto, fin);
                }
                Debug.Log($"CLIP {a.titulo} {clip.name}: {clip.length:F3} s, {clip.frameRate} fps, bucle {clip.isLooping}, suelo min {bajo * 100f:F1} max {alto * 100f:F1} final {fin * 100f:F1} cm, tamano {malla.bounds.size}, huesos {piel.bones.Length}, triangulos {piel.sharedMesh.triangles.Length / 3}");
                clip.SampleAnimation(a.animator.gameObject, clip.length * (c == 3 ? 1f : 0.45f));
            }
            camara.targetTexture = lienzo;
            for (int i = 0; i < 2; i++)
                RenderPipeline.SubmitRenderRequest(camara, new RenderPipeline.StandardRequest { destination = lienzo });
            RenderTexture.active = lienzo;
            var foto = new Texture2D(1600, 800, TextureFormat.RGB24, false);
            foto.ReadPixels(new Rect(0, 0, 1600, 800), 0, 0);
            File.WriteAllBytes($"{carpeta}/unity_{c}.png", foto.EncodeToPNG());
            camara.targetTexture = null;
            RenderTexture.active = null;
        }
    }
}
