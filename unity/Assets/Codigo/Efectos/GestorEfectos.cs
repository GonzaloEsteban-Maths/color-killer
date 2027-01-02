using System.Collections.Generic;
using UnityEngine;
using static FichasEfectos;

// El unico sitio que crea efectos. Las piezas se reutilizan y tienen topes: ninguna unidad crea las suyas.
// Usa su propio azar y solo recibe avisos, asi que la pelea sale igual con efectos y sin ellos.
public class GestorEfectos
{
    struct Pieza
    {
        public Forma forma;
        public bool rebota, quieta;
        public Vector3 pos, vel, eje;
        public Quaternion giro;
        public float vueltas, gravedad, tamano, vive, dura;
        public Color color;
    }
    struct Charco { public Vector3 pos; public float giro, tamano, vive, dura; public int dibujo; }

    public bool sangre = true, activos = true;
    public float calidad = 1f;                                 // 1 entera, 0,5 y 0,25 si el juego va lento
    public int vivas, creadas;

    readonly Pieza[] piezas = new Pieza[Particulas];
    readonly Charco[] charcos = new Charco[Manchas];
    readonly Queue<float> finImpactos = new Queue<float>(), finMuertes = new Queue<float>();
    readonly List<Vector3> caidasAhora = new List<Vector3>();
    readonly Lote[] lotes;
    readonly Lote[] lotesMancha;
    readonly Camera camara;
    readonly System.Random azar = new System.Random(7);
    int nuevas, nuevasManchas, turnoCharco;
    float reloj;

    public GestorEfectos(Camera camara, Material trozos, Material planos, Material polvo, Material manchas)
    {
        this.camara = camara;
        lotes = new[]
        {
            new Lote(MallasEfectos.Esquirla(), trozos), new Lote(MallasEfectos.Gota(), trozos), new Lote(MallasEfectos.Polvo(), polvo),
            new Lote(MallasEfectos.Hueso(), trozos), new Lote(MallasEfectos.Aranazo(), planos),
        };
        lotesMancha = new[] { new Lote(MallasEfectos.Mancha(1), manchas), new Lote(MallasEfectos.Mancha(5), manchas), new Lote(MallasEfectos.Mancha(9), manchas) };
    }

    float Azar(float a, float b) => a + (b - a) * (float)azar.NextDouble();
    float Azar(Vector2 r) => Azar(r.x, r.y);

    bool SeVe(Vector3 p)
    {
        var v = camara.WorldToViewportPoint(p);
        return v.x > -0.05f && v.x < 1.05f && v.y > -0.05f && v.y < 1.05f;
    }

    bool Cabe(Queue<float> fin, int tope, float dura)
    {
        while (fin.Count > 0 && fin.Peek() <= reloj) fin.Dequeue();
        if (fin.Count >= tope) return false;
        fin.Enqueue(reloj + dura);
        return true;
    }

    // ------------------------------------------------------------ avisos
    public void GolpeMaza(Vector3 sitio, Vector3 hacia)
    {
        if (!activos || !SeVe(sitio) || !Cabe(finImpactos, Impactos, 0.45f)) return;
        foreach (var p in Maza) Soltar(p, sitio, hacia);
        Soltar(OndaMaza, new Vector3(sitio.x, 0.12f, sitio.z), hacia);
    }

    public void GolpeMordisco(Vector3 sitio, Vector3 hacia)
    {
        if (!activos || !SeVe(sitio) || !Cabe(finImpactos, Impactos, 0.4f)) return;
        // De cara a la camara, los tres en paralelo
        var cara = camara.transform.rotation * Quaternion.Euler(0f, 0f, Azar(-50f, -20f));
        for (int i = 0; i < Aranazos.cantidad; i++)
            Nueva(Aranazos, sitio + cara * new Vector3((i - 1) * 0.2f, 0f, 0f) - camara.transform.forward * 0.9f, Vector3.zero, cara);
        foreach (var p in Mordisco) Soltar(p, sitio, hacia);
    }

    public void Herida(Vector3 sitio, Vector3 hacia)
    {
        if (!activos || !sangre || !SeVe(sitio)) return;
        Soltar(FichasEfectos.Herida, sitio, hacia);
        Manchar(sitio + hacia * Azar(0.4f, 1f), ManchaHerida, ManchaHeridaDura);
    }

    public void Muerte(Vector3 sitio, Vector3 hacia)
    {
        if (!activos || !sangre || !SeVe(sitio) || !Cabe(finMuertes, Muertes, 0.6f)) return;
        Soltar(Salpicadura, sitio, hacia);
        Manchar(sitio, ManchaMuerte, ManchaMuerteDura);
    }

    public void Caida(Vector3 sitio)
    {
        if (!activos || !SeVe(sitio)) return;
        foreach (var c in caidasAhora) if ((c - sitio).sqrMagnitude < 1.7f) return; // las que caen juntas se unen
        if (!Cabe(finMuertes, Muertes, 0.8f)) return;
        caidasAhora.Add(sitio);
        foreach (var p in FichasEfectos.Caida) Soltar(p, sitio + Vector3.up * 0.15f, Vector3.forward);
    }

    public void Limpiar() { vivas = 0; System.Array.Clear(charcos, 0, charcos.Length); finImpactos.Clear(); finMuertes.Clear(); }
    public void QuitarSangre()
    {
        System.Array.Clear(charcos, 0, charcos.Length);
        for (int i = vivas - 1; i >= 0; i--) if (piezas[i].forma == Forma.Gota) piezas[i] = piezas[--vivas];
    }

    // ------------------------------------------------------------ crear
    void Soltar(Parte p, Vector3 sitio, Vector3 hacia)
    {
        int n = Mathf.Max(1, Mathf.RoundToInt(p.cantidad * calidad));
        float rumbo = Mathf.Atan2(hacia.x, hacia.z) * Mathf.Rad2Deg, desde = Azar(0f, 360f);
        for (int i = 0; i < n; i++)
        {
            float a = p.anillo ? desde + 360f * (i + Azar(-0.3f, 0.3f)) / n : rumbo + Azar(-p.abanico, p.abanico);
            var dir = Quaternion.Euler(0f, a, 0f) * Vector3.forward;
            var vel = dir * Azar(p.velocidad) + Vector3.up * (p.sube * Azar(0.5f, 1.1f));
            Nueva(p, sitio + dir * (p.anillo ? 0.35f : 0.1f), vel, Quaternion.Euler(Azar(0f, 360f), Azar(0f, 360f), Azar(0f, 360f)));
        }
    }

    void Nueva(Parte p, Vector3 pos, Vector3 vel, Quaternion giro)
    {
        // Lo menos importante deja sitio a lo demas antes de llenar
        float parte = p.prioridad == Prioridad.Alta ? 1f : p.prioridad == Prioridad.Media ? 0.85f : 0.65f;
        if (vivas >= Particulas * parte || nuevas >= NuevasPorFotograma * parte) return;
        nuevas++; creadas++;
        piezas[vivas++] = new Pieza
        {
            forma = p.forma, rebota = p.rebota, pos = pos, vel = vel, giro = giro, gravedad = p.gravedad,
            eje = new Vector3(Azar(-1f, 1f), Azar(-1f, 1f), Azar(-1f, 1f)).normalized, vueltas = p.forma == Forma.Polvo ? Azar(-90f, 90f) : p.forma == Forma.Aranazo ? 0f : Azar(300f, 900f),
            tamano = Azar(p.tamano), dura = Azar(p.dura), color = Color.Lerp(p.color, p.color2, Azar(0f, 1f)),
        };
    }

    void Manchar(Vector3 sitio, Vector2 tamano, Vector2 dura)
    {
        if (nuevasManchas >= ManchasPorFotograma) return;
        nuevasManchas++;
        int i = turnoCharco++ % Manchas;                       // al llenarse, sustituye a la mas vieja
        charcos[i] = new Charco { pos = new Vector3(sitio.x, 0.012f + 0.0001f * i, sitio.z), giro = Azar(0f, 360f), tamano = Azar(tamano), dura = Azar(dura), dibujo = azar.Next(3) };
    }

    // ------------------------------------------------------------ mover y dibujar
    public void Dibujar(float dt)
    {
        reloj += dt;
        nuevas = nuevasManchas = 0;
        caidasAhora.Clear();
        if (!activos) return;
        for (int i = vivas - 1; i >= 0; i--)
        {
            ref var p = ref piezas[i];
            p.vive += dt;
            if (p.vive >= p.dura) { piezas[i] = piezas[--vivas]; continue; }
            float u = p.vive / p.dura, escala;
            if (!p.quieta)
            {
                p.vel.y -= p.gravedad * dt;
                if (p.forma == Forma.Polvo) p.vel *= Mathf.Exp(-3.5f * dt);
                p.pos += p.vel * dt;
                if (p.vueltas != 0f) p.giro = Quaternion.AngleAxis(p.vueltas * dt, p.eje) * p.giro;
                float suelo = p.tamano * 0.12f;
                if (p.gravedad > 0f && p.pos.y < suelo)
                {
                    if (p.forma == Forma.Gota) { piezas[i] = piezas[--vivas]; continue; }
                    p.pos.y = suelo;
                    if (p.rebota && p.vel.y < -2.2f) { p.vel = new Vector3(p.vel.x * 0.5f, -p.vel.y * 0.35f, p.vel.z * 0.5f); p.vueltas *= 0.5f; }
                    else
                    {
                        p.quieta = true;                       // se queda tumbada
                        p.giro = Quaternion.Euler(0f, p.giro.eulerAngles.y, 0f);
                    }
                }
            }
            var giro = p.giro;
            var color = p.color;
            switch (p.forma)
            {
                case Forma.Polvo: escala = p.tamano * Mathf.Lerp(0.5f, 1.35f, Mathf.Sqrt(u)); color.a = 0.75f * (1f - u * u); break; // crece y se aclara
                case Forma.Aranazo: escala = p.tamano * Mathf.Lerp(0.5f, 1f, Mathf.Min(1f, u * 4f)); break;
                case Forma.Gota: escala = p.tamano * (1f - u * u); if (p.vel.sqrMagnitude > 0.01f) giro = Quaternion.LookRotation(p.vel); break;
                default: escala = p.tamano * (u < 0.75f ? 1f : (1f - u) / 0.25f); break;
            }
            var ejes = p.forma == Forma.Aranazo ? new Vector3(escala * Mathf.Clamp01((1f - u) * 1.6f), escala, escala) : Vector3.one * escala;
            lotes[(int)p.forma].Poner(Matrix4x4.TRS(p.pos, giro, ejes), color);
        }
        for (int i = 0; i < charcos.Length; i++)
        {
            ref var c = ref charcos[i];
            if (c.dura <= 0f) continue;
            c.vive += dt;
            if (c.vive >= c.dura) { c.dura = 0f; continue; }
            var tinte = Mancha;
            tinte.a = 0.88f * Mathf.Clamp01((c.dura - c.vive) / 1.5f);
            float crece = Mathf.Lerp(0.35f, 1f, Mathf.Clamp01(c.vive / 0.25f));
            lotesMancha[c.dibujo].Poner(Matrix4x4.TRS(c.pos, Quaternion.Euler(0f, c.giro, 0f), Vector3.one * (c.tamano * crece)), tinte);
        }
        foreach (var l in lotesMancha) l.Dibujar();
        foreach (var l in lotes) l.Dibujar();
    }
}
