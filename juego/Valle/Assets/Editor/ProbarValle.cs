using UnityEditor;
using UnityEngine;
using System.IO;

[InitializeOnLoad]
static class ProbarValle {
    const string Clave = "Valle.Prueba";
    static ProbarValle() {
        if (SessionState.GetBool(Clave,false)) EditorApplication.update += Revisar;
    }
    public static void Jugar() { Preparar.Configurar(); EditorApplication.isPlaying = true; }
    public static void Iniciar() {
        Preparar.Configurar(); SessionState.SetBool(Clave,true);
        EditorApplication.isPlaying = true;
    }
    static bool atacando, andando;
    static float inicio;
    static void Revisar() {
        if (!EditorApplication.isPlaying || Time.frameCount < 15) return;
        if(atacando && Time.time-inicio<.50f) return;
        if(andando && Time.time-inicio<.43f) return;

        try {
            var camara = Object.FindObjectOfType<Camera>();
            var destino = new RenderTexture(960,540,24);
            camara.targetTexture = destino;
            camara.Render();
            RenderTexture.active = destino;
            var foto = new Texture2D(960,540,TextureFormat.RGB24,false);
            foto.ReadPixels(new Rect(0,0,960,540),0,0);
            foto.Apply();
            File.WriteAllBytes(atacando?"Logs/Golpe.png":andando?"Logs/Paso.png":"Logs/Claro.png",foto.EncodeToPNG());
            RenderTexture.active = null;
            camara.targetTexture = null;
            if(andando){
                if(GameObject.Find("Guerrero").transform.position.magnitude<.1f)
                    throw new System.Exception("El guerrero no ha avanzado");
                Object.FindObjectOfType<Valle>().Atacar();
                inicio=Time.time;
                atacando=true;
                andando=false;
                return;
            }
            if(!atacando){
                camara.targetTexture = destino;
                var posicion = camara.transform.position;
                camara.orthographicSize=1.35f;
                camara.transform.position=Vector3.up*1.03f-camara.transform.forward*18;
                camara.Render();
                RenderTexture.active=destino;
                foto.ReadPixels(new Rect(0,0,960,540),0,0);
                foto.Apply();
                File.WriteAllBytes("Logs/Detalle.png",foto.EncodeToPNG());
                RenderTexture.active=null;
                camara.targetTexture=null;
                camara.transform.position=posicion;
                camara.orthographicSize=3.45f;
                Object.FindObjectOfType<Valle>().Caminar(new Vector3(1.6f,0,-1.7f));
                inicio=Time.time;
                andando=true;
                return;
            }
            EditorApplication.update -= Revisar;
            SessionState.SetBool(Clave,false);
            int total = 0;
            foreach(var pieza in GameObject.Find("Guerrero").GetComponentsInChildren<SkinnedMeshRenderer>())
                total += pieza.sharedMesh.triangles.Length / 3;
            var efecto = GameObject.Find("Golpe de silex").GetComponent<ParticleSystem>();
            Debug.Log("Valle: chispas " + efecto.particleCount + ", triangulos " + total + ", fotogramas " + efecto.textureSheetAnimation.numTilesX);
            EditorApplication.Exit(total==26650 && efecto.particleCount==48 && GameObject.Find("Guerrero 4")!=null && efecto.textureSheetAnimation.numTilesX==6 ? 0 : 1);
        } catch(System.Exception e) { Debug.LogException(e); EditorApplication.Exit(1); }
    }
}





