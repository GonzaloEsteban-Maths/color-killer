using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

// Controlador de la escena de prueba gris "Prueba_la-boca-de-la-marea".
// Lee el JSON del mapa, construye la navegacion doble (Bajamar/Pleamar), gestiona camara RTS,
// seleccion, ordenes, formaciones, torre basica, oleadas, botones de prueba y medicion de FPS.
public class EscenaPruebaMapa : MonoBehaviour
{
    [System.Serializable]
    public class Aspecto
    {
        public GameObject prefab;
        public Material[] materiales;
        public float correNatural = 3.5f;
        public float ritmoAtaque = 1f;
        public float atras;
        public float altoBarra = 2.3f;
    }

    public TextAsset jsonMapa;
    public GameObject raizMapa;
    public GameObject planoAgua;
    public Camera camara;
    public Aspecto guerrero, raptor, gallimimus, triceratops;
    public Material barrasMat;
    public Material matSencilloBase;

    static readonly int Idle = Animator.StringToHash("Idle"), Run = Animator.StringToHash("Run"), Attack = Animator.StringToHash("Attack"), Death = Animator.StringToHash("Death");
    static readonly Color BarraTribu = new Color(0.18f, 0.44f, 0.77f), BarraFiera = new Color(0.76f, 0.25f, 0.18f), BarraSel = new Color(0.55f, 0.78f, 0.96f), BarraFondo = new Color(0.05f, 0.04f, 0.04f, 0.85f);

    class Vista
    {
        public SimulacionMarea.Unidad u;
        public Aspecto a;
        public GameObject objeto;
        public Transform sitio;
        public Animator anim;
        public Renderer[] renderers;
        public int estado, ataques;
        public bool esCaja;
    }

    DatosMapaMarea datos;
    NavegacionMarea nav;
    SimulacionMarea sim;
    Bounds boundsMapa;
    Lote loteBarras;
    Mesh mallaCuadro;

    readonly List<Vista> vistas = new List<Vista>();
    readonly Dictionary<SimulacionMarea.Especie, Queue<Vista>> pool = new Dictionary<SimulacionMarea.Especie, Queue<Vista>>();
    readonly List<GameObject> objetosTorre = new List<GameObject>();
    readonly List<GameObject> objetosMarcadores = new List<GameObject>();
    GameObject cajaSarkaPrefab, fantasmaTorre, barraHoguera;

    // Camara RTS fija a 45 grados
    Vector3 mira;
    float zoom = 26f;
    float shadowAntes;
    UniversalRenderPipelineAsset urp;

    // Interaccion
    bool arrastrando;
    Vector2 inicioArrastre, finArrastre;
    bool modoTorre;
    bool mostrarRutas = true;
    bool mostrarZonas = true;
    bool midiendo;
    float sobra, fotograma = 1f / 60f, msSim;
    int visiblesEnPantalla;
    int ultimoAfectadosMarea;
    string avisoUI = "";
    float avisoTiempo;

    void OnEnable()
    {
        urp = GraphicsSettings.currentRenderPipeline as UniversalRenderPipelineAsset;
        if (urp != null) shadowAntes = urp.shadowDistance;
    }

    void OnDisable()
    {
        if (urp != null) urp.shadowDistance = shadowAntes;
    }

    void Start()
    {
        // Calcular bounds exactos del mapa FBX importado
        var rends = raizMapa.GetComponentsInChildren<Renderer>();
        boundsMapa = rends[0].bounds;
        foreach (var r in rends) boundsMapa.Encapsulate(r.bounds);

        // Asegurar MeshColliders en terreno y rampas para poder hornear la navegacion exacta
        foreach (var mf in raizMapa.GetComponentsInChildren<MeshFilter>())
        {
            string nom = mf.gameObject.name;
            if ((nom.StartsWith("LBM_Terreno_") || nom.StartsWith("LBM_Rampa_") || nom.StartsWith("Terreno_") || nom.StartsWith("Rampa_")) && mf.gameObject.GetComponent<MeshCollider>() == null)
            {
                var mc = mf.gameObject.AddComponent<MeshCollider>();
                mc.sharedMesh = mf.sharedMesh;
            }
        }

        datos = DatosMapaMarea.Cargar(jsonMapa.text);
        datos.CalibrarConBounds(boundsMapa);
        nav = new NavegacionMarea(boundsMapa, datos);
        sim = new SimulacionMarea(datos, nav, 1);

        mallaCuadro = MallasEfectos.Cuadro();
        loteBarras = new Lote(mallaCuadro, barrasMat);

        // Bloque de referencia de Sarka (12.4 x 6.33 x 9.33 m)
        cajaSarkaPrefab = GameObject.CreatePrimitive(PrimitiveType.Cube);
        cajaSarkaPrefab.name = "Sarka_Ref_Prefab";
        cajaSarkaPrefab.transform.localScale = new Vector3(9.33f, 6.33f, 12.4f);
        Destroy(cajaSarkaPrefab.GetComponent<Collider>());
        var rSarka = cajaSarkaPrefab.GetComponent<Renderer>();
        rSarka.sharedMaterial = CrearMatSencillo(new Color(0.85f, 0.28f, 0.12f));
        cajaSarkaPrefab.SetActive(false);

        // Fantasma para colocar torre basica
        fantasmaTorre = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        fantasmaTorre.name = "Fantasma_Torre";
        fantasmaTorre.transform.localScale = new Vector3(2.4f, 2.2f, 2.4f);
        Destroy(fantasmaTorre.GetComponent<Collider>());
        fantasmaTorre.SetActive(false);

        // Plano de agua pleamar posicionado sobre el mapa
        if (planoAgua != null)
        {
            planoAgua.transform.position = new Vector3(boundsMapa.center.x, datos.zAguaPleamar, boundsMapa.center.z);
            planoAgua.transform.localScale = new Vector3(datos.ancho / 10f, 1f, datos.alto / 10f);
            planoAgua.SetActive(false);
        }

        ConstruirMarcadoresJSON();
        EmpezarPartida();

        // Centrar camara para ver todo el mapa en la primera impresion (216 x 144 m)
        mira = new Vector3(boundsMapa.center.x, 2f, boundsMapa.center.z);
        zoom = 76f;

        // Modos automaticos por linea de comandos
        var args = System.Environment.GetCommandLineArgs();
        int idxM = System.Array.IndexOf(args, "-medirMapa");
        if (idxM >= 0 && idxM + 1 < args.Length) StartCoroutine(MedirRendimiento(args[idxM + 1]));
        int idxC = System.Array.IndexOf(args, "-comprobarMapa");
        if (idxC >= 0 && idxC + 1 < args.Length) StartCoroutine(ComprobarMapa(args[idxC + 1]));
    }

    Material CrearMatSencillo(Color c)
    {
        var m = matSencilloBase != null ? new Material(matSencilloBase) : new Material(barrasMat);
        if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", c);
        if (m.HasProperty("_Color")) m.SetColor("_Color", c);
        if (m.HasProperty("_Tinte")) m.SetColor("_Tinte", c);
        return m;
    }

    Material matFantasma;

    void ConstruirMarcadoresJSON()
    {
        foreach (var go in objetosMarcadores) if (go != null) Destroy(go);
        objetosMarcadores.Clear();

        // Rutas principales (rojo) y desvios solo bajamar (naranja turquesa)
        foreach (var r in datos.rutasPrincipales) CrearLineaRuta(r, new Color(0.85f, 0.22f, 0.16f), 0.7f, 0.35f);
        foreach (var r in datos.rutasBajamar) CrearLineaRuta(r, new Color(0.95f, 0.65f, 0.18f), 0.5f, 0.25f);

        // Rectangulo de chozas (azul tribu)
        CrearMarcoRect(datos.AUnityRect(datos.zonaChozas), datos.zBasalto + 0.15f, new Color(0.31f, 0.57f, 0.86f), 0.45f);
        // Zonas inundables (turquesa)
        foreach (var z in datos.zonasInundables)
            CrearMarcoRect(datos.AUnityRect(z.rectBlender), z.z + 0.18f, new Color(0.20f, 0.62f, 0.66f), 0.40f);
    }

    void CrearLineaRuta(DatosMapaMarea.Ruta ruta, Color color, float ancho, float altoExtra)
    {
        var go = new GameObject("Ruta_" + ruta.nombre);
        go.transform.SetParent(transform);
        var lr = go.AddComponent<LineRenderer>();
        lr.useWorldSpace = true;
        lr.startWidth = lr.endWidth = ancho;
        lr.material = CrearMatSencillo(color);
        lr.positionCount = ruta.puntosBlender.Count;
        for (int i = 0; i < ruta.puntosBlender.Count; i++)
        {
            var p = datos.AUnity2D(ruta.puntosBlender[i]);
            lr.SetPosition(i, new Vector3(p.x, nav.AlturaMundo(p.x, p.y) + altoExtra, p.y));
        }
        lr.shadowCastingMode = ShadowCastingMode.Off;
        objetosMarcadores.Add(go);
    }

    void CrearMarcoRect(Rect r, float y, Color color, float ancho)
    {
        var go = new GameObject("Zona_Marco");
        go.transform.SetParent(transform);
        var lr = go.AddComponent<LineRenderer>();
        lr.useWorldSpace = true;
        lr.loop = true;
        lr.startWidth = lr.endWidth = ancho;
        lr.material = CrearMatSencillo(color);
        lr.positionCount = 4;
        lr.SetPosition(0, new Vector3(r.xMin, y, r.yMin));
        lr.SetPosition(1, new Vector3(r.xMax, y, r.yMin));
        lr.SetPosition(2, new Vector3(r.xMax, y, r.yMax));
        lr.SetPosition(3, new Vector3(r.xMin, y, r.yMax));
        lr.shadowCastingMode = ShadowCastingMode.Off;
        objetosMarcadores.Add(go);
    }

    void EmpezarPartida()
    {
        LimpiarVistas();
        sim.Reiniciar();
        sim.sinCombate = false;
        if (planoAgua != null) planoAgua.SetActive(false);

        // 3 escuadrones iniciales de 5 guerreros junto al punto de reunion
        var reu = datos.AUnity(datos.puntoReunion);
        var e1 = sim.CrearEscuadron(SimulacionMarea.Guerrero, 5, new Vector2(reu.x, reu.z), FormacionesMarea.Tipo.Grupo);
        var e2 = sim.CrearEscuadron(SimulacionMarea.Guerrero, 5, new Vector2(reu.x - 2f, reu.z + 10f), FormacionesMarea.Tipo.Linea);
        var e3 = sim.CrearEscuadron(SimulacionMarea.Guerrero, 5, new Vector2(reu.x - 2f, reu.z - 10f), FormacionesMarea.Tipo.Cuna);
        foreach (var id in e1.miembros) sim.unidades[id].seleccionada = true;
        foreach (var id in e2.miembros) sim.unidades[id].seleccionada = true;
        foreach (var id in e3.miembros) sim.unidades[id].seleccionada = true;

        SincronizarVistas();
        MostrarAviso("Partida reiniciada — Clic izq/recuadro para elegir, clic der para mover");
    }

    void LimpiarVistas()
    {
        foreach (var v in vistas)
        {
            v.objeto.SetActive(false);
            if (!pool.TryGetValue(v.u.ficha.especie, out var q)) pool[v.u.ficha.especie] = q = new Queue<Vista>();
            q.Enqueue(v);
        }
        vistas.Clear();
        foreach (var go in objetosTorre) if (go != null) Destroy(go);
        objetosTorre.Clear();
    }

    Aspecto AspectoDe(SimulacionMarea.Especie e) => e switch
    {
        SimulacionMarea.Especie.Guerrero => guerrero,
        SimulacionMarea.Especie.Raptor => raptor,
        SimulacionMarea.Especie.Gallimimus => gallimimus,
        SimulacionMarea.Especie.Triceratops => triceratops,
        _ => null
    };

    void SincronizarVistas()
    {
        while (vistas.Count < sim.unidades.Count)
        {
            var u = sim.unidades[vistas.Count];
            var v = ObtenerVista(u);
            vistas.Add(v);
        }
        // Sincronizar mallas de torres
        while (objetosTorre.Count > sim.torres.Count)
        {
            Destroy(objetosTorre[objetosTorre.Count - 1]);
            objetosTorre.RemoveAt(objetosTorre.Count - 1);
        }
        for (int i = 0; i < sim.torres.Count; i++)
        {
            if (i >= objetosTorre.Count)
            {
                var go = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                go.name = "Torre_" + i;
                go.transform.localScale = new Vector3(2.2f, 2.2f, 2.2f);
                go.GetComponent<Renderer>().sharedMaterial = CrearMatSencillo(new Color(0.55f, 0.42f, 0.25f));
                objetosTorre.Add(go);
            }
            var t = sim.torres[i];
            objetosTorre[i].SetActive(t.Viva);
            objetosTorre[i].transform.position = new Vector3(t.pos.x, t.altura + 2.2f, t.pos.y);
        }
    }

    Vista ObtenerVista(SimulacionMarea.Unidad u)
    {
        if (pool.TryGetValue(u.ficha.especie, out var q) && q.Count > 0)
        {
            var rec = q.Dequeue();
            rec.u = u; rec.estado = Idle; rec.ataques = 0;
            rec.objeto.SetActive(true);
            if (rec.anim != null) { rec.anim.speed = 1f; rec.anim.Play(Idle, 0, (u.id * 0.37f) % 1f); }
            return rec;
        }
        Vista v;
        if (u.ficha.especie == SimulacionMarea.Especie.SarkaRef)
        {
            var o = Instantiate(cajaSarkaPrefab, transform);
            o.SetActive(true);
            v = new Vista { u = u, objeto = o, sitio = o.transform, esCaja = true, renderers = o.GetComponentsInChildren<Renderer>() };
            return v;
        }
        var a = AspectoDe(u.ficha.especie);
        var inst = Instantiate(a.prefab, transform);
        var anim = inst.GetComponentInChildren<Animator>();
        if (anim != null)
        {
            AnimatorUtility.OptimizeTransformHierarchy(anim.gameObject, null);
            anim.cullingMode = AnimatorCullingMode.CullUpdateTransforms;
            anim.Play(Idle, 0, (u.id * 0.37f) % 1f);
        }
        var pieles = inst.GetComponentsInChildren<SkinnedMeshRenderer>();
        if (a.materiales != null && a.materiales.Length > 0)
            foreach (var p in pieles) p.sharedMaterials = a.materiales;
        v = new Vista { u = u, a = a, objeto = inst, sitio = inst.transform, anim = anim, renderers = inst.GetComponentsInChildren<Renderer>() };
        return v;
    }

    void MostrarAviso(string texto) { avisoUI = texto; avisoTiempo = 3.5f; }

    void CrearCargaUnidades(int total)
    {
        LimpiarVistas();
        sim.Reiniciar();
        sim.sinCombate = true;
        if (planoAgua != null) planoAgua.SetActive(false);

        int nTribu = total / 2;
        int nEnem = total - nTribu;
        int escSize = 10;
        var baseT = datos.AUnity(datos.puntoReunion);

        var campoComun = nav.CalcularCampo(nav.CeldaTransitableCercana(new Vector2(boundsMapa.center.x + 48f, boundsMapa.center.z), true), true);
        for (int i = 0; i < nTribu; i += escSize)
        {
            int c = Mathf.Min(escSize, nTribu - i);
            int idx = i / escSize;
            float ox = (idx % 6) * 8f - 10f;
            float oz = (idx / 6) * 7f - 28f;
            var esc = sim.CrearEscuadron(SimulacionMarea.Guerrero, c, new Vector2(baseT.x + ox, baseT.z + oz), FormacionesMarea.Tipo.Grupo);
            esc.destino = campoComun.destino;
            esc.campo = campoComun;
            esc.enMarcha = true;
            foreach (int id in esc.miembros) sim.unidades[id].seleccionada = true;
        }
        for (int i = 0; i < nEnem; i++)
        {
            var ent = datos.entradas[i % datos.entradas.Count];
            var p3 = datos.AUnity(ent.posBlender);
            float col = (i % 10 - 4.5f) * 2.2f;
            float fila = (i / 10) * 1.4f;
            var p = nav.CeldaTransitableCercana(new Vector2(p3.x - fila * 0.6f, p3.z + col), false);
            var f = (i % 20 == 0) ? SimulacionMarea.Triceratops : (i % 4 == 0 ? SimulacionMarea.Gallimimus : SimulacionMarea.Raptor);
            sim.PonerUnidad(f, p, 180f);
        }
        SincronizarVistas();
        MostrarAviso($"Carga de prueba: {total} unidades animadas en movimiento");
    }

    void LanzarPruebaSarkaYEscuadron()
    {
        var ent = datos.entradas[0]; // Arco Norte
        var rutaPts = new List<Vector2>();
        foreach (var pt in datos.rutasPrincipales[0].puntosBlender) rutaPts.Add(datos.AUnity2D(pt));
        var pIni = datos.AUnity2D(new Vector2(ent.posBlender.x, ent.posBlender.y));
        var sarka = sim.PonerUnidad(SimulacionMarea.SarkaRef, pIni, -90f);
        sim.PonerEnRutaFija(sarka, rutaPts);

        var tri = sim.PonerUnidad(SimulacionMarea.Triceratops, pIni + new Vector2(-12f, 0f), -90f);
        sim.PonerEnRutaFija(tri, rutaPts);
        SincronizarVistas();
        MostrarAviso("Sarka (ref 12.4×9.33 m) y triceratops lanzados por el Dique Norte");
    }

    // ------------------------------------------------------------ Update
    void Update()
    {
        if (!midiendo) { ActualizarCamara(); ActualizarRatonYTeclas(); }

        fotograma = Mathf.Lerp(fotograma, Time.unscaledDeltaTime, 0.05f);
        if (avisoTiempo > 0f) avisoTiempo -= Time.unscaledDeltaTime;

        float dt = Time.deltaTime;
        sobra = Mathf.Min(sobra + dt, SimulacionMarea.Paso * 4f);
        var sw = System.Diagnostics.Stopwatch.StartNew();
        while (sobra >= SimulacionMarea.Paso)
        {
            sim.Avanzar();
            sobra -= SimulacionMarea.Paso;
        }
        msSim = Mathf.Lerp(msSim, (float)sw.Elapsed.TotalMilliseconds, 0.05f);

        SincronizarVistas();
        DibujarVistas(sobra / SimulacionMarea.Paso);
        if (loteBarras != null) loteBarras.Dibujar();
        ActualizarVisibilidadMarcadores();
        ActualizarPosicionCamara();
    }

    void ActualizarVisibilidadMarcadores()
    {
        foreach (var go in objetosMarcadores)
        {
            if (go == null) continue;
            if (go.name.StartsWith("Ruta_")) go.SetActive(mostrarRutas);
            else if (go.name.StartsWith("Zona_")) go.SetActive(mostrarZonas);
        }
    }

    void DibujarVistas(float entre)
    {
        visiblesEnPantalla = 0;
        var planes = GeometryUtility.CalculateFrustumPlanes(camara);
        var giroCam = camara.transform.rotation;

        for (int i = 0; i < vistas.Count; i++)
        {
            var v = vistas[i];
            var u = v.u;
            var pos = Vector2.LerpUnclamped(u.antes, u.pos, entre);
            float ang = Mathf.LerpAngle(u.miraAntes, u.mira, entre);
            float y = u.altura + (v.esCaja ? 3.165f : 0f);
            Vector3 pMundo = new Vector3(pos.x, y, pos.y);
            if (!v.esCaja && v.a != null && v.a.atras != 0f)
                pMundo -= new Vector3(SimulacionMarea.DirDesdeAngulo(ang).x, 0f, SimulacionMarea.DirDesdeAngulo(ang).y) * v.a.atras;
            v.sitio.SetPositionAndRotation(pMundo, Quaternion.Euler(0f, ang, 0f));

            if (!u.Viva)
            {
                if (v.anim != null && v.estado != Death) { v.estado = Death; v.anim.CrossFadeInFixedTime(Death, 0.08f, 0, 0f); }
                continue;
            }

            if (v.anim != null)
            {
                float ritmo = 1f;
                if (u.atacando)
                {
                    ritmo = v.a.ritmoAtaque;
                    if (v.ataques != u.ataques) { v.ataques = u.ataques; v.estado = Attack; v.anim.CrossFadeInFixedTime(Attack, 0.06f, 0, 0f); }
                }
                else
                {
                    float vel = u.vel.magnitude;
                    if (vel > (v.estado == Run ? 0.35f : 0.7f))
                    {
                        if (v.estado != Run) { v.estado = Run; v.anim.CrossFadeInFixedTime(Run, 0.12f, 0, 0f); }
                        ritmo = Mathf.Clamp(vel / v.a.correNatural, 0.45f, 2.5f);
                    }
                    else if (v.estado != Idle) { v.estado = Idle; v.anim.CrossFadeInFixedTime(Idle, 0.18f, 0, 0f); }
                }
                if (Mathf.Abs(v.anim.speed - ritmo) > 0.02f) v.anim.speed = ritmo;
            }

            bool vis = GeometryUtility.TestPlanesAABB(planes, new Bounds(pMundo + Vector3.up * 1f, Vector3.one * (u.radio * 2f + 1f)));
            if (vis) visiblesEnPantalla++;

            if (vis && (u.seleccionada || u.vida < u.ficha.vida))
            {
                float ancho = u.ficha.tribu ? 1.0f : Mathf.Clamp(u.radio * 1.4f, 1.3f, 3.8f);
                float alto = v.esCaja ? 6.8f : (v.a != null ? v.a.altoBarra : 2.3f);
                Vector3 bp = new Vector3(pos.x, u.altura + alto, pos.y) - giroCam * new Vector3(ancho * 0.5f, 0f, 0f);
                loteBarras.Poner(Matrix4x4.TRS(bp - giroCam * new Vector3(0.04f, 0f, 0f), giroCam, new Vector3(ancho + 0.08f, 0.22f, 1f)), BarraFondo);
                Color col = u.seleccionada && u.vida >= u.ficha.vida ? BarraSel : (u.ficha.tribu ? BarraTribu : BarraFiera);
                loteBarras.Poner(Matrix4x4.TRS(bp - camara.transform.forward * 0.05f, giroCam, new Vector3(ancho * Mathf.Clamp01(u.vida / u.ficha.vida), 0.14f, 1f)), col);
            }
        }

        // Proyectiles simples (cuadrados planos)
        foreach (var f in sim.flechas)
        {
            if (!f.activa) continue;
            loteBarras.Poner(Matrix4x4.TRS(f.pos, giroCam, new Vector3(0.45f, 0.45f, 0.45f)), new Color(1f, 0.85f, 0.35f));
        }

        // Barra de la Gran Hoguera
        if (sim.hogueraVida > 0f && sim.hogueraVida < sim.hogueraMaxVida)
        {
            float ancho = 6.5f;
            Vector3 bp = new Vector3(sim.hogueraPos.x, sim.hogueraAltura + 5.2f, sim.hogueraPos.y) - giroCam * new Vector3(ancho * 0.5f, 0f, 0f);
            loteBarras.Poner(Matrix4x4.TRS(bp, giroCam, new Vector3(ancho + 0.2f, 0.5f, 1f)), BarraFondo);
            loteBarras.Poner(Matrix4x4.TRS(bp - camara.transform.forward * 0.06f, giroCam, new Vector3(ancho * sim.hogueraVida / sim.hogueraMaxVida, 0.34f, 1f)), new Color(1f, 0.58f, 0.18f));
        }
    }

    // ------------------------------------------------------------ Camara RTS 45 grados
    void ActualizarCamara()
    {
        var kb = Keyboard.current;
        var ms = Mouse.current;
        float dt = Time.unscaledDeltaTime;
        Vector2 mover = Vector2.zero;
        if (kb != null)
        {
            if (kb.dKey.isPressed || kb.rightArrowKey.isPressed) mover.x += 1f;
            if (kb.aKey.isPressed || kb.leftArrowKey.isPressed) mover.x -= 1f;
            if (kb.wKey.isPressed || kb.upArrowKey.isPressed) mover.y += 1f;
            if (kb.sKey.isPressed || kb.downArrowKey.isPressed) mover.y -= 1f;
        }
        if (ms != null)
        {
            Vector2 p = ms.position.ReadValue();
            if (Application.isFocused && !arrastrando)
            {
                if (p.x <= 6f) mover.x -= 1f;
                else if (p.x >= Screen.width - 6f) mover.x += 1f;
                if (p.y <= 6f) mover.y -= 1f;
                else if (p.y >= Screen.height - 6f) mover.y += 1f;
            }
            float rueda = ms.scroll.ReadValue().y;
            if (rueda != 0f) zoom = Mathf.Clamp(zoom * (rueda > 0f ? 0.88f : 1.13f), 8f, 78f);
            if (ms.middleButton.isPressed)
            {
                var d = ms.delta.ReadValue() * (2f * zoom / Screen.height);
                mira -= new Vector3(d.x, 0f, d.y * 1.414f);
            }
        }
        if (mover.sqrMagnitude > 0.01f)
        {
            mover.Normalize();
            mira += new Vector3(mover.x, 0f, mover.y) * (zoom * 1.5f * dt);
        }
        mira.x = Mathf.Clamp(mira.x, boundsMapa.min.x, boundsMapa.max.x);
        mira.z = Mathf.Clamp(mira.z, boundsMapa.min.z, boundsMapa.max.z);
    }

    void ActualizarPosicionCamara()
    {
        camara.transform.rotation = Quaternion.Euler(45f, 0f, 0f);
        camara.orthographic = true;
        camara.orthographicSize = zoom;
        camara.transform.position = mira - camara.transform.forward * (zoom + 48f);
        camara.farClipPlane = zoom * 2f + 160f;
        if (urp != null) urp.shadowDistance = Mathf.Min(120f, zoom * 2.5f + 20f);
    }

    // ------------------------------------------------------------ Raton y teclas RTS
    bool RaycastSuelo(Vector2 screenPos, out Vector3 hitPos)
    {
        var ray = camara.ScreenPointToRay(screenPos);
        if (Physics.Raycast(ray, out var hit, 400f))
        {
            hitPos = hit.point;
            return true;
        }
        hitPos = Vector3.zero;
        return false;
    }

    void ActualizarRatonYTeclas()
    {
        var kb = Keyboard.current;
        var ms = Mouse.current;
        if (kb != null)
        {
            if (kb.fKey.wasPressedThisFrame)
                sim.CambiarFormacionSeleccionados(kb.leftShiftKey.isPressed ? -1 : 1);
            if (kb.rKey.wasPressedThisFrame)
                sim.GirarSeleccionados(kb.leftShiftKey.isPressed ? -45f : 45f);
            if (kb.tKey.wasPressedThisFrame) modoTorre = !modoTorre;
            if (kb.escapeKey.wasPressedThisFrame)
            {
                if (modoTorre) modoTorre = false;
                else foreach (var u in sim.unidades) u.seleccionada = false;
            }
        }
        if (ms == null) return;
        Vector2 mp = ms.position.ReadValue();
        // Ignorar clics dentro de la barra de botones superior
        bool sobreUI = mp.y > Screen.height - 96f;

        if (fantasmaTorre != null)
        {
            fantasmaTorre.SetActive(modoTorre && !sobreUI);
            if (modoTorre && !sobreUI && RaycastSuelo(mp, out var hp))
            {
                int est = nav.EstadoConstruible(hp.x, hp.z, 1.4f);
                fantasmaTorre.transform.position = new Vector3(hp.x, nav.AlturaMundo(hp.x, hp.z) + 2.2f, hp.z);
                Color col = est == 1 ? new Color(0.25f, 0.9f, 0.35f) : (est == 2 ? new Color(0.2f, 0.78f, 0.8f) : new Color(0.95f, 0.2f, 0.15f));
                if (matFantasma == null)
                {
                    matFantasma = CrearMatSencillo(col);
                    fantasmaTorre.GetComponent<Renderer>().sharedMaterial = matFantasma;
                }
                if (matFantasma.HasProperty("_BaseColor")) matFantasma.SetColor("_BaseColor", col);
                if (matFantasma.HasProperty("_Color")) matFantasma.SetColor("_Color", col);
            }
        }

        if (ms.leftButton.wasPressedThisFrame && !sobreUI)
        {
            if (modoTorre)
            {
                if (RaycastSuelo(mp, out var hp))
                {
                    int est = nav.EstadoConstruible(hp.x, hp.z, 1.4f);
                    if (sim.PonerTorre(new Vector2(hp.x, hp.z)))
                        MostrarAviso(est == 2 ? "Torre en arena baja (se perderá en pleamar)" : "Torre colocada");
                    else
                        MostrarAviso("No se puede construir aquí");
                }
                return;
            }
            arrastrando = true;
            inicioArrastre = finArrastre = mp;
        }
        if (arrastrando)
        {
            finArrastre = mp;
            if (ms.leftButton.wasReleasedThisFrame)
            {
                arrastrando = false;
                bool sumar = kb != null && (kb.leftShiftKey.isPressed || kb.rightShiftKey.isPressed);
                SeleccionarPorPantalla(inicioArrastre, finArrastre, sumar);
            }
        }
        if (ms.rightButton.wasPressedThisFrame && !sobreUI)
        {
            if (modoTorre) { modoTorre = false; return; }
            if (RaycastSuelo(mp, out var hp))
            {
                sim.OrdenMoverSeleccionados(new Vector2(hp.x, hp.z));
            }
        }
    }

    void SeleccionarPorPantalla(Vector2 a, Vector2 b, bool sumar)
    {
        if (!sumar) foreach (var u in sim.unidades) u.seleccionada = false;
        bool esClic = Vector2.Distance(a, b) < 8f;
        if (esClic && RaycastSuelo(a, out var hp))
        {
            Vector2 p = new Vector2(hp.x, hp.z);
            int mejorEsc = -1;
            float mejorD = 3.2f * 3.2f;
            foreach (var u in sim.unidades)
            {
                if (!u.Viva || !u.ficha.tribu) continue;
                float d2 = (u.pos - p).sqrMagnitude;
                if (d2 < mejorD) { mejorD = d2; mejorEsc = u.escuadronId; }
            }
            if (mejorEsc >= 0)
                foreach (int id in sim.escuadrones[mejorEsc].miembros)
                    if (sim.unidades[id].Viva) sim.unidades[id].seleccionada = true;
            return;
        }

        Rect rect = Rect.MinMaxRect(Mathf.Min(a.x, b.x), Mathf.Min(a.y, b.y), Mathf.Max(a.x, b.x), Mathf.Max(a.y, b.y));
        var escSel = new HashSet<int>();
        foreach (var u in sim.unidades)
        {
            if (!u.Viva || !u.ficha.tribu) continue;
            Vector3 sp = camara.WorldToScreenPoint(new Vector3(u.pos.x, u.altura + 0.9f, u.pos.y));
            if (sp.z > 0f && rect.Contains(new Vector2(sp.x, sp.y)))
                escSel.Add(u.escuadronId);
        }
        foreach (int eid in escSel)
            if (eid >= 0)
                foreach (int id in sim.escuadrones[eid].miembros)
                    if (sim.unidades[id].Viva) sim.unidades[id].seleccionada = true;
    }

    // ------------------------------------------------------------ UI minima de prueba
    void OnGUI()
    {
        if (midiendo) return;

        // Recuadro de seleccion
        if (arrastrando && Vector2.Distance(inicioArrastre, finArrastre) >= 8f)
        {
            float x = Mathf.Min(inicioArrastre.x, finArrastre.x);
            float y = Screen.height - Mathf.Max(inicioArrastre.y, finArrastre.y);
            float w = Mathf.Abs(finArrastre.x - inicioArrastre.x);
            float h = Mathf.Abs(finArrastre.y - inicioArrastre.y);
            GUI.color = new Color(0.55f, 0.78f, 0.96f, 0.2f);
            GUI.DrawTexture(new Rect(x, y, w, h), Texture2D.whiteTexture);
            GUI.color = new Color(0.55f, 0.78f, 0.96f, 0.9f);
            GUI.DrawTexture(new Rect(x, y, w, 2), Texture2D.whiteTexture);
            GUI.DrawTexture(new Rect(x, y + h - 2, w, 2), Texture2D.whiteTexture);
            GUI.DrawTexture(new Rect(x, y, 2, h), Texture2D.whiteTexture);
            GUI.DrawTexture(new Rect(x + w - 2, y, 2, h), Texture2D.whiteTexture);
            GUI.color = Color.white;
        }

        float k = Mathf.Max(1f, Screen.height / 720f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1f));
        float xBtn = 10f, yBtn = 8f;
        var st = new GUIStyle(GUI.skin.button) { fontSize = 13 };
        bool Btn(string txt, float w, bool activo = false)
        {
            GUI.backgroundColor = activo ? new Color(0.95f, 0.85f, 0.35f) : Color.white;
            bool p = GUI.Button(new Rect(xBtn, yBtn, w, 30), txt, st);
            xBtn += w + 5f;
            return p;
        }

        if (Btn("Reiniciar", 82)) EmpezarPartida();
        if (Btn("Lanzar oleada", 104)) { sim.LanzarOleada(); MostrarAviso($"Oleada {sim.oleadaActual} lanzada"); }
        if (Btn(nav.pleamar ? "Marea: Pleamar" : "Marea: Bajamar", 118, nav.pleamar))
        {
            ultimoAfectadosMarea = sim.CambiarMarea(!nav.pleamar);
            if (planoAgua != null) planoAgua.SetActive(nav.pleamar);
            MostrarAviso(nav.pleamar ? $"Pleamar activa ({ultimoAfectadosMarea} unidades empujadas a seco)" : "Bajamar activa");
        }
        if (Btn(modoTorre ? "Torre: ACTIVA" : "Torre (T)", 102, modoTorre)) modoTorre = !modoTorre;
        if (Btn("100 u.", 60)) CrearCargaUnidades(100);
        if (Btn("500 u.", 60)) CrearCargaUnidades(500);
        if (Btn("1000 u.", 66)) CrearCargaUnidades(1000);
        if (Btn("Rutas", 60, mostrarRutas)) mostrarRutas = !mostrarRutas;
        if (Btn("Zonas", 60, mostrarZonas)) mostrarZonas = !mostrarZonas;
        if (Btn("Probar Sarka", 96)) LanzarPruebaSarkaYEscuadron();
        GUI.backgroundColor = Color.white;

        var lbl = new GUIStyle(GUI.skin.label) { fontSize = 14, normal = { textColor = Color.white } };
        string formTxt = "";
        foreach (var e in sim.escuadrones)
        {
            bool alguno = false;
            foreach (int id in e.miembros) if (sim.unidades[id].seleccionada) { alguno = true; break; }
            if (alguno) { formTxt = $" · Formación: {FormacionesMarea.Nombres[(int)e.formacion]} (F/R)"; break; }
        }
        GUI.Label(new Rect(12, 42, 1100, 24),
            $"FPS: {1f / fotograma:F0}   Visibles: {visiblesEnPantalla}   Total: {sim.vivosTribu + sim.vivosEnemigos} (Tribu {sim.vivosTribu} / Enem {sim.vivosEnemigos})   Sim: {msSim:F2} ms   Hoguera: {sim.hogueraVida:F0}/{sim.hogueraMaxVida:F0}   Oleada: {sim.oleadaActual}/{sim.oleadasTotales}{formTxt}",
            lbl);

        if (avisoTiempo > 0f)
        {
            var av = new GUIStyle(GUI.skin.label) { fontSize = 15, normal = { textColor = new Color(1f, 0.92f, 0.55f) } };
            GUI.Label(new Rect(12, 66, 900, 24), avisoUI, av);
        }

        if (sim.estado != SimulacionMarea.EstadoPartida.Jugando)
        {
            var big = new GUIStyle(GUI.skin.label) { fontSize = 36, alignment = TextAnchor.MiddleCenter, normal = { textColor = sim.estado == SimulacionMarea.EstadoPartida.Victoria ? new Color(0.55f, 0.95f, 0.6f) : new Color(0.95f, 0.35f, 0.25f) } };
            GUI.Label(new Rect(0, 180, Screen.width / k, 60), sim.estado == SimulacionMarea.EstadoPartida.Victoria ? "¡VICTORIA!" : "DERROTA — La hoguera cayó", big);
        }
    }

    // ------------------------------------------------------------ Pruebas automaticas por consola
    IEnumerator ComprobarMapa(string rutaSalida)
    {
        midiendo = true;
        var sb = new StringBuilder();
        sb.AppendLine($"MAPA: {datos.nombre}, bounds Unity: {boundsMapa.min} -> {boundsMapa.max}, invertirX={datos.invertirX}, invertirZ={datos.invertirZ}");
        sb.AppendLine($"Celdas nav: {nav.ancho}x{nav.alto}, hoguera={sim.hogueraPos}, h={sim.hogueraAltura:F2}");

        // 1) Comprobar zonas construibles
        var pPenon = new Vector2(sim.hogueraPos.x + 12f, sim.hogueraPos.y);
        var pArena = new Vector2(datos.AUnity2D(new Vector2(115f, 95f)).x, datos.AUnity2D(new Vector2(115f, 95f)).y);
        var pMar = new Vector2(datos.AUnity2D(new Vector2(190f, 130f)).x, datos.AUnity2D(new Vector2(190f, 130f)).y);
        sb.AppendLine($"Construible Penon (+3m): {nav.EstadoConstruible(pPenon.x, pPenon.y)} (esperado 1)");
        sb.AppendLine($"Construible Cuenca Norte (0m): {nav.EstadoConstruible(pArena.x, pArena.y)} (esperado 2)");
        sb.AppendLine($"Construible Mar (-2m): {nav.EstadoConstruible(pMar.x, pMar.y)} (esperado 0)");

        // 2) Comprobar ruta Norte con escuadron de 5 guerreros, Triceratops y SarkaRef
        sim.Reiniciar();
        sim.sinCombate = true;
        var ptsNorte = new List<Vector2>();
        foreach (var pt in datos.rutasPrincipales[0].puntosBlender) ptsNorte.Add(datos.AUnity2D(pt));
        var pIni = ptsNorte[0];
        var sarka = sim.PonerUnidad(SimulacionMarea.SarkaRef, pIni, -90f);
        sim.PonerEnRutaFija(sarka, ptsNorte);
        var tri = sim.PonerUnidad(SimulacionMarea.Triceratops, pIni + new Vector2(-10f, 0f), -90f);
        sim.PonerEnRutaFija(tri, ptsNorte);
        var esc = sim.CrearEscuadron(SimulacionMarea.Guerrero, 5, pIni + new Vector2(-4f, 0f), FormacionesMarea.Tipo.Linea);
        esc.destino = sim.hogueraPos;
        esc.campo = nav.CalcularCampo(sim.hogueraPos, true);
        esc.enMarcha = true;

        float distSarkaMin = 1e9f, distTriMin = 1e9f, distEscMin = 1e9f;
        for (int i = 0; i < 60 * 140; i++)
        {
            sim.Avanzar();
            distSarkaMin = Mathf.Min(distSarkaMin, (sarka.pos - sim.hogueraPos).magnitude);
            distTriMin = Mathf.Min(distTriMin, (tri.pos - sim.hogueraPos).magnitude);
            distEscMin = Mathf.Min(distEscMin, (esc.guiaPos - sim.hogueraPos).magnitude);
        }
        sb.AppendLine($"Ruta Norte — Sarka pos final {sarka.pos} (dist min hoguera: {distSarkaMin:F1} m, rutaIdx {sarka.rutaIdx}/{ptsNorte.Count})");
        sb.AppendLine($"Ruta Norte — Triceratops pos final {tri.pos} (dist min hoguera: {distTriMin:F1} m, rutaIdx {tri.rutaIdx}/{ptsNorte.Count})");
        sb.AppendLine($"Ruta Norte — Escuadron pos final {esc.guiaPos} (dist min hoguera: {distEscMin:F1} m)");

        // 3) Comprobar Nido 2 en ruta Este
        var pNido2 = datos.AUnity2D(new Vector2(datos.nidos[1].posBlender.x, datos.nidos[1].posBlender.y));
        sb.AppendLine($"Nido 2 pos Unity={pNido2}, tipoNav={nav.TipoMundo(pNido2.x, pNido2.y)}, altura={nav.AlturaMundo(pNido2.x, pNido2.y):F2}");

        File.WriteAllText(rutaSalida, sb.ToString());
        yield return null;
        Application.Quit();
    }

    IEnumerator MedirRendimiento(string rutaSalida)
    {
        midiendo = true;
        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = -1;
        var sb = new StringBuilder();
        sb.AppendLine($"EQUIPO: CPU={SystemInfo.processorType} ({SystemInfo.processorCount} hilos), RAM={SystemInfo.systemMemorySize} MB, GPU={SystemInfo.graphicsDeviceName}, Resolucion={Screen.width}x{Screen.height}, Bateria={SystemInfo.batteryStatus}");
        sb.AppendLine("ANIMADAS: Si (guerrero_maza, raptor, gallimimus, triceratops con Animator y OptimizeTransformHierarchy)");

        // Encuadrar vista amplia donde se vean todas las unidades en movimiento
        mira = new Vector3(boundsMapa.center.x + 15f, 2f, boundsMapa.center.z);
        zoom = 58f;
        ActualizarPosicionCamara();

        var ms = new List<float>(1000);
        foreach (int n in new[] { 100, 500, 1000 })
        {
            CrearCargaUnidades(n);
            yield return null; yield return null;
            ms.Clear();
            int visMax = 0;
            float tFin = Time.realtimeSinceStartup + 4.0f;
            float tInicio = tFin - 3.0f;
            while (Time.realtimeSinceStartup < tFin)
            {
                yield return null;
                if (Time.realtimeSinceStartup >= tInicio)
                {
                    ms.Add(Time.unscaledDeltaTime * 1000f);
                    if (visiblesEnPantalla > visMax) visMax = visiblesEnPantalla;
                }
            }
            ms.Sort();
            float suma = 0f;
            foreach (var v in ms) suma += v;
            float media = suma / Mathf.Max(1, ms.Count);
            float fps = 1000f / Mathf.Max(0.01f, media);
            float p99 = ms[Mathf.Clamp((int)(ms.Count * 0.99f), 0, ms.Count - 1)];
            sb.AppendLine($"{n} unidades: media {media:F2} ms ({fps:F1} FPS), 1% peor {p99:F2} ms, sim {msSim:F2} ms/paso, visibles {visMax}");
        }
        File.WriteAllText(rutaSalida, sb.ToString());
        Application.Quit();
    }
}
