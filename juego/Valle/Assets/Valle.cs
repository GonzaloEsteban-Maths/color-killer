using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using System.Collections.Generic;

public class Valle : MonoBehaviour {
    [System.Serializable] class Parte { public string nombre; public float x,y,z; public float[] datos; }
    [System.Serializable] class Modelo { public Parte[] partes; }
    readonly Dictionary<string,Transform> huesos = new Dictionary<string,Transform>();
    Transform raiz, cuerpo;
    Camera vista;
    ParticleSystem chispas;
    Material pintura;
    Texture2D azul, rojo;
    Vector3 destino;
    float golpe=-2, muerte=-2, reloj;
    bool impacto=true;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Abrir() { new GameObject("Claro del silex").AddComponent<Valle>(); }

    void Start() {
        foreach(var luz in FindObjectsOfType<Light>()) luz.enabled=false;
        vista=Camera.main;
        if(!vista) vista=new GameObject("Camara").AddComponent<Camera>();
        vista.orthographic=true;
        vista.orthographicSize=5.1f;
        vista.transform.rotation=Quaternion.Euler(50,0,0);
        vista.transform.position=-vista.transform.forward*18;
        vista.clearFlags=CameraClearFlags.SolidColor;
        vista.backgroundColor=new Color(.18f,.21f,.24f);
        vista.allowHDR=true;
        vista.GetUniversalAdditionalCameraData().renderPostProcessing=true;
        var volumen=gameObject.AddComponent<Volume>();
        volumen.isGlobal=true;
        var bloom=volumen.profile.Add<Bloom>(true);
        bloom.threshold.Override(1.1f);
        bloom.intensity.Override(.32f);
        var sol=new GameObject("Sol").AddComponent<Light>();
        sol.type=LightType.Directional;
        sol.transform.rotation=Quaternion.Euler(52,-38,0);
        sol.color=new Color(1,.87f,.68f);
        sol.intensity=.85f;
        sol.shadows=LightShadows.Soft;
        sol.shadowStrength=.6f;
        RenderSettings.ambientMode=AmbientMode.Flat;
        RenderSettings.ambientLight=new Color(.52f,.59f,.76f);
        raiz=new GameObject("Guerrero").transform;
        raiz.rotation=Quaternion.Euler(0,-32,0);
        cuerpo=new GameObject("Cadera").transform;
        cuerpo.SetParent(raiz,false);
        pintura=new Material(Shader.Find("Universal Render Pipeline/Lit"));
        pintura.SetFloat("_Smoothness",0); pintura.EnableKeyword("_SPECULARHIGHLIGHTS_OFF");
        azul=Resources.Load<Texture2D>("Pintura");
        pintura.mainTexture=azul;
        rojo=Resources.Load<Texture2D>("Ocre");

        foreach(var p in JsonUtility.FromJson<Modelo>(Resources.Load<TextAsset>("Valle").text).partes) Crear(p);
        PrepararChispas();
    }

    void Crear(Parte p) {
        var obj=new GameObject(p.nombre);
        var t=obj.transform;
        huesos.Add(p.nombre,t);
        bool arma=p.nombre=="Hacha";
        t.SetParent(arma?huesos["BrazoD"]:p.nombre=="Claro"?transform:cuerpo,false);
        t.localPosition=arma?new Vector3(.1f,-.73f,-.374f):new Vector3(p.x,p.y,p.z);
        int n=p.datos.Length/5;
        var vertices=new Vector3[n];
        var uv=new Vector2[n];
        var indices=new int[n];
        for(int i=0;i<n;i++){
            int j=i*5;
            vertices[i]=new Vector3(p.datos[j],p.datos[j+1],p.datos[j+2]);
            if(arma) vertices[i]-=t.localPosition;
            uv[i]=new Vector2(p.datos[j+3],p.datos[j+4]);
            indices[i]=i;
        }
        var m=new Mesh { vertices=vertices, uv=uv, triangles=indices };
        m.RecalculateNormals();
        if(p.nombre!="Claro"){
            // Unir la luz entre caras de la piel sin redondear cuero ni piedra.
            var normales=m.normals;
            var suma=new Dictionary<Vector3,Vector3>();
            for(int i=0;i<n;i++){
                if((int)(uv[i].x*16)!=8) continue;
                suma.TryGetValue(vertices[i],out var acumulada);
                suma[vertices[i]]=acumulada+normales[i];
            }
            for(int i=0;i<n;i++)
                if((int)(uv[i].x*16)==8)
                    normales[i]=Vector3.Lerp(normales[i],suma[vertices[i]].normalized,.77f).normalized;
            m.normals=normales;
        }
        obj.AddComponent<MeshFilter>().sharedMesh=m;
        var material=pintura;
        if(p.nombre=="Claro"){
            material=new Material(pintura);
            material.SetColor("_BaseColor",new Color(.72f,.73f,.75f));

            material.SetFloat("_SpecularHighlights",0);
            material.EnableKeyword("_SPECULARHIGHLIGHTS_OFF");
        }
        obj.AddComponent<MeshRenderer>().sharedMaterial=material;
    }

    void PrepararChispas(){
        chispas=new GameObject("Golpe de silex").AddComponent<ParticleSystem>();
        chispas.Stop(true,ParticleSystemStopBehavior.StopEmittingAndClear);
        var principal=chispas.main;
        principal.loop=false;
        principal.maxParticles=120;
        principal.startLifetime=.4f;
        principal.startSize=.32f;
        principal.gravityModifier=1.6f;
        principal.simulationSpace=ParticleSystemSimulationSpace.World;
        var emision=chispas.emission;
        emision.enabled=false;
        var forma=chispas.shape;
        forma.enabled=false;
        var hojas=chispas.textureSheetAnimation;
        hojas.enabled=true;
        hojas.numTilesX=6;
        hojas.numTilesY=1;
        hojas.frameOverTime=new ParticleSystem.MinMaxCurve(1,AnimationCurve.Linear(0,0,1,.999f));
        var mat=new Material(Shader.Find("Universal Render Pipeline/Particles/Unlit"));
        mat.SetTexture("_BaseMap",Resources.Load<Texture2D>("Chispas"));
        mat.SetColor("_BaseColor",new Color(4,3,2,1));
        mat.SetFloat("_AlphaClip",1);
        mat.EnableKeyword("_ALPHATEST_ON");
        chispas.GetComponent<ParticleSystemRenderer>().sharedMaterial=mat;
    }

    public void Atacar(){golpe=Time.time; impacto=false;}
    void Update(){
        float ahora=Time.time;
        if(Input.GetKeyDown(KeyCode.R)){muerte=golpe=-2; impacto=true; destino=raiz.position;}
        if(Input.GetKeyDown(KeyCode.M)&&muerte<0) muerte=ahora;
        if(Input.GetKeyDown(KeyCode.B)) pintura.mainTexture=pintura.mainTexture==azul?rojo:azul;
        vista.orthographicSize=Mathf.Clamp(vista.orthographicSize-Input.mouseScrollDelta.y*.4f,1.35f,7);
        vista.transform.position=Vector3.Lerp(raiz.position+Vector3.up*1.3f,Vector3.zero,Mathf.InverseLerp(1.35f,5.1f,vista.orthographicSize))-vista.transform.forward*18;
        if(Input.GetMouseButtonDown(0)&&muerte<0){
            var r=vista.ScreenPointToRay(Input.mousePosition);
            if(new Plane(Vector3.up,0).Raycast(r,out float distancia)){
                var p=r.GetPoint(distancia);
                destino=new Vector3(Mathf.Clamp(p.x,-4,4),0,Mathf.Clamp(p.z,-2,2));
            }
        }
        if(Input.GetKeyDown(KeyCode.Space)&&muerte<0&&ahora-golpe>.8f) Atacar();
        float a=ahora-golpe;
        bool andar=muerte<0&&a>.8f&&(destino-raiz.position).sqrMagnitude>.001f;
        if(andar){
            raiz.rotation=Quaternion.LookRotation(raiz.position-destino);
            raiz.position=Vector3.MoveTowards(raiz.position,destino,3*Time.deltaTime);
        }
        reloj+=Time.deltaTime*(andar?11:3);
        float paso=andar?Mathf.Sin(reloj)*37:0;
        float caer=muerte<0?0:Mathf.SmoothStep(0,1,(ahora-muerte)/.55f);
        float subir=Mathf.SmoothStep(0,1,a/.3f);
        float bajar=Mathf.SmoothStep(0,1,(a-.3f)/.16f);
        float volver=Mathf.SmoothStep(0,1,(a-.46f)/.34f);
        float t=(bajar-volver)*(1-caer);
        cuerpo.localPosition=Vector3.up*(caer*.33f+(andar?.093f*Mathf.Abs(Mathf.Sin(reloj)):.025f*Mathf.Sin(reloj))-.27f*t);
        cuerpo.localRotation=Quaternion.Euler(0,0,caer*90);
        Girar("PiernaI",paso); Girar("PiernaD",-paso);
        Girar("BrazoI",-paso-12*t);
        Girar("BrazoD",paso+108*(subir-bajar)+35*t);
        Girar("Hacha",-155*t);
        if(muerte<0&&!impacto&&a>=.46f&&a<1.5f){
            impacto=true;
            var punto=huesos["Hacha"].TransformPoint(0,.85f,-.43f);
            for(int i=0;i<12;i++){
                float s=(i-5.5f)/5.5f;
                chispas.Emit(new ParticleSystem.EmitParams{position=punto, velocity=raiz.rotation*new Vector3(4*s,4-2*s*s,-(i%3))},1);
            }
        }
    }
    void Girar(string nombre,float grados){huesos[nombre].localRotation=Quaternion.Euler(grados,0,0);}
}




