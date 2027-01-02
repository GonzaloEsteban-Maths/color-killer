using System.Collections.Generic;
using UnityEngine;

// Las reglas de la pelea, sin dibujo: a 60 pasos por segundo y con su propio azar, para que salga siempre igual.
// Los numeros son los de docs/valores-del-juego.md, pasados a metros (12 unidades de Godot = 1 metro).
// El dibujo lee las unidades y los sucesos de cada paso. Nunca escribe aqui.
public class Pelea
{
    public const float Paso = 1f / 60f;
    public const float AtaqueDura = 0.60f, AtaqueGolpe = 0.30f;

    public class Ficha
    {
        public string nombre;
        public bool tribu;
        public float vida, dano, pausa, velocidad, carrera, radio, busca, acelera;
    }

    // A la tribu, en combate, se le suma un 35 % de velocidad. El raptor carga a 134 unidades por segundo.
    public static readonly Ficha Guerrero = new Ficha { nombre = "guerrero_maza", tribu = true, vida = 110, dano = 15, pausa = 1f, velocidad = 2f * 1.35f, carrera = 2f * 1.35f, radio = 9f / 12f, busca = 12f, acelera = 12f };
    public static readonly Ficha Raptor = new Ficha { nombre = "raptor", tribu = false, vida = 70, dano = 10, pausa = 1f, velocidad = 2.5f, carrera = 134f / 12f, radio = 14f / 12f, busca = 20f, acelera = 6f };

    public class Unidad
    {
        public int id;
        public Ficha ficha;
        public Vector2 pos, antes, vel, puesto, rumboFijo;
        public float mira, miraAntes;       // grados, como en Unity: 0 mira a +Z y crece hacia +X
        public float vida;
        public Unidad rival, objetivo, bloqueadoPor, sujeto;
        public bool peleando, atacando, golpeDado, quieta = true, corre;
        public int ataques;                 // cuantos ha empezado, para que el dibujo sepa cuando repetir el gesto
        public float ataque, espera, repaso;
        // Andar entre la multitud
        public Vector2 hacia, mirada, real;
        public Unidad delante;
        public bool atascada, cediendo;
        public float tapada, lenta, rodeo, esperaPaso, turno = 1f, llena, lado;
        public bool Viva => vida > 0f;
    }

    public enum Que { Golpe, Muerte }
    public struct Suceso { public Que que; public Unidad quien, aQuien; public Vector2 sitio, hacia; }

    public readonly List<Unidad> unidades = new List<Unidad>();
    public readonly List<Suceso> sucesos = new List<Suceso>(); // los del ultimo paso
    public int paso;
    public int vivosTribu, vivosFieras;
    uint azar;

    const float Medio = 1f / 12f;
    const float Junto = 2f * Medio, MargenPelea = 3f * Medio, Ventaja = 6f * Medio, MargenSujeta = 6f * Medio, MargenSuelta = 16f * Medio;
    const float Repaso = 0.15f, GiroPorSegundo = 360f;
    const float Nucleo = 0.75f;

    public Pelea(uint semilla) { azar = semilla == 0 ? 1u : semilla; }

    float Azar(float a, float b)
    {
        azar ^= azar << 13; azar ^= azar >> 17; azar ^= azar << 5;
        return a + (b - a) * ((azar & 0xFFFFFF) / 16777216f);
    }

    public Unidad Poner(Ficha f, Vector2 pos, float mira)
    {
        pos += new Vector2(Azar(-0.2f, 0.2f), Azar(-0.2f, 0.2f));
        var dir = Direccion(mira);
        var u = new Unidad
        {
            id = unidades.Count, ficha = f, pos = pos, antes = pos, puesto = pos, mira = mira, miraAntes = mira, mirada = dir,
            rumboFijo = dir, vida = f.vida, repaso = Azar(0f, Repaso), espera = Azar(0f, 0.25f),
        };
        unidades.Add(u);
        return u;
    }

    public static Vector2 Direccion(float mira) => new Vector2(Mathf.Sin(mira * Mathf.Deg2Rad), Mathf.Cos(mira * Mathf.Deg2Rad));
    static float Angulo(Vector2 d) => Mathf.Atan2(d.x, d.y) * Mathf.Rad2Deg;
    static float Cruz(Vector2 a, Vector2 b) => a.x * b.y - a.y * b.x;

    public void Avanzar()
    {
        paso++;
        sucesos.Clear();
        Repartir();
        foreach (var u in unidades) { u.antes = u.pos; u.miraAntes = u.mira; }
        foreach (var u in unidades) if (u.Viva) Turno(u);
        vivosTribu = vivosFieras = 0;
        foreach (var u in unidades) if (u.Viva) { if (u.ficha.tribu) vivosTribu++; else vivosFieras++; }
    }

    // ------------------------------------------------------------ pelear
    void Turno(Unidad u)
    {
        u.espera -= Paso;
        ElegirRival(u);
        var rival = u.rival;
        if (u.atacando)
        {
            u.ataque += Paso;
            if (!u.golpeDado && u.ataque >= AtaqueGolpe) { u.golpeDado = true; Golpear(u, u.objetivo); }
            if (u.ataque >= AtaqueDura) u.atacando = false;
            Andar(u, Vector2.zero, rival);
            return;
        }
        float alcance = rival != null ? u.ficha.radio + rival.ficha.radio + Junto + (u.peleando ? MargenPelea : 0f) : 0f;
        u.peleando = rival != null && (rival.pos - u.pos).sqrMagnitude <= alcance * alcance;
        if (u.peleando)
        {
            u.corre = false;
            Andar(u, Vector2.zero, rival);
            Girar(u, rival.pos - u.pos);
            if (u.espera <= 0f)
            {
                u.objetivo = rival;
                u.atacando = true;
                u.golpeDado = false;
                u.ataque = 0f;
                u.ataques++;
                u.espera = u.ficha.pausa;
            }
            return;
        }
        u.corre = !u.ficha.tribu && u.bloqueadoPor == null;
        Vector2 rumbo;
        if (rival != null) rumbo = (rival.pos - u.pos).normalized;
        else if (!u.ficha.tribu) rumbo = vivosTribu > 0 || paso < 2 ? u.rumboFijo : Vector2.zero; // sigue su sendero
        else
        {
            var falta = u.puesto - u.pos;                      // vuelve a su puesto, frenando al llegar
            float lejos = falta.magnitude;
            rumbo = lejos < 0.35f ? Vector2.zero : falta / lejos * Mathf.Clamp(lejos / 2f, 0.3f, 1f);
        }
        Andar(u, rumbo, null);
        if (rumbo == Vector2.zero) { if (u.ficha.tribu) Girar(u, u.rumboFijo); }
        else if (!u.atascada) Girar(u, u.mirada);
    }

    void Golpear(Unidad u, Unidad a)
    {
        if (a == null || !a.Viva) return;
        var hacia = (a.pos - u.pos).normalized;
        sucesos.Add(new Suceso { que = Que.Golpe, quien = u, aQuien = a, sitio = a.pos - hacia * a.ficha.radio * 0.6f, hacia = hacia });
        a.vida -= u.ficha.dano;
        if (a.vida > 0f) return;
        a.vida = 0f;
        a.atacando = a.peleando = false;
        if (a.bloqueadoPor != null) { a.bloqueadoPor.sujeto = null; a.bloqueadoPor = null; }
        if (a.sujeto != null) { a.sujeto.bloqueadoPor = null; a.sujeto = null; }
        sucesos.Add(new Suceso { que = Que.Muerte, quien = u, aQuien = a, sitio = a.pos, hacia = hacia });
    }

    void ElegirRival(Unidad u)
    {
        bool vale = u.rival != null && u.rival.Viva;
        u.repaso -= Paso;
        if (vale && u.repaso > 0f) return;
        if (!vale) { u.rival = null; if (u.repaso > 0f) return; }
        // Cada una mira en un momento distinto: si buscan todas a la vez, el juego da tirones
        u.repaso = Repaso;
        var nuevo = Buscar(u);
        if (!vale || nuevo == null || nuevo == u.bloqueadoPor ||
            (nuevo.pos - u.pos).magnitude + Ventaja < (u.rival.pos - u.pos).magnitude)
            u.rival = nuevo;
    }

    // El mas cercano del otro bando. Al dinosaurio lo sujeta el guerrero al que toca: uno cada guerrero.
    Unidad Buscar(Unidad u)
    {
        if (u.bloqueadoPor != null)
        {
            float suelta = u.ficha.radio + u.bloqueadoPor.ficha.radio + MargenSuelta;
            if (u.bloqueadoPor.Viva && (u.bloqueadoPor.pos - u.pos).sqrMagnitude < suelta * suelta) return u.bloqueadoPor;
            u.bloqueadoPor.sujeto = null;
            u.bloqueadoPor = null;
        }
        Unidad mejor = null;
        float cerca = u.ficha.busca * u.ficha.busca;
        int cx = Casilla(u.pos.x), cz = Casilla(u.pos.y), tope = Mathf.CeilToInt(u.ficha.busca / Lado);
        for (int r = 0; r <= tope; r++)
        {
            float borde = (r - 1) * Lado;                     // lo que falta por mirar ya queda mas lejos
            if (r > 1 && borde * borde > cerca) break;
            for (int z = cz - r; z <= cz + r; z++)
            {
                if (z < 0 || z >= Casillas) continue;
                int salto = z == cz - r || z == cz + r || r == 0 ? 1 : 2 * r;
                for (int x = cx - r; x <= cx + r; x += salto)
                {
                    if (x < 0 || x >= Casillas) continue;
                    for (int i = primera[z * Casillas + x]; i >= 0; i = siguiente[i])
                    {
                        var o = unidades[i];
                        if (o.ficha.tribu == u.ficha.tribu || !o.Viva) continue;
                        float d = (o.pos - u.pos).sqrMagnitude;
                        if (d < cerca) { cerca = d; mejor = o; }
                    }
                }
            }
        }
        if (mejor != null && !u.ficha.tribu && mejor.sujeto == null)
        {
            float toca = u.ficha.radio + mejor.ficha.radio + MargenSujeta;
            if (cerca <= toca * toca) { mejor.sujeto = u; u.bloqueadoPor = mejor; }
        }
        return mejor;
    }

    static void Girar(Unidad u, Vector2 hacia)
    {
        if (hacia.sqrMagnitude > 1e-6f) u.mira = Mathf.MoveTowardsAngle(u.mira, Angulo(hacia), GiroPorSegundo * Paso);
    }

    // ------------------------------------------------------------ andar entre la multitud
    void Andar(Unidad u, Vector2 rumbo, Unidad contra)
    {
        float maxima = u.corre ? u.ficha.carrera : u.ficha.velocidad;
        u.hacia = rumbo.normalized;
        bool pelea = contra != null, cede = rumbo == Vector2.zero && !pelea;
        u.cediendo = false;
        float libre = maxima * rumbo.magnitude;
        Vector2 empuje = Vector2.zero, arreglo = Vector2.zero;
        u.delante = null;
        u.quieta = rumbo == Vector2.zero || u.atascada && u.esperaPaso > 0f;
        float alcance = u.ficha.radio + Raptor.radio;
        int x0 = Casilla(u.pos.x - alcance), x1 = Casilla(u.pos.x + alcance), z0 = Casilla(u.pos.y - alcance), z1 = Casilla(u.pos.y + alcance);
        for (int z = z0; z <= z1; z++)
            for (int x = x0; x <= x1; x++)
                for (int i = primera[z * Casillas + x]; i >= 0; i = siguiente[i])
                {
                    var o = unidades[i];
                    if (o == u || !o.Viva) continue;
                    float hueco = u.ficha.radio + o.ficha.radio;
                    var resto = o.pos - u.pos;
                    float d2 = resto.sqrMagnitude;
                    if (d2 >= hueco * hueco) continue;
                    float d = Mathf.Sqrt(d2);
                    var dir = d > 0.001f ? resto / d : new Vector2(u.id < o.id ? 1f : -1f, 0f);
                    // Nadie pisa el 75 % del centro de otro, sea de quien sea
                    float nucleo = hueco * Nucleo;
                    if (d < nucleo) arreglo -= dir * (nucleo - d) * Parte(u, o);
                    if (o.ficha.tribu != u.ficha.tribu) continue;
                    float apretada = Mathf.Clamp01((hueco - d) / (hueco * (1f - Nucleo)));
                    if (!u.quieta || o.quieta && o.hacia == Vector2.zero) empuje -= dir * apretada;
                    else if (cede && o.tapada > 0.5f)
                    {
                        u.cediendo = true;                     // se aparta para que pase
                        var c = new Vector2(-o.hacia.y, o.hacia.x);
                        empuje += c * (Vector2.Dot(c, resto) <= 0f ? 1f : -1f);
                    }
                    if (u.hacia == Vector2.zero || Vector2.Dot(resto, u.hacia) <= 0f || Mathf.Abs(Cruz(resto, u.hacia)) > hueco * Nucleo * 0.8f) continue;
                    float permitida = Mathf.Lerp(maxima, Mathf.Max(0f, Vector2.Dot(o.vel, u.hacia)), apretada);
                    if (permitida < libre) { libre = permitida; u.delante = o; }
                }
        u.tapada = u.delante != null ? u.tapada + Paso : Mathf.Max(0f, u.tapada - Paso * 2f);
        u.llena = u.delante != null && (u.delante.peleando || u.delante.atascada) ? u.llena + Paso : Mathf.Max(0f, u.llena - Paso);
        var querida = Querer(u, libre, maxima);
        var separa = Vector2.ClampMagnitude(empuje, 1f) * maxima * 0.35f;
        if (pelea)
        {
            var fuera = (u.pos - contra.pos).normalized;
            separa -= fuera * Mathf.Max(0f, Vector2.Dot(separa, fuera));
        }
        if (separa.magnitude < maxima * 0.05f) separa = Vector2.zero;
        u.vel = Vector2.MoveTowards(u.vel, Vector2.ClampMagnitude(querida + separa, maxima), maxima * u.ficha.acelera * Paso);
        var desde = u.pos;
        u.pos += u.vel * Paso;
        if (arreglo != Vector2.zero) u.pos += Vector2.ClampMagnitude(arreglo * 0.5f, 5f * Paso);
        Medir(u, (u.pos - desde) / Paso, rumbo, maxima);
        if (u.hacia != Vector2.zero && !u.atascada) u.mirada = Vector2.Lerp(u.mirada, u.hacia, 1f - Mathf.Exp(-Paso / 0.2f));
    }

    static float Parte(Unidad u, Unidad o)
    {
        float suyo = Peso(o, u.cediendo);
        return suyo / (suyo + Peso(u, o.cediendo));
    }

    static float Peso(Unidad u, bool leCeden)
    {
        bool firme = !u.quieta ? u.tapada > 1.5f && leCeden : !u.cediendo;
        return u.ficha.radio * u.ficha.radio * (firme ? 4f : 1f);
    }

    // Recto si puede; si hay alguien parado delante, lo rodea. Si no cabe, espera turno.
    Vector2 Querer(Unidad u, float libre, float maxima)
    {
        u.rodeo -= Paso;
        if (u.hacia == Vector2.zero) return Vector2.zero;
        if (u.atascada && u.esperaPaso > 0f)
        {
            u.esperaPaso -= Paso;
            if (u.esperaPaso <= 0f) { u.lado = -u.lado; u.rodeo = 0.6f; u.lenta = -0.6f; }
            return libre > maxima * 0.25f ? u.hacia * libre : Vector2.zero;
        }
        if (u.delante == null || Vector2.Dot(u.delante.vel, u.hacia) > maxima * 0.25f) return u.hacia * libre;
        if (u.tapada > 1.5f && u.delante.cediendo) return u.hacia * maxima * 0.5f;
        if (u.llena > 6f) { u.llena = 4.8f; u.atascada = true; Esperar(u); return Vector2.zero; }
        var costado = new Vector2(-u.hacia.y, u.hacia.x);
        if (u.rodeo <= 0f || u.lado == 0f)
        {
            float desvio = Vector2.Dot(costado, u.delante.pos - u.pos);
            u.lado = Mathf.Abs(desvio) < 2f * Medio ? 1f : -Mathf.Sign(desvio);
        }
        u.rodeo = 0.6f;
        // Para rodear una pelea no hace falta ir a la carrera
        float paso_ = Mathf.Min(maxima, u.ficha.velocidad * 2f);
        return u.hacia * libre + costado * (u.lado * Mathf.Max(0f, paso_ - libre) * 0.8f);
    }

    void Medir(Unidad u, Vector2 avance, Vector2 rumbo, float maxima)
    {
        u.real = Vector2.Lerp(u.real, avance, 1f - Mathf.Exp(-Paso / 0.1f));
        if (rumbo == Vector2.zero) { u.atascada = false; u.lenta = 0f; u.turno = 1f; return; }
        float parte = u.real.magnitude / Mathf.Min(maxima, u.ficha.velocidad);
        if (u.atascada)
        {
            if (parte > 0.25f) { u.atascada = false; u.lenta = 0f; }
            else if (u.esperaPaso <= 0f && (u.lenta += Paso) > 0.2f) Esperar(u);
        }
        else if (parte < 0.15f) { if ((u.lenta += Paso) > 0.2f) { u.atascada = true; Esperar(u); } }
        else { u.lenta = 0f; if (parte > 0.8f && u.delante == null) u.turno = 1f; }
    }

    void Esperar(Unidad u)
    {
        u.esperaPaso = u.turno * Azar(0.8f, 1.2f);
        u.turno = Mathf.Min(u.turno * 2f, 4f);
        u.quieta = true;
    }

    // ------------------------------------------------------------ quien esta cerca de quien
    const float Lado = 2.5f;
    const int Casillas = 96;                                  // 240 m de lado, con el centro en el medio
    readonly int[] primera = new int[Casillas * Casillas];
    int[] siguiente = new int[64];

    static int Casilla(float v) => Mathf.Clamp(Mathf.FloorToInt(v / Lado) + Casillas / 2, 0, Casillas - 1);

    void Repartir()
    {
        if (siguiente.Length < unidades.Count) siguiente = new int[unidades.Count];
        for (int i = 0; i < primera.Length; i++) primera[i] = -1;
        for (int i = unidades.Count - 1; i >= 0; i--)
        {
            if (!unidades[i].Viva) continue;
            int c = Casilla(unidades[i].pos.y) * Casillas + Casilla(unidades[i].pos.x);
            siguiente[i] = primera[c];
            primera[c] = i;
        }
    }

    // Resumen de como va todo. Dos peleas iguales dan el mismo numero.
    public ulong Huella()
    {
        ulong h = 14695981039346656037UL;
        void Mete(float v) { h = (h ^ (uint)System.BitConverter.SingleToInt32Bits(v)) * 1099511628211UL; }
        foreach (var u in unidades) { Mete(u.pos.x); Mete(u.pos.y); Mete(u.mira); Mete(u.vida); }
        return h ^ (ulong)paso;
    }
}
