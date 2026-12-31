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
    static bool atacando;
    static float inicio;
    static void Revisar() {
        if (!EditorApplication.isPlaying || Time.frameCount < 15) return;
        if(atacando && Time.time-inicio<.56f) return;

        try {
            var camara = Object.FindObjectOfType<Camera>();
            var destino = new RenderTexture(960,540,24);
            camara.targetTexture = destino;
            camara.Render();
            RenderTexture.active = destino;
            var foto = new Texture2D(960,540,TextureFormat.RGB24,false);
            foto.ReadPixels(new Rect(0,0,960,540),0,0);
            foto.Apply();
            File.WriteAllBytes(atacando?"Logs/Golpe.png":"Logs/Claro.png",foto.EncodeToPNG());
            RenderTexture.active = null;
            camara.targetTexture = null;
            if(!atacando){
                camara.targetTexture = destino;
                var posicion = camara.transform.position;
                camara.orthographicSize=1.35f;
                camara.transform.position+=Vector3.up*1.3f;
                camara.Render();
                RenderTexture.active=destino;
                foto.ReadPixels(new Rect(0,0,960,540),0,0);
                foto.Apply();
                File.WriteAllBytes("Logs/Detalle.png",foto.EncodeToPNG());
                RenderTexture.active=null;
                camara.targetTexture=null;
                camara.transform.position=posicion;
                camara.orthographicSize=5.1f;
                Object.FindObjectOfType<Valle>().Atacar();
                inicio=Time.time;
                atacando=true;
                return;
            }
            EditorApplication.update -= Revisar;
            SessionState.SetBool(Clave,false);
            int total = 0;
            foreach(var pieza in GameObject.Find("Guerrero").GetComponentsInChildren<MeshFilter>())
                total += pieza.sharedMesh.triangles.Length / 3;
            var efecto = GameObject.Find("Golpe de silex").GetComponent<ParticleSystem>();
            Debug.Log("Valle: chispas " + efecto.particleCount + ", triangulos " + total + ", fotogramas " + efecto.textureSheetAnimation.numTilesX);
            EditorApplication.Exit(total==2498 && efecto.particleCount==12 && efecto.textureSheetAnimation.numTilesX==6 ? 0 : 1);
        } catch(System.Exception e) { Debug.LogException(e); EditorApplication.Exit(1); }
    }
}





