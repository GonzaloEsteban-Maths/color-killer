using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

// Primera escena de combate: guerreros de maza contra velocirraptores, sin ordenes ni poblado.
// Las reglas estan en Pelea.cs y los efectos en GestorEfectos.cs. Aqui se dibuja, se mueve la camara y estan los botones de prueba.
public class EscenaCombate : MonoBehaviour
{
    [System.Serializable]
    public class Aspecto
    {
        public GameObject prefab;
        public Material[] materiales;   // los de combate: saben destellar y deshacerse
        public float correNatural;      // metros por segundo a los que Run no patina
        public float ritmoAtaque = 1f;  // para que el golpe del gesto caiga a los 0,30 s
        public float caeA;              // segundos desde que muere hasta que el cuerpo toca el suelo
        public float muerteDura = 1.2f;
        public float atras;             // metros que se dibuja por detras de su centro de choque
        public float altoBarra;
    }

    public Aspecto guerrero, raptor;
    public Camera camara;
    public Material trozos, planos, polvo, manchas, barras;

    static readonly (string texto, int tribu, int fieras)[] Tamanos = { ("10 vs 15", 10, 15), ("40 vs 60", 40, 60), ("200 vs 300", 200, 300) };
    static readonly int Idle = Animator.StringToHash("Idle"), Run = Animator.StringToHash("Run"), Attack = Animator.StringToHash("Attack"), Death = Animator.StringToHash("Death");
    static readonly Color BarraTribu = new Color(0.04f, 0.17f, 0.55f), BarraFiera = new Color(0.42f, 0.03f, 0.015f), BarraFondo = new Color(0.02f, 0.018f, 0.015f, 0.85f);

    class Vista
    {
        public Pelea.Unidad u;
        public Aspecto a;
        public GameObject objeto;
        public Transform sitio;
        public Animator anim;
        public SkinnedMeshRenderer piel;
        public int estado, ataques;
        public float congelada, destello, proximoDestello, empujon, fuerza, muerta = -1f, deshace;
        public Vector2 empujonHacia;
        public bool cayo;
        public uint valor;
    }

    public Pelea pelea { get; private set; }
    GestorEfectos efectos;
    Lote barrasVida;
    readonly List<Vista> vistas = new List<Vista>();
    readonly Dictionary<GameObject, Queue<Vista>> guardadas = new Dictionary<GameObject, Queue<Vista>>();
    readonly Queue<Vista> cuerpos = new Queue<Vista>();
    int tamano, destellos = 2;          // destellos: 2 normales, 1 reducidos, 0 no
    float sobra, msReglas, fotograma = 1f / 60f;
    bool panel = true, lenta, parada, midiendo, calidadFija;
    uint semilla = 1;
    Vector3 mira = new Vector3(0f, 0f, 1f);
    float zoom = 8f, sombraAntes;
    UniversalRenderPipelineAsset urp;

    void Start()
    {
        efectos = new GestorEfectos(camara, trozos, planos, polvo, manchas);
        barrasVida = new Lote(MallasEfectos.Cuadro(), barras);
        Empezar(Tamanos[tamano].tribu, Tamanos[tamano].fieras, 30f);
        var args = System.Environment.GetCommandLineArgs();
        int i = System.Array.IndexOf(args, "-medir");
        if (i >= 0) StartCoroutine(Medir(args[i + 1]));
    }

    void OnEnable() { urp = (UniversalRenderPipelineAsset)GraphicsSettings.currentRenderPipeline; sombraAntes = urp.shadowDistance; }
    void OnDisable() { Time.timeScale = 1f; urp.shadowDistance = sombraAntes; }

    // ------------------------------------------------------------ montar la pelea
    public void Empezar(int tribu, int fieras, float lejos)
    {
        foreach (var v in vistas) { v.objeto.SetActive(false); Guardadas(v.a).Enqueue(v); }
        vistas.Clear(); cuerpos.Clear(); efectos.Limpiar();
        sobra = 0f;
        pelea = new Pelea(semilla);
        int ancho = Mathf.Max(5, Mathf.CeilToInt(Mathf.Sqrt(tribu * 2.5f)));
        for (int i = 0; i < tribu; i++)
            Vestir(pelea.Poner(Pelea.Guerrero, new Vector2((i % ancho - (Mathf.Min(ancho, tribu) - 1) / 2f) * 1.9f, -3f - i / ancho * 1.9f), 0f), guerrero);
        // La manada llega en filas, separadas 20 a lo ancho y 40 a lo largo
        int fila = Mathf.Max(5, Mathf.CeilToInt(Mathf.Sqrt(fieras * 1.6f)));
        for (int i = 0; i < fieras; i++)
            Vestir(pelea.Poner(Pelea.Raptor, new Vector2((i % fila - (fila - 1) / 2f) * 2.2f + (i / fila % 2) * 0.6f, lejos - 3f + i / fila * 3.33f), 180f), raptor);
    }

    Queue<Vista> Guardadas(Aspecto a)
    {
        if (!guardadas.TryGetValue(a.prefab, out var s)) guardadas[a.prefab] = s = new Queue<Vista>();
        return s;
    }

    void Vestir(Pelea.Unidad u, Aspecto a)
    {
        var s = Guardadas(a);
        Vista v;
        if (s.Count > 0) v = s.Dequeue();
        else
        {
            var o = Instantiate(a.prefab, transform);
            v = new Vista { a = a, objeto = o, sitio = o.transform, anim = o.GetComponentInChildren<Animator>(), piel = o.GetComponentInChildren<SkinnedMeshRenderer>() };
            // Los huesos dejan de ser objetos sueltos: con 500 unidades es de lo que mas pesa
            AnimatorUtility.OptimizeTransformHierarchy(v.anim.gameObject, null);
            v.piel.sharedMaterials = a.materiales;
            v.anim.cullingMode = AnimatorCullingMode.CullUpdateTransforms;
        }
        v.u = u;
        v.estado = Idle; v.ataques = 0; v.muerta = -1f; v.cayo = false; v.deshace = v.congelada = v.destello = v.empujon = v.proximoDestello = 0f; v.valor = 0;
        v.piel.SetShaderUserValue(0);
        v.objeto.SetActive(true);
        v.anim.speed = 1f;
        v.anim.Play(Idle, 0, u.id * 0.37f % 1f);
        vistas.Add(v);
    }

    // ------------------------------------------------------------ cada fotograma
    void Update()
    {
        if (!midiendo) { Teclas(); Ajustar(); }
        float dt = Time.deltaTime;
        sobra = Mathf.Min(sobra + dt, Pelea.Paso * 5f);
        var reloj = System.Diagnostics.Stopwatch.StartNew();
        while (sobra >= Pelea.Paso)
        {
            pelea.Avanzar();
            sobra -= Pelea.Paso;
            foreach (var s in pelea.sucesos) Contar(s);
        }
        msReglas = Mathf.Lerp(msReglas, (float)reloj.Elapsed.TotalMilliseconds, 0.05f);
        float entre = sobra / Pelea.Paso;
        foreach (var v in vistas) if (v.objeto.activeSelf) Dibujar(v, dt, entre);
        barrasVida.Dibujar();
        efectos.Dibujar(dt);
        camara.transform.rotation = Quaternion.Euler(45f, 0f, 0f);
        camara.orthographicSize = zoom;
        camara.transform.position = mira - camara.transform.forward * (zoom + 8f);
        camara.farClipPlane = zoom * 2f + 20f;
        urp.shadowDistance = zoom * 2f + 9f;                    // solo lo que se ve: de cerca salen mas nitidas
    }

    static Vector3 En3D(Vector2 p, float alto = 0f) => new Vector3(p.x, alto, p.y);

    void Contar(Pelea.Suceso s)
    {
        var v = vistas[s.aQuien.id];
        var hacia = En3D(s.hacia);
        if (s.que == Pelea.Que.Muerte)
        {
            efectos.Muerte(En3D(s.sitio, 0.8f), hacia);
            return;
        }
        bool maza = s.quien.ficha.tribu;
        var sitio = maza ? En3D(s.quien.pos, 0.95f) + hacia * 1.3f : En3D(s.aQuien.pos, 1.15f) - hacia * 0.3f;
        if (maza) efectos.GolpeMaza(sitio, hacia); else efectos.GolpeMordisco(sitio, hacia);
        efectos.Herida(sitio, hacia);
        if (!efectos.activos) return;
        v.empujon = FichasEfectos.RetrocesoVuelve;
        v.fuerza = maza ? FichasEfectos.RetrocesoMaza : FichasEfectos.RetrocesoMordisco;
        v.empujonHacia = s.hacia;
        if (maza) v.congelada = vistas[s.quien.id].congelada = FichasEfectos.PausaMaza;
        if (destellos > 0 && Time.time >= v.proximoDestello)
        {
            v.destello = FichasEfectos.Destello;
            v.proximoDestello = Time.time + FichasEfectos.DestelloCada;
        }
    }

    void Dibujar(Vista v, float dt, float entre)
    {
        var u = v.u;
        var pos = Vector2.LerpUnclamped(u.antes, u.pos, entre);
        float angulo = Mathf.LerpAngle(u.miraAntes, u.mira, entre);
        if (v.empujon > 0f)
        {
            v.empujon -= dt;                                   // sale de golpe y vuelve despacio
            pos += v.empujonHacia * (v.fuerza * Mathf.Clamp01(v.empujon / FichasEfectos.RetrocesoVuelve));
        }
        var sitio = En3D(pos - Pelea.Direccion(angulo) * v.a.atras);
        v.sitio.SetPositionAndRotation(sitio, Quaternion.Euler(0f, angulo, 0f));

        float ritmo = 1f;
        if (!u.Viva)
        {
            if (v.muerta < 0f)
            {
                v.muerta = 0f;
                Gesto(v, Death, 0.08f);
                cuerpos.Enqueue(v);
                if (cuerpos.Count > FichasEfectos.Cuerpos) { var viejo = cuerpos.Dequeue(); viejo.deshace = Mathf.Max(viejo.deshace, 0.001f); }
            }
            else v.muerta += dt;
            if (!v.cayo && v.muerta >= v.a.caeA)
            {
                v.cayo = true;
                efectos.Caida(v.anim.transform.position - v.sitio.forward * (u.ficha.tribu ? 0.9f : 0f));
            }
            if (v.muerta > v.a.muerteDura + FichasEfectos.CuerpoQueda || v.deshace > 0f) v.deshace += dt / FichasEfectos.CuerpoDeshace;
            if (v.deshace >= 1f)
            {
                v.objeto.SetActive(false);
                if (cuerpos.Count > 0 && cuerpos.Peek() == v) cuerpos.Dequeue();
                return;
            }
        }
        else if (u.atacando)
        {
            ritmo = v.a.ritmoAtaque;
            if (v.ataques != u.ataques) { v.ataques = u.ataques; Gesto(v, Attack, 0.06f); }
        }
        else
        {
            float anda = u.vel.magnitude;
            // Con margen entre andar y parar, para que no dude
            if (anda > (v.estado == Run ? 0.35f : 0.8f)) { if (v.estado != Run) Gesto(v, Run, 0.12f); ritmo = Mathf.Max(0.45f, anda / v.a.correNatural); }
            else if (v.estado != Idle) Gesto(v, Idle, 0.18f);
        }
        if (v.congelada > 0f) { v.congelada -= dt; ritmo = 0f; }
        if (v.anim.speed != ritmo) v.anim.speed = ritmo;

        uint valor = 0;
        if (v.destello > 0f) { v.destello -= dt; valor = (uint)(destellos == 2 ? 95 : 45) << 8; }
        if (v.deshace > 0f) valor |= (uint)Mathf.Clamp(Mathf.RoundToInt(v.deshace * 255f), 1, 255);
        if (valor != v.valor) { v.valor = valor; v.piel.SetShaderUserValue(valor); }

        if (u.Viva && u.vida < u.ficha.vida)
        {
            var giro = camara.transform.rotation;
            float ancho = u.ficha.tribu ? 0.9f : 1.3f;
            var p = En3D(pos, v.a.altoBarra) - giro * new Vector3(ancho / 2f, 0f, 0f);
            barrasVida.Poner(Matrix4x4.TRS(p - giro * new Vector3(0.04f, 0f, 0f), giro, new Vector3(ancho + 0.08f, 0.2f, 1f)), BarraFondo);
            barrasVida.Poner(Matrix4x4.TRS(p - camara.transform.forward * 0.05f, giro, new Vector3(ancho * u.vida / u.ficha.vida, 0.12f, 1f)), u.ficha.tribu ? BarraTribu : BarraFiera);
        }
    }

    static void Gesto(Vista v, int estado, float mezcla)
    {
        v.estado = estado;
        v.anim.CrossFadeInFixedTime(estado, mezcla, 0, 0f);
    }

    // Si el juego va lento, menos piezas. Nunca toca la pelea.
    void Ajustar()
    {
        fotograma = Mathf.Lerp(fotograma, Time.unscaledDeltaTime, 0.03f);
        if (calidadFija) return;
        efectos.calidad = fotograma > 0.033f ? 0.25f : fotograma > 0.022f ? 0.5f : fotograma < 0.019f ? 1f : efectos.calidad;
    }

    // ------------------------------------------------------------ mandos de prueba
    void Teclas()
    {
        var t = Keyboard.current;
        var r = Mouse.current;
        if (t != null)
        {
            if (t.rKey.wasPressedThisFrame) Otra(tamano);
            if (t.digit1Key.wasPressedThisFrame) Otra(0);
            if (t.digit2Key.wasPressedThisFrame) Otra(1);
            if (t.digit3Key.wasPressedThisFrame) Otra(2);
            if (t.spaceKey.wasPressedThisFrame) parada = !parada;
            if (t.cKey.wasPressedThisFrame) lenta = !lenta;
            if (t.bKey.wasPressedThisFrame) Sangre();
            if (t.eKey.wasPressedThisFrame) Efectos();
            if (t.f1Key.wasPressedThisFrame) panel = !panel;
            float x = (t.dKey.isPressed || t.rightArrowKey.isPressed ? 1 : 0) - (t.aKey.isPressed || t.leftArrowKey.isPressed ? 1 : 0);
            float z = (t.wKey.isPressed || t.upArrowKey.isPressed ? 1 : 0) - (t.sKey.isPressed || t.downArrowKey.isPressed ? 1 : 0);
            mira += new Vector3(x, 0f, z) * (zoom * 1.6f * Time.unscaledDeltaTime);
        }
        if (r != null)
        {
            float rueda = r.scroll.ReadValue().y;
            if (rueda != 0f) zoom = Mathf.Clamp(zoom * (rueda > 0f ? 0.88f : 1.13f), 2.6f, 31f);
            if (r.middleButton.isPressed)
            {
                var d = r.delta.ReadValue() * (2f * zoom / Screen.height);
                mira -= new Vector3(d.x, 0f, d.y * 1.414f);
            }
        }
        Time.timeScale = parada ? 0f : lenta ? 0.2f : 1f;
    }

    void Otra(int cual)
    {
        if (cual != tamano) { zoom = new[] { 8f, 13f, 22f }[cual]; mira = new Vector3(0f, 0f, cual == 2 ? -3f : 1f); }
        tamano = cual;
        semilla++;
        parada = false;
        Empezar(Tamanos[cual].tribu, Tamanos[cual].fieras, 30f);
    }

    void Sangre() { efectos.sangre = !efectos.sangre; if (!efectos.sangre) efectos.QuitarSangre(); }
    void Efectos() { efectos.activos = !efectos.activos; efectos.Limpiar(); }

    void OnGUI()
    {
        if (!panel || midiendo) return;
        float k = Mathf.Max(1f, Screen.height / 720f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1f));
        float ancho = Screen.width / k, alto = Screen.height / k, x = 12f;
        var boton = new GUIStyle(GUI.skin.button) { fontSize = 15 };
        bool Boton(string texto, float w, bool puesto)
        {
            GUI.backgroundColor = puesto ? Color.yellow : Color.white;
            bool pulsado = GUI.Button(new Rect(x, 12, w, 34), texto, boton);
            x += w + 6f;
            return pulsado;
        }
        for (int i = 0; i < Tamanos.Length; i++) if (Boton($"{i + 1}  {Tamanos[i].texto}", 106, i == tamano)) Otra(i);
        if (Boton("R  Otra vez", 96, false)) Otra(tamano);
        x += 14f;
        if (Boton("C  Cámara lenta", 130, lenta)) lenta = !lenta;
        if (Boton("E  Efectos", 92, efectos.activos)) Efectos();
        if (Boton("B  Sangre", 88, efectos.sangre)) Sangre();
        if (Boton("Destellos: " + new[] { "no", "pocos", "sí" }[destellos], 128, destellos > 0)) destellos = (destellos + 2) % 3;
        GUI.backgroundColor = Color.white;
        var texto = new GUIStyle(GUI.skin.label) { fontSize = 16, alignment = TextAnchor.UpperLeft };
        GUI.Label(new Rect(14, 52, 500, 26), $"Guerreros: {pelea.vivosTribu}    Raptores: {pelea.vivosFieras}    {1f / fotograma:F0} imágenes por segundo", texto);
        texto.alignment = TextAnchor.MiddleCenter;
        GUI.Label(new Rect(0, alto - 32, ancho, 26), "WASD: mover   ·   Rueda: acercar   ·   Espacio: parar   ·   F1: esconder los botones", texto);
        if (pelea.paso < 60 || pelea.vivosTribu > 0 && pelea.vivosFieras > 0) return;
        texto.fontSize = 34;
        GUI.Label(new Rect(0, 90, ancho, 50), pelea.vivosTribu > 0 ? "La tribu resiste" : "Los raptores ganan", texto);
    }

    // ------------------------------------------------------------ medir la fluidez: juego.exe -medir resultado.txt
    IEnumerator Medir(string ruta)
    {
        midiendo = calidadFija = true;
        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = -1;
        var todo = new StringBuilder($"{SystemInfo.graphicsDeviceName}, {Screen.width}x{Screen.height}, bateria: {SystemInfo.batteryStatus}\n");
        var ms = new List<float>(20000);
        foreach (var (tribu, fieras) in new[] { (40, 60), (200, 300) })
            // Unity dibuja en orden inverso una partida si y otra no, y eso cambia el tiempo: este reparto lo compensa
            foreach (bool con in new[] { false, true, true, false, true, false, false, true })
                {
                    semilla = 5;
                    efectos.activos = con; efectos.calidad = 1f; efectos.creadas = 0;
                    zoom = tribu > 100 ? 22f : 13f;
                    mira = new Vector3(0f, 0f, tribu > 100 ? -2f : 0f);
                    Empezar(tribu, fieras, 12f);
                    ms.Clear();
                    ulong huella = 0;
                    int piezas = 0;
                    float fin = Time.realtimeSinceStartup + 4.5f, desde = fin - 3.2f;
                    while (Time.realtimeSinceStartup < fin)
                    {
                        yield return null;
                        if (Time.realtimeSinceStartup > desde) ms.Add(Time.unscaledDeltaTime * 1000f);
                        piezas = Mathf.Max(piezas, efectos.vivas);
                    }
                    int vivos = pelea.vivosTribu + pelea.vivosFieras, pasos = pelea.paso;
                    while (pelea.paso < 600) pelea.Avanzar();  // la misma batalla tiene que acabar igual
                    huella = pelea.Huella();
                    ms.Sort();
                    float suma = 0f; foreach (var m in ms) suma += m;
                    todo.AppendLine($"{tribu + fieras} unidades, {(con ? "con" : "sin")} efectos: media {suma / ms.Count:F2} ms ({1000f * ms.Count / suma:F0} FPS), 1 % peor {ms[(int)(ms.Count * 0.99f)]:F2} ms, reglas {msReglas:F2} ms, quedan {vivos} en el paso {pasos}, piezas {piezas}, huella {huella:X}");
                }
        File.WriteAllText(ruta, todo.ToString());
        Application.Quit();
    }
}
