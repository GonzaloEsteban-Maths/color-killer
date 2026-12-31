using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;


public class Valle : MonoBehaviour {
    [System.Serializable] class Parte { public string nombre; public float[] datos,mezcla; public int[] indices; }
    [System.Serializable] class Hueso { public string nombre; public int padre; public float x,y,z; }
    [System.Serializable] class Puesto { public float x,z; }
    [System.Serializable] class Modelo {
        public float escala;
        public Puesto[] puestos;
        public Parte[] partes;
        public Hueso[] huesos;
        public float[] reposo,andar,atacar;
    }
    Modelo modelo;
    Transform[][] grupo;
    Vector3[] puestos;
    Transform[] original;
    Transform[] huesos;
    Matrix4x4[] enlaces;
    float marcha;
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
        vista.orthographicSize=3.45f;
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

        modelo=JsonUtility.FromJson<Modelo>(Resources.Load<TextAsset>("Valle").text);
        huesos=new Transform[modelo.huesos.Length];
        enlaces=new Matrix4x4[huesos.Length];
        for(int i=0;i<huesos.Length;i++){
            var h=modelo.huesos[i];
            var t=huesos[i]=new GameObject(h.nombre).transform;
            t.SetParent(h.padre<0?cuerpo:huesos[h.padre],false);
            t.position=cuerpo.TransformPoint(h.x,h.y,h.z);
            enlaces[i]=t.worldToLocalMatrix*cuerpo.localToWorldMatrix;
        }
        foreach(var p in modelo.partes) Crear(p);
        raiz.localScale=Vector3.one*modelo.escala;
        original=raiz.GetComponentsInChildren<Transform>();
        grupo=new Transform[modelo.puestos.Length][];
        puestos=new Vector3[grupo.Length];
        grupo[0]=original;
        for(int i=1;i<grupo.Length;i++){
            var p=modelo.puestos[i];
            puestos[i]=new Vector3(p.x,0,p.z);
            var copia=Instantiate(raiz,puestos[i],raiz.rotation);
            copia.name="Guerrero "+(i+1);
            grupo[i]=copia.GetComponentsInChildren<Transform>();
        }
        PrepararChispas();
    }

    void Crear(Parte p) {
        var obj=new GameObject(p.nombre);
        var t=obj.transform;
        bool suelo=p.nombre=="Claro";
        t.SetParent(suelo?transform:cuerpo,false);
        int n=p.datos.Length/5;
        var vertices=new Vector3[n];
        var uv=new Vector2[n];
        var indices=new int[n];
        for(int i=0;i<n;i++){
            int j=i*5;
            vertices[i]=new Vector3(p.datos[j],p.datos[j+1],p.datos[j+2]);

            uv[i]=new Vector2(p.datos[j+3],p.datos[j+4]);
            indices[i]=i;
        }
        var m=new Mesh { vertices=vertices, uv=uv, triangles=suelo?indices:p.indices };
        m.RecalculateNormals();
        if(!suelo){
            var pesos=new BoneWeight[n];
            for(int i=0;i<n;i++){
                int j=3*i;
                float b=p.mezcla[j+2];
                pesos[i]=new BoneWeight{
                    boneIndex0=(int)p.mezcla[j],boneIndex1=(int)p.mezcla[j+1],
                    weight0=1-b,weight1=b
                };
            }
            m.bindposes=enlaces;
            m.boneWeights=pesos;
            var piel=obj.AddComponent<SkinnedMeshRenderer>();
            piel.sharedMesh=m;
            piel.bones=huesos;
            piel.rootBone=cuerpo;
            piel.localBounds=new Bounds(Vector3.up,Vector3.one*6);
            piel.sharedMaterial=pintura;
            return;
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

    public void Caminar(Vector3 p){
        destino=new Vector3(Mathf.Clamp(p.x,-4,4),0,Mathf.Clamp(p.z,-2,2));
    }
    public void Atacar(){golpe=Time.time; impacto=false;}
    void Update(){
        float ahora=Time.time;
        if(Input.GetKeyDown(KeyCode.R)){muerte=golpe=-2; impacto=true; destino=raiz.position;}
        if(Input.GetKeyDown(KeyCode.M)&&muerte<0) muerte=ahora;
        if(Input.GetKeyDown(KeyCode.B)) pintura.mainTexture=pintura.mainTexture==azul?rojo:azul;
        vista.orthographicSize=Mathf.Clamp(vista.orthographicSize-Input.mouseScrollDelta.y*.4f,1.35f,7);
        vista.transform.position=Vector3.Lerp(raiz.position+Vector3.up*1.03f+Vector3.Lerp(Vector3.zero,new Vector3(-.6f,0,.94f),Mathf.InverseLerp(1.35f,3.45f,vista.orthographicSize)),Vector3.zero,Mathf.InverseLerp(3.45f,5.8f,vista.orthographicSize))-vista.transform.forward*18;
        if(Input.GetMouseButtonDown(0)&&muerte<0){
            var r=vista.ScreenPointToRay(Input.mousePosition);
            if(new Plane(Vector3.up,0).Raycast(r,out float distancia)){
                var p=r.GetPoint(distancia);
                Caminar(p);
            }
        }
        if(Input.GetKeyDown(KeyCode.Space)&&muerte<0&&ahora-golpe>.86f) Atacar();
        float a=ahora-golpe;
        var rumbo=destino-raiz.position;
        bool andar=muerte<0&&a>.86f&&rumbo.sqrMagnitude>.000001f;
        float velocidad=0;
        if(andar){
            velocidad=Mathf.Min(1,Mathf.Sqrt(rumbo.magnitude/.22f))*Mathf.Max(0,Vector3.Dot(-raiz.forward,rumbo.normalized));
            raiz.rotation=Quaternion.Slerp(raiz.rotation,Quaternion.LookRotation(-rumbo),1-Mathf.Exp(-16*Time.deltaTime));
        }
        marcha=Mathf.MoveTowards(marcha,velocidad,Time.deltaTime*(velocidad>marcha?7:9));
        if(andar){
            float avance=Mathf.Min(rumbo.magnitude,2.2f*modelo.escala*marcha*Time.deltaTime);
            raiz.position+=rumbo.normalized*avance;
            reloj=Mathf.Repeat(reloj+avance/(1.364f*modelo.escala),1);
        }
        float caer=muerte<0?0:Mathf.SmoothStep(0,1,(ahora-muerte)/.55f);
        cuerpo.localPosition=Vector3.up*(caer*.33f);
        cuerpo.localRotation=Quaternion.Euler(0,0,caer*90);
        huesos[0].localPosition=new Vector3(Canal(0,a),1.003f+Canal(1,a),Canal(2,a));
        for(int i=0;i<huesos.Length;i++){
            int j=3+3*i;
            huesos[i].localRotation=Quaternion.Euler(Canal(j,a),Canal(j+1,a),Canal(j+2,a));
        }
        // Las copias comparten las mallas y conservan su puesto al girar.
        for(int i=1;i<grupo.Length;i++){
            var copia=grupo[i];
            copia[0].SetPositionAndRotation(raiz.position+puestos[i],raiz.rotation);
            for(int j=1;j<copia.Length;j++){
                copia[j].localPosition=original[j].localPosition;
                copia[j].localRotation=original[j].localRotation;
            }
        }
        if(muerte<0&&!impacto&&a>=.46f&&a<1.5f){
            impacto=true;
            var punto=huesos[huesos.Length-1].TransformPoint(.165f,1.052f,-.44f);
            foreach(var puesto in puestos)
            for(int i=0;i<12;i++){
                float s=(i-5.5f)/5.5f;
                chispas.Emit(new ParticleSystem.EmitParams{position=punto+puesto, velocity=raiz.rotation*new Vector3(4*s,4-2*s*s,-(i%3))},1);
            }
        }
    }
    float Muestra(float[] datos,int canal,float tiempo){
        int n=modelo.reposo.Length;
        int cuadro=Mathf.Clamp(Mathf.FloorToInt(tiempo),0,datos.Length/n-2);
        int i=cuadro*n+canal;
        return Mathf.Lerp(datos[i],datos[i+n],tiempo-cuadro);
    }
    float Canal(int i,float a){
        float baseLocal=modelo.reposo[i];
        float pose=a<.86f?Muestra(modelo.atacar,i,a*100):baseLocal;
        return pose+marcha*(Muestra(modelo.andar,i,reloj*64)-baseLocal);
    }
}




