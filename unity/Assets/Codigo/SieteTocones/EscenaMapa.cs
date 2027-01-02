using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

// La prueba jugable en gris de un mapa. Las reglas estan en SimMapa.cs; aqui se dibuja, se manda y estan los botones de prueba.
public class EscenaMapa : MonoBehaviour
{
    public TextAsset json;
    public Transform mapa;
    public Camera camara;
    public AspectoMapa[] aspectos;                            // en el orden de Especie
    public Material lineas, trozos, planos, polvo, manchas, gris, azul, fuego, apagado;

    public SimMapa sim { get; private set; }
    public static EscenaMapa una { get; private set; }
    MapaDatos datos;
    DibujoUnidades dibujo;
    DibujoLejos lejos;
    bool cerca;
    GestorEfectos efectos;
    Lote rayas, aros;
    readonly List<int> elegidos = new List<int>();
    readonly List<GameObject> torres = new List<GameObject>(), llamas = new List<GameObject>();
    readonly List<Rect> paneles = new List<Rect>();
    readonly List<(Vector3 sitio, float hasta, Color color)> avisos = new List<(Vector3, float, Color)>();
    readonly Dictionary<string, GameObject> ambar = new Dictionary<string, GameObject>();
    Vector3 mira;
    float zoom = 32f, sobra, fotograma = 1f / 60f, msReglas, mensajeHasta, sombraAntes, k = 1f;
    bool verRutas, verZonas, colocando, parada, midiendo, arrastrando, panel = true;
    int velocidad = 1, visibles, enemigos = 1;
    uint semilla = 1;
    Vector2 desdeRaton;
    string mensaje = "";
    UniversalRenderPipelineAsset urp;

    static readonly Color Azul = new Color(0.05f, 0.25f, 0.85f), Rojo = new Color(0.8f, 0.05f, 0.02f), Claro = new Color(0.9f, 0.82f, 0.6f), Verde = new Color(0.45f, 0.6f, 0.1f), Fondo = new Color(0.02f, 0.018f, 0.015f, 0.85f);

    void Awake()
    {
        una = this;
        datos = new MapaDatos(json.text, mapa);
        dibujo = new DibujoUnidades(aspectos, transform);
        lejos = new DibujoLejos(aspectos);
        efectos = new GestorEfectos(camara, trozos, planos, polvo, manchas);
        rayas = new Lote(MallasEfectos.Cuadro(), lineas);
        aros = new Lote(Aro(), lineas);
        foreach (Transform o in mapa.GetComponentsInChildren<Transform>(true)) if (o.name.StartsWith("Recurso_ambar")) ambar[o.name] = o.gameObject;
        foreach (var b in datos.json.bases)
        {
            var c = new GameObject("Fuego_" + b.id, typeof(MeshFilter), typeof(MeshRenderer));
            c.GetComponent<MeshFilter>().sharedMesh = Cono();
            c.transform.SetParent(transform);
            c.transform.position = b.posicion + Vector3.up;
            llamas.Add(c);
        }
        Reiniciar();
    }

    void OnEnable() { urp = (UniversalRenderPipelineAsset)GraphicsSettings.currentRenderPipeline; sombraAntes = urp.shadowDistance; }
    void OnDisable() { urp.shadowDistance = sombraAntes; }
    void OnDestroy() { sim?.Dispose(); datos?.Dispose(); }

    void Start()
    {
        var args = System.Environment.GetCommandLineArgs();
        int i = System.Array.IndexOf(args, "-medir");
        if (i >= 0) StartCoroutine(Medir(args[i + 1]));
    }

    public void Reiniciar()
    {
        sim?.Dispose();
        sim = new SimMapa(datos, semilla++);
        dibujo.Limpiar(); lejos.Limpiar(); efectos.Limpiar(); elegidos.Clear();
        colocando = parada = false; sobra = 0f;
        mira = Vector3.zero; zoom = 89f;
    }

    public void Elegir(int b)
    {
        sim.enemigos = enemigos;
        sim.Empezar(b);
        mira = datos.json.bases[b].posicion; zoom = 32f;
    }

    // ------------------------------------------------------------ cada fotograma
    void Update()
    {
        if (!midiendo) Mandos();
        float dt = parada ? 0f : Mathf.Min(Time.deltaTime, 0.1f) * velocidad;
        sobra = Mathf.Min(sobra + dt, SimMapa.Paso * 5f * velocidad);
        var reloj = System.Diagnostics.Stopwatch.StartNew();
        int pasos = 0;
        while (sobra >= SimMapa.Paso)
        {
            pasos++;
            sim.Avanzar();
            sobra -= SimMapa.Paso;
            foreach (var s in sim.sucesos) Contar(s);
        }
        if (pasos > 0) msReglas = Mathf.Lerp(msReglas, (float)reloj.Elapsed.TotalMilliseconds / pasos, 0.05f);
        fotograma = Mathf.Lerp(fotograma, Time.unscaledDeltaTime, 0.05f);
        float entre = sobra / SimMapa.Paso;
        Camara();
        // De cerca, los modelos del juego; de lejos, los ligeros
        bool antes = cerca;
        cerca = zoom < (cerca ? 15f : 13f);
        if (antes && !cerca) dibujo.Limpiar();
        if (cerca) dibujo.Dibujar(sim, entre, dt, camara); else lejos.Dibujar(sim, entre, dt, camara, zoom > 45f);
        Encima(entre);
        efectos.Dibujar(dt);
    }

    void Camara()
    {
        float medioAncho = zoom * camara.aspect, medioAlto = zoom * 1.4142f;
        float x = Mathf.Max(0f, datos.t.ancho / 2f - medioAncho), z = Mathf.Max(0f, datos.t.alto / 2f - medioAlto);
        mira = new Vector3(Mathf.Clamp(mira.x, -x, x), 0f, Mathf.Clamp(mira.z, -z, z));
        camara.transform.rotation = Quaternion.Euler(45f, 0f, 0f);
        camara.orthographicSize = zoom;
        camara.transform.position = mira - camara.transform.forward * (zoom + 30f);
        camara.farClipPlane = zoom * 2f + 60f;
        urp.shadowDistance = zoom * 2f + 40f;
    }

    void Contar(SimMapa.Suceso s)
    {
        var a = sim.u[s.aQuien];
        var hacia = new Vector3(s.hacia.x, 0f, s.hacia.y);
        var sitio = new Vector3(a.pos.x, a.alto + 1f, a.pos.y);
        if (s.muerte) { efectos.Muerte(sitio, hacia); return; }
        var q = sim.u[s.quien];
        if (q.especie == Especie.Lancero) return;             // su impacto no tiene ficha todavia
        if (q.tribu) efectos.GolpeMaza(sitio - hacia * a.radio * 0.6f, hacia); else efectos.GolpeMordisco(sitio - hacia * 0.3f, hacia);
        efectos.Herida(sitio, hacia);
    }

    // ------------------------------------------------------------ lo que se dibuja encima del mapa
    Vector3 EnSuelo(float2 p, float sube = 0.12f) => new Vector3(p.x, datos.t.Altura(math.clamp(p, new float2(-143.9f, -125.9f), new float2(143.9f, 125.9f))) + sube, p.y);

    void Raya(Vector3 a, Vector3 b, float ancho, Color c)
    {
        var d = b - a;
        float l = d.magnitude;
        if (l < 0.01f) return;
        rayas.Poner(Matrix4x4.TRS(a, Quaternion.LookRotation(Vector3.Cross(d, Vector3.Cross(Vector3.up, d)).normalized * -1f, Vector3.Cross(Vector3.up, d).normalized), new Vector3(l, ancho, 1f)), c);
    }
    void Poligono(IList<Vector3> p, bool cerrar, float ancho, Color c, float cada = 2f)
    {
        for (int i = 0; i + (cerrar ? 0 : 1) < p.Count; i++)
        {
            float2 a = MapaDatos.XZ(p[i]), b = MapaDatos.XZ(p[(i + 1) % p.Count]);
            int n = Mathf.Max(1, Mathf.CeilToInt(math.distance(a, b) / cada));
            for (int j = 0; j < n; j++) Raya(EnSuelo(math.lerp(a, b, j / (float)n), 0.25f), EnSuelo(math.lerp(a, b, (j + 1f) / n), 0.25f), ancho, c);
        }
    }
    void Circulo(float2 p, float radio, Color c) => aros.Poner(Matrix4x4.TRS(EnSuelo(p, 0.15f), Quaternion.identity, new Vector3(radio, 1f, radio)), c);

    void Encima(float entre)
    {
        var giro = camara.transform.rotation;
        void Barra(Vector3 p, float ancho, float parte, Color c, float alto = 0.16f)
        {
            p -= giro * new Vector3(ancho / 2f, 0f, 0f);
            rayas.Poner(Matrix4x4.TRS(p, giro, new Vector3(ancho, alto + 0.08f, 1f)), Fondo);
            rayas.Poner(Matrix4x4.TRS(p - camara.transform.forward * 0.05f, giro, new Vector3(ancho * Mathf.Clamp01(parte), alto, 1f)), c);
        }
        visibles = 0;
        for (int i = 0; i < sim.cuantas; i++)
        {
            var u = sim.u[i];
            if (!u.Esta) continue;
            var p2 = math.lerp(u.antes, u.pos, entre);
            var p = new Vector3(p2.x, u.alto, p2.y);
            var v = camara.WorldToViewportPoint(p);
            if (v.x < 0f || v.x > 1f || v.y < 0f || v.y > 1f) continue;
            visibles++;
            if (u.escuadron >= 0 && elegidos.Contains(u.escuadron)) Circulo(p2, 0.75f, Azul);
            if (u.vida < u.vidaMax) Barra(p + Vector3.up * (aspectos[(int)u.especie].altoBarra * aspectos[(int)u.especie].escala), u.tribu ? 0.9f : u.radio * 1.1f, u.vida / u.vidaMax, u.tribu ? Azul : Rojo);
        }
        for (int i = avisos.Count - 1; i >= 0; i--)
        {
            if (Time.time > avisos[i].hasta) { avisos.RemoveAt(i); continue; }
            Circulo(MapaDatos.XZ(avisos[i].sitio), 1.4f, avisos[i].color);
        }
        foreach (var q in sim.proyectiles)
        {
            // Un palo gris: el disparo definitivo necesita su ficha
            float t = Mathf.Clamp01(q.va / q.dura);
            Vector3 a = new Vector3(q.de.x, q.altoDe, q.de.y), b = new Vector3(q.a.x, q.altoA, q.a.y), m = Vector3.Lerp(a, b, t);
            Raya(m, m + (b - a).normalized * 1.1f, 0.14f, Claro);
        }
        for (int i = 0; i < torres.Count || i < sim.torres.Count; i++)
        {
            if (i == torres.Count) torres.Add(NuevaTorre());
            bool hay = i < sim.torres.Count && sim.torres[i].vida > 0f;
            torres[i].SetActive(hay);
            if (!hay) continue;
            torres[i].transform.position = EnSuelo(sim.torres[i].pos, 0f);
            if (sim.torres[i].vida < 300f) Barra(torres[i].transform.position + Vector3.up * 5f, 2.4f, sim.torres[i].vida / 300f, Azul);
        }
        for (int b = 0; b < sim.tocones.Length; b++)
        {
            var t = sim.tocones[b];
            var j = datos.json.bases[b];
            bool arde = b == sim.hogar && sim.fase != SimMapa.Fase.Elegir;
            llamas[b].SetActive(arde || t.prendido || t.gastado);
            llamas[b].transform.localScale = arde ? new Vector3(2f, 1.5f + 3f * sim.vidaHoguera / 1800f, 2f) : t.gastado ? new Vector3(1.6f, 0.5f, 1.6f) : new Vector3(0.9f, 1.3f, 0.9f);
            llamas[b].GetComponent<MeshRenderer>().sharedMaterial = t.gastado || arde && sim.fase == SimMapa.Fase.Combate && !sim.hayBrasa ? apagado : fuego;
            for (int c = 1; c <= j.cargas_ambar; c++) if (ambar.TryGetValue($"Recurso_ambar_{j.id}_{c}", out var o)) o.SetActive(c <= t.cargas);
            var encima = j.posicion + Vector3.up * 7f;
            if (arde && sim.fase != SimMapa.Fase.Carga) Barra(encima, 7f, sim.vidaHoguera / 1800f, Azul, 0.5f);
            else if (!t.prendido && t.prendiendo > 0f) Barra(encima, 6f, t.prendiendo / SimMapa.Prendido, new Color(1f, 0.58f, 0.18f), 0.5f);
            if (sim.fase == SimMapa.Fase.Combate && !t.prendido && !t.gastado && sim.prendidoEnOleada < 0) Circulo(SitioBase(b), SimMapa.Ancho, Claro);
            if (sim.PuedeMudarse(b)) Circulo(SitioBase(b), 6f, Claro);
        }
        if (verZonas || colocando) foreach (var z in datos.json.zonas_construibles) Poligono(z.contorno, true, 0.5f, Verde);
        if (sim.hogar >= 0 && sim.fase != SimMapa.Fase.Elegir)
            foreach (var r in datos.json.rutas_enemigas)
            {
                if (r.@base != datos.json.bases[sim.hogar].id) continue;
                bool viene = sim.fase == SimMapa.Fase.Preparacion && sim.entradasOleada.Contains(datos.entradas[r.entrada]);
                if (viene || verRutas) Poligono(r.raptor.puntos, false, viene ? 1f : 0.5f, viene ? Rojo : new Color(0.45f, 0.2f, 0.1f));
            }
        if (colocando && Suelo(Mouse.current.position.ReadValue(), out var s))
        {
            string no = datos.PorQueNo(s, SimMapa.RadioTorre);
            Circulo(s, SimMapa.RadioTorre, no == null ? Azul : Rojo);
            if (no == null) Circulo(s, 14f, Azul);
        }
        rayas.Dibujar(); aros.Dibujar();
    }

    float2 SitioBase(int b) => MapaDatos.XZ(datos.json.bases[b].posicion);

    GameObject NuevaTorre()
    {
        var t = new GameObject("Torre");
        t.transform.SetParent(transform);
        void Pieza(PrimitiveType que, Vector3 p, Vector3 e, Material m)
        {
            var o = GameObject.CreatePrimitive(que);
            Destroy(o.GetComponent<Collider>());
            o.transform.SetParent(t.transform, false); o.transform.localPosition = p; o.transform.localScale = e;
            o.GetComponent<Renderer>().sharedMaterial = m;
        }
        Pieza(PrimitiveType.Cylinder, new Vector3(0f, 1.9f, 0f), new Vector3(1.6f, 1.9f, 1.6f), gris);
        Pieza(PrimitiveType.Cylinder, new Vector3(0f, 4f, 0f), new Vector3(2.33f, 0.25f, 2.33f), azul);
        return t;
    }

    static Mesh Aro()
    {
        var v = new List<Vector3>(); var n = new List<Vector3>(); var t = new List<int>();
        for (int i = 0; i <= 40; i++)
        {
            float a = i * Mathf.PI * 2f / 40f;
            var d = new Vector3(Mathf.Cos(a), 0f, Mathf.Sin(a));
            v.Add(d); v.Add(d * 0.88f); n.Add(Vector3.up); n.Add(Vector3.up);
            if (i > 0) t.AddRange(new[] { 2 * i - 2, 2 * i - 1, 2 * i, 2 * i, 2 * i - 1, 2 * i + 1 });
        }
        var m = new Mesh { name = "aro" }; m.SetVertices(v); m.SetNormals(n); m.SetTriangles(t, 0); return m;
    }
    static Mesh Cono()
    {
        var v = new List<Vector3>(); var t = new List<int>();
        for (int i = 0; i < 8; i++)
        {
            float a = i * Mathf.PI / 4f, b = a + Mathf.PI / 4f;
            v.Add(new Vector3(Mathf.Cos(b), 0f, Mathf.Sin(b))); v.Add(new Vector3(Mathf.Cos(a), 0f, Mathf.Sin(a))); v.Add(Vector3.up);
            t.Add(3 * i); t.Add(3 * i + 1); t.Add(3 * i + 2);
        }
        var m = new Mesh { name = "cono" }; m.SetVertices(v); m.SetTriangles(t, 0); m.RecalculateNormals();
        return m;
    }

    // ------------------------------------------------------------ mandos
    bool Suelo(Vector2 raton, out float2 p)
    {
        var r = camara.ScreenPointToRay(raton);
        for (float y = 9f; y > -0.5f; y -= 0.1f)
        {
            var q = r.GetPoint((y - r.origin.y) / r.direction.y);
            if (Mathf.Abs(q.x) > datos.t.ancho / 2f || Mathf.Abs(q.z) > datos.t.alto / 2f) continue;
            p = new float2(q.x, q.z);
            if (datos.t.Altura(p) >= y) return true;
        }
        p = default;
        return false;
    }

    void Mandos()
    {
        var t = Keyboard.current; var r = Mouse.current;
        if (t == null || r == null) return;
        var raton = r.position.ReadValue();
        bool dentro = raton.x >= 0 && raton.y >= 0 && raton.x <= Screen.width && raton.y <= Screen.height;
        float x = (t.dKey.isPressed || t.rightArrowKey.isPressed ? 1 : 0) - (t.aKey.isPressed || t.leftArrowKey.isPressed ? 1 : 0);
        float z = (t.wKey.isPressed || t.upArrowKey.isPressed ? 1 : 0) - (t.sKey.isPressed || t.downArrowKey.isPressed ? 1 : 0);
        if (dentro && Application.isFocused && !arrastrando)
        {
            if (raton.x < 4) x = -1; else if (raton.x > Screen.width - 5) x = 1;
            if (raton.y < 4) z = -1; else if (raton.y > Screen.height - 5) z = 1;
        }
        mira += new Vector3(x, 0f, z * 1.2f) * (zoom * 1.6f * Time.unscaledDeltaTime);
        float rueda = r.scroll.ReadValue().y;
        if (rueda != 0f && dentro)
        {
            Suelo(raton, out var antes);
            zoom = Mathf.Clamp(zoom * (rueda > 0f ? 0.88f : 1.13f), 6f, 89f);
            Camara();
            if (rueda > 0f && Suelo(raton, out var luego)) mira += new Vector3(antes.x - luego.x, 0f, antes.y - luego.y);
        }
        if (r.middleButton.isPressed) { var d = r.delta.ReadValue() * (2f * zoom / Screen.height); mira -= new Vector3(d.x, 0f, d.y * 1.414f); }
        if (t.pKey.wasPressedThisFrame || t.spaceKey.wasPressedThisFrame) parada = !parada;
        if (t.f1Key.wasPressedThisFrame) panel = !panel;
        if (t.tKey.wasPressedThisFrame) colocando = !colocando;
        if (t.enterKey.wasPressedThisFrame) sim.LanzarOleada();
        if (t.escapeKey.wasPressedThisFrame) { if (colocando) colocando = false; else elegidos.Clear(); }
        if (t.xKey.wasPressedThisFrame && Suelo(raton, out var quita)) sim.QuitarTorre(quita);
        bool mayus = t.leftShiftKey.isPressed || t.rightShiftKey.isPressed;
        var numeros = new[] { t.digit1Key, t.digit2Key, t.digit3Key, t.digit4Key, t.digit5Key, t.digit6Key, t.digit7Key, t.digit8Key };
        for (int i = 0; i < 8; i++) if (numeros[i].wasPressedThisFrame && sim.fase != SimMapa.Fase.Carga) Marcar(i, mayus);

        var gui = new Vector2(raton.x, Screen.height - raton.y) / k;
        bool encima = panel && paneles.Exists(q => q.Contains(gui));
        if (sim.fase == SimMapa.Fase.Elegir)
        {
            if (r.leftButton.wasPressedThisFrame && !encima && Suelo(raton, out var b))
                for (int i = 0; i < datos.json.bases.Length; i++) if (datos.json.bases[i].primer_hogar && math.distance(SitioBase(i), b) < 30f) { Elegir(i); return; }
            return;
        }
        if (r.leftButton.wasPressedThisFrame && !encima)
        {
            if (colocando)
            {
                if (Suelo(raton, out var p))
                {
                    string no = sim.PonerTorre(p);
                    if (no != null) Decir(no); else if (!mayus || sim.torresLibres == 0) colocando = false;
                }
            }
            else { arrastrando = true; desdeRaton = raton; }
        }
        if (arrastrando && r.leftButton.wasReleasedThisFrame) { arrastrando = false; Recuadro(desdeRaton, raton, mayus); }
        if (r.rightButton.wasPressedThisFrame && !encima)
        {
            if (colocando) colocando = false;
            else if (elegidos.Count > 0 && Suelo(raton, out var p))
            {
                bool ataca = t.leftCtrlKey.isPressed || t.rightCtrlKey.isPressed;
                for (int i = 0; i < sim.cuantas; i++) if (!sim.u[i].tribu && sim.u[i].Esta && math.distance(sim.u[i].pos, p) < sim.u[i].radio + 0.8f) ataca = true;
                sim.Mandar(elegidos, p, ataca);
                avisos.Add((new Vector3(p.x, 0f, p.y), Time.time + 0.5f, ataca ? Rojo : Claro));
            }
        }
    }

    void Marcar(int e, bool sumar)
    {
        if (!sumar) { if (elegidos.Count == 1 && elegidos[0] == e) { var c = sim.Centro(e); mira = new Vector3(c.x, 0f, c.y); } elegidos.Clear(); }
        if (!elegidos.Remove(e) && e < sim.escuadrones) elegidos.Add(e);
    }

    void Recuadro(Vector2 a, Vector2 b, bool sumar)
    {
        var nuevos = new List<int>();
        var caja = Rect.MinMaxRect(Mathf.Min(a.x, b.x), Mathf.Min(a.y, b.y), Mathf.Max(a.x, b.x), Mathf.Max(a.y, b.y));
        bool clic = caja.width < 6f && caja.height < 6f;
        float cerca = Screen.height / (2f * zoom) * 1.6f;     // 1,6 m alrededor
        for (int i = 0; i < sim.cuantas; i++)
        {
            var u = sim.u[i];
            if (!u.tribu || !u.viva) continue;
            Vector2 p = camara.WorldToScreenPoint(new Vector3(u.pos.x, u.alto + 0.9f, u.pos.y));
            if (clic) { float d = (p - a).magnitude; if (d < cerca) { cerca = d; nuevos.Clear(); nuevos.Add(u.escuadron); } }
            else if (caja.Contains(p) && !nuevos.Contains(u.escuadron)) nuevos.Add(u.escuadron);
        }
        if (!sumar) elegidos.Clear();
        foreach (int e in nuevos) if (!elegidos.Contains(e)) elegidos.Add(e); else if (sumar && clic) elegidos.Remove(e);
    }

    void Decir(string que) { mensaje = que; mensajeHasta = Time.unscaledTime + 2.5f; }

    // ------------------------------------------------------------ botones de prueba
    void OnGUI()
    {
        k = Mathf.Max(0.75f, Screen.height / 900f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1f));
        float ancho = Screen.width / k, alto = Screen.height / k;
        var texto = new GUIStyle(GUI.skin.label) { fontSize = 16, wordWrap = true, richText = true };
        var boton = new GUIStyle(GUI.skin.button) { fontSize = 15 };
        if (Event.current.type == EventType.Layout) paneles.Clear();
        void Caja(Rect r) { GUI.Box(r, GUIContent.none); if (Event.current.type == EventType.Layout) paneles.Add(r); }
        bool B(Rect r, string s, bool puesto = false) { GUI.backgroundColor = puesto ? Color.yellow : Color.white; bool p = GUI.Button(r, s, boton); GUI.backgroundColor = Color.white; return p; }
        if (arrastrando)
        {
            var raton = Mouse.current.position.ReadValue();
            var c = Rect.MinMaxRect(Mathf.Min(raton.x, desdeRaton.x) / k, (Screen.height - Mathf.Max(raton.y, desdeRaton.y)) / k, Mathf.Max(raton.x, desdeRaton.x) / k, (Screen.height - Mathf.Min(raton.y, desdeRaton.y)) / k);
            if (c.width > 4f || c.height > 4f) GUI.Box(c, GUIContent.none);
        }
        if (!panel) return;
        // Arriba a la derecha: fluidez
        Caja(new Rect(ancho - 250, 8, 242, 92));
        GUI.Label(new Rect(ancho - 240, 12, 230, 86), $"<b>{1f / fotograma:F0} FPS</b>   ({fotograma * 1000f:F1} ms)\nUnidades: {sim.vivosTribu + sim.vivosFieras}\nEn pantalla: {visibles}\nReglas: {msReglas:F1} ms por paso", texto);
        // Derecha: botones de prueba
        float x = ancho - 190f, y = 108f;
        Caja(new Rect(x - 8, y - 4, 190, midiendo ? 0 : 336));
        if (midiendo) return;
        bool Fila(string s, bool puesto = false) { bool p = B(new Rect(x, y, 174, 30), s, puesto); y += 33; return p; }
        if (Fila("Reiniciar")) { Reiniciar(); return; }
        if (Fila(parada ? "Seguir (Espacio)" : "Parar (Espacio)", parada)) parada = !parada;
        if (Fila($"Velocidad ×{velocidad}", velocidad > 1)) velocidad = velocidad == 4 ? 1 : velocidad * 2;
        if (Fila("Mostrar rutas", verRutas)) verRutas = !verRutas;
        if (Fila("Mostrar zonas", verZonas)) verZonas = !verZonas;
        if (Fila("Crear 100")) Carga(100);
        if (Fila("Crear 500")) Carga(500);
        if (Fila("Crear 1000")) Carga(1000);
        if (Fila("Soltar gigante") && sim.hogar >= 0 && sim.fase != SimMapa.Fase.Elegir) SoltarGigante();
        if (Fila("Ver todo el mapa")) { zoom = 89f; mira = Vector3.zero; }
        // Izquierda: la partida
        string hogar = sim.hogar >= 0 ? datos.json.bases[sim.hogar].nombre : "";
        float h = sim.fase == SimMapa.Fase.Elegir ? 186f : 150f;
        if (sim.fase == SimMapa.Fase.Preparacion) for (int b = 0; b < sim.tocones.Length; b++) if (sim.PuedeMudarse(b)) h += 36f;
        Caja(new Rect(8, 8, 330, h));
        var aqui = new Rect(18, 12, 312, 90);
        switch (sim.fase)
        {
            case SimMapa.Fase.Elegir:
                GUI.Label(aqui, "<b>Elige dónde encender el primer fuego</b>", texto);
                float by = 44f;
                for (int b = 0; b < datos.json.bases.Length; b++)
                    if (datos.json.bases[b].primer_hogar) { if (B(new Rect(18, by, 300, 32), $"{datos.json.bases[b].nombre}  ·  ámbar: {datos.json.bases[b].cargas_ambar}")) { Elegir(b); return; } by += 35; }
                GUI.Label(new Rect(18, by + 4, 90, 26), "Enemigos:", texto);
                for (int m = 1; m <= 3; m++) if (B(new Rect(52 + m * 54, by + 2, 50, 30), "×" + m, enemigos == m)) enemigos = m;
                break;
            case SimMapa.Fase.Preparacion:
            {
                int am = sim.tocones[sim.hogar].cargas;
                GUI.Label(aqui, $"<b>Oleada {sim.oleada + 1} de {SimMapa.Oleadas}</b>  ·  preparación\nHogar: {hogar}  ·  ámbar: {am}{(am == 0 ? "  <b>(sin ámbar)</b>" : "")}\nHoguera: {sim.vidaHoguera:F0} de {sim.vidaMaxHoguera:F0}  · Torres libres: {sim.torresLibres}", texto);
                if (B(new Rect(18, 82, 180, 32), "Lanzar oleada (Intro)")) sim.LanzarOleada();
                if (B(new Rect(204, 82, 124, 32), "Torre (T)", colocando)) colocando = !colocando;
                float my = 120f;
                for (int b = 0; b < sim.tocones.Length; b++)
                    if (sim.PuedeMudarse(b)) { if (B(new Rect(18, my, 310, 32), $"Mudar la hoguera a {datos.json.bases[b].nombre}  ·  ámbar: {sim.tocones[b].cargas}")) { sim.Mudar(b); mira = datos.json.bases[b].posicion; } my += 36; }
                break;
            }
            case SimMapa.Fase.Combate:
                GUI.Label(aqui, $"<b>Oleada {sim.oleada + 1} de {SimMapa.Oleadas}</b>  ·  {sim.vivosFieras} enemigos\nHogar: {hogar}{(sim.hayBrasa ? "" : "  ·  <b>sin ámbar: no dispara</b>")}\nHoguera: {sim.vidaHoguera:F0} de {sim.vidaMaxHoguera:F0}  · Torres libres: {sim.torresLibres}", texto);
                if (B(new Rect(204, 82, 124, 32), "Torre (T)", colocando)) colocando = !colocando;
                if (sim.prendidoEnOleada >= 0) GUI.Label(new Rect(18, 118, 312, 30), $"{datos.json.bases[sim.prendidoEnOleada].nombre} prendido: podrás mudarte", texto);
                break;
            case SimMapa.Fase.Carga: GUI.Label(aqui, "<b>Prueba de fluidez</b>\nTodos andan sin parar y nadie pelea.\n«Reiniciar» vuelve a la partida.", texto); break;
            default: GUI.Label(aqui, "Pulsa «Reiniciar» para otra partida.", texto); break;
        }
        // Abajo: escuadrones
        if (sim.fase != SimMapa.Fase.Carga && sim.escuadrones > 0)
        {
            float w = 84f, x0 = (ancho - w * sim.escuadrones) / 2f;
            Caja(new Rect(x0 - 4, alto - 78, w * sim.escuadrones + 8, 48));
            for (int e = 0; e < sim.escuadrones; e++)
                if (B(new Rect(x0 + e * w, alto - 74, w - 4, 40), $"{e + 1}  {(sim.esc[e].lanceros ? "Lanza" : "Maza")}\n{sim.esc[e].vivos}/{sim.esc[e].cuantos}", elegidos.Contains(e))) Marcar(e, Keyboard.current.shiftKey.isPressed);
        }
        var medio = new GUIStyle(texto) { alignment = TextAnchor.MiddleCenter, wordWrap = false };
        GUI.Label(new Rect(0, alto - 28, ancho, 24), "Clic o recuadro: elegir  ·  Clic derecho: mover  ·  Ctrl + clic derecho: avanzar atacando  ·  T: torre  ·  X: quitar torre  ·  WASD y rueda: cámara  ·  F1: esconder", medio);
        if (Time.unscaledTime < mensajeHasta) { medio.fontSize = 22; GUI.Label(new Rect(0, alto - 130, ancho, 32), mensaje, medio); }
        medio.fontSize = 44;
        if (sim.fase == SimMapa.Fase.Victoria) GUI.Label(new Rect(0, alto / 2 - 60, ancho, 60), "La tribu resiste: has ganado", medio);
        if (sim.fase == SimMapa.Fase.Derrota) GUI.Label(new Rect(0, alto / 2 - 60, ancho, 60), "La hoguera se ha apagado: has perdido", medio);
    }

    void Carga(int n) { dibujo.Limpiar(); lejos.Limpiar(); elegidos.Clear(); colocando = false; sim.EmpezarCarga(n); zoom = 89f; mira = Vector3.zero; }
    void SoltarGigante()
    {
        var v = datos.json.bases[sim.hogar].entradas_validas;
        sim.Soltar(Especie.Gigante, datos.entradas[v[UnityEngine.Random.Range(0, v.Length)]], 0f, 0f);
    }

    // ------------------------------------------------------------ medir la fluidez: juego.exe -medir resultado.txt
    IEnumerator Medir(string ruta)
    {
        midiendo = Application.runInBackground = true;
        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = -1;
        var todo = new StringBuilder($"{SystemInfo.processorType}, {SystemInfo.graphicsDeviceName}, {Screen.width}x{Screen.height}, bateria: {SystemInfo.batteryStatus} {SystemInfo.batteryLevel:P0}\n");
        var ms = new List<float>(20000);
        for (int vuelta = 0; vuelta < 2; vuelta++)      // dos vueltas, por si algo de fondo estorba en una
            foreach (int n in new[] { 100, 500, 1000 })
                foreach (float z in new[] { 89f, 32f, 12f })
                {
                    Carga(n); zoom = z; mira = datos.json.bases[6].posicion;
                    for (float fin = Time.realtimeSinceStartup + 1f; Time.realtimeSinceStartup < fin;) yield return null;
                    ms.Clear(); float vistas = 0f, reglas = 0f;
                    for (float fin = Time.realtimeSinceStartup + 2.5f; Time.realtimeSinceStartup < fin;) { yield return null; ms.Add(Time.unscaledDeltaTime * 1000f); vistas += visibles; reglas += msReglas; }
                    int c = ms.Count; float suma = 0f; foreach (var m in ms) suma += m;
                    ms.Sort();
                    todo.AppendLine($"{sim.vivosTribu + sim.vivosFieras} unidades, {(z > 50f ? "mapa entero" : z > 20f ? "zoom normal" : "de cerca")}, {vistas / c:F0} en pantalla: {1000f * c / suma:F0} FPS de media ({suma / c:F2} ms), 1 % peor {1000f / ms[(int)(c * 0.99f)]:F0} FPS, reglas {reglas / c:F2} ms");
                }
        File.WriteAllText(ruta, todo.ToString());
        Application.Quit();
    }
}
