using System.Collections.Generic;
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;

// El mapa para la pelea. Las bases, rutas, zonas y recursos salen del JSON; las alturas y las paredes, de la malla.
// Dos cuadriculas: una fina (0,5 m) para alturas y choques, y otra de 1 m para buscar caminos.
[System.Serializable]
public class MapaJson
{
    [System.Serializable] public class Entrada { public string id; public Vector3 posicion; }
    [System.Serializable] public class Base { public string id, nombre; public Vector3 posicion; public float radio; public int cargas_ambar; public bool primer_hogar; public string[] entradas_validas; }
    [System.Serializable] public class Zona { public string @base; public Vector3[] contorno; }
    [System.Serializable] public class Recurso { public string tipo, @base, da; public int cantidad, cargas; public Vector3 posicion; }
    [System.Serializable] public class Rampa { public string id, suben; public float ancho; public Vector3 abajo, arriba; }
    [System.Serializable] public class Mirador { public string id; public Vector3 posicion; public float radio; }
    [System.Serializable] public class Tramo { public float largo, segundos; public Vector3[] puntos; }
    [System.Serializable] public class Ruta { public string entrada, @base; public Tramo raptor, sarka; }
    public string mapa;
    public int ancho, alto;
    public Entrada[] entradas;
    public Base[] bases;
    public Zona[] zonas_construibles;
    public Recurso[] recursos;
    public Rampa[] rampas;
    public Mirador[] miradores;
    public Ruta[] rutas_enemigas;
}

// Lo que leen los calculos repartidos entre nucleos
public struct Terreno
{
    public const float Lejos = 7f;                            // mas alla de esto no importa cuanto hueco hay
    public int ancho, alto;                                   // metros; la fina tiene el doble de casillas
    [ReadOnly] public NativeArray<float3> suelo;              // altura en el centro de la casilla fina y su pendiente
    [ReadOnly] public NativeArray<float> tapa;                // altura contando troncos y piedras, para saber si algo tapa un disparo
    [ReadOnly] public NativeArray<float> huecoTribu, huecoFiera; // metros hasta el estorbo mas cercano

    public int Fina(float2 p)
    {
        int x = math.clamp((int)math.floor((p.x + ancho * 0.5f) * 2f), 0, ancho * 2 - 1);
        int z = math.clamp((int)math.floor((p.y + alto * 0.5f) * 2f), 0, alto * 2 - 1);
        return z * ancho * 2 + x;
    }
    public int Casilla(float2 p)
    {
        int x = math.clamp((int)math.floor(p.x + ancho * 0.5f), 0, ancho - 1);
        int z = math.clamp((int)math.floor(p.y + alto * 0.5f), 0, alto - 1);
        return z * ancho + x;
    }
    public float2 Centro(int c) => new float2(c % ancho + 0.5f - ancho * 0.5f, c / ancho + 0.5f - alto * 0.5f);

    public float Altura(float2 p)
    {
        int c = Fina(p);
        var s = suelo[c];
        var centro = new float2((c % (ancho * 2) + 0.5f) * 0.5f - ancho * 0.5f, (c / (ancho * 2) + 0.5f) * 0.5f - alto * 0.5f);
        return s.x + math.dot(s.yz, p - centro);
    }

    public float Hueco(float2 p, bool tribu)
    {
        int w = ancho * 2, h = alto * 2;
        var q = new float2((p.x + ancho * 0.5f) * 2f - 0.5f, (p.y + alto * 0.5f) * 2f - 0.5f);
        int x = math.clamp((int)math.floor(q.x), 0, w - 2), z = math.clamp((int)math.floor(q.y), 0, h - 2);
        var f = math.saturate(q - new float2(x, z));
        var a = tribu ? huecoTribu : huecoFiera;
        int c = z * w + x;
        return math.lerp(math.lerp(a[c], a[c + 1], f.x), math.lerp(a[c + w], a[c + w + 1], f.x), f.y);
    }
    public float2 Salida(float2 p, bool tribu) => math.normalizesafe(new float2(
        Hueco(p + new float2(0.4f, 0f), tribu) - Hueco(p - new float2(0.4f, 0f), tribu),
        Hueco(p + new float2(0f, 0.4f), tribu) - Hueco(p - new float2(0f, 0.4f), tribu)));

    // Si alguien de ese radio puede ir en linea recta
    public bool Recto(float2 a, float2 b, float radio, bool tribu)
    {
        float largo = math.distance(a, b);
        for (float d = 0f; d < largo; )
        {
            float h = Hueco(math.lerp(a, b, d / largo), tribu);
            if (h < radio) return false;
            d += math.max(0.15f, h - radio);                   // con sitio de sobra se puede saltar mas
        }
        return Hueco(b, tribu) >= radio;
    }
    // La flecha de ese campo; muy pegado a la pared, la de un poco mas afuera
    public float2 Flecha(in NativeArray<float2> flecha, int campo, float2 p, bool tribu)
    {
        int b = campo * ancho * alto;
        var f = flecha[b + Casilla(p)];
        return math.any(f != 0f) ? f : flecha[b + Casilla(p + Salida(p, tribu) * 0.8f)];
    }
    // Si se ve de un punto a otro, a la altura de los ojos
    public bool Ve(float2 a, float altoA, float2 b, float altoB)
    {
        int n = (int)(math.distance(a, b) * 1.5f);
        for (int i = 1; i < n; i++)
        {
            float t = i / (float)n;
            if (tapa[Fina(math.lerp(a, b, t))] > math.lerp(altoA, altoB, t)) return false;
        }
        return true;
    }
}

public class MapaDatos : System.IDisposable
{
    public readonly MapaJson json;
    public Terreno t;
    public readonly Dictionary<string, int> entradas = new Dictionary<string, int>();
    NativeArray<float> fijoTribu, fijoFiera;                  // sin las torres
    public readonly List<(float2 a, float2 b)> paredes = new List<(float2, float2)>();

    public MapaDatos(string texto, Transform mapa)
    {
        json = JsonUtility.FromJson<MapaJson>(texto);
        t.ancho = json.ancho; t.alto = json.alto;
        for (int i = 0; i < json.entradas.Length; i++) entradas[json.entradas[i].id] = i;
        int n = t.ancho * 2 * t.alto * 2;
        t.suelo = new NativeArray<float3>(n, Allocator.Persistent);
        t.tapa = new NativeArray<float>(n, Allocator.Persistent);
        for (int i = 0; i < n; i++) { t.suelo[i] = new float3(-99f, 0f, 0f); t.tapa[i] = -99f; }
        foreach (var f in mapa.GetComponentsInChildren<MeshFilter>(true))
        {
            string nombre = f.name;
            bool terreno = nombre.StartsWith("Terreno");
            if (!terreno && (nombre.StartsWith("REF_") || nombre.StartsWith("Recurso_ambar"))) continue;
            LeerMalla(f, terreno);
        }
        int huecos = 0;
        for (int i = 0; i < n; i++) if (t.suelo[i].x < -90f) { huecos++; t.suelo[i] = float3.zero; t.tapa[i] = math.max(t.tapa[i], 0f); }
        if (huecos > 0) Debug.LogWarning($"Hay {huecos} casillas sin suelo");
        fijoTribu = new NativeArray<float>(n, Allocator.Persistent);
        for (int i = 0; i < n; i++) fijoTribu[i] = Terreno.Lejos;
        foreach (var (a, b) in paredes) Acercar(fijoTribu, a, b, 0f);
        fijoFiera = new NativeArray<float>(fijoTribu, Allocator.Persistent);
        foreach (var r in json.rampas)
        {
            if (r.suben != "tribu") continue;                 // los dinosaurios no suben por las estrechas
            float2 b = XZ(r.abajo), a = XZ(r.arriba), d = math.normalize(a - b), c = new float2(-d.y, d.x) * (r.ancho / 2f);
            Acercar(fijoFiera, b - c, b + c, 0f); Acercar(fijoFiera, b + c, a + c, 0f); Acercar(fijoFiera, a + c, a - c, 0f); Acercar(fijoFiera, a - c, b - c, 0f);
        }
        t.huecoTribu = new NativeArray<float>(fijoTribu, Allocator.Persistent);
        t.huecoFiera = new NativeArray<float>(fijoFiera, Allocator.Persistent);
    }

    public static float2 XZ(Vector3 v) => new float2(v.x, v.z);

    void LeerMalla(MeshFilter f, bool terreno)
    {
        var m = f.sharedMesh;
        var v = m.vertices;
        for (int i = 0; i < v.Length; i++) v[i] = f.transform.TransformPoint(v[i]);
        var tri = m.triangles;
        int w = t.ancho * 2, h = t.alto * 2;
        for (int k = 0; k < tri.Length; k += 3)
        {
            Vector3 a = v[tri[k]], b = v[tri[k + 1]], c = v[tri[k + 2]];
            var cruz = Vector3.Cross(b - a, c - a);
            var nor = cruz.normalized;
            if (Mathf.Abs(nor.y) < 0.02f && cruz.sqrMagnitude > 1e-9f)
            {
                // Una pared: lo que estorba es su linea en el plano
                float alta = Mathf.Max(a.y, b.y, c.y) - Mathf.Min(a.y, b.y, c.y);
                if (alta <= 0.3f) continue;
                float2 p = XZ(a), q = XZ(b), r = XZ(c);
                float pq = math.distance(p, q), qr = math.distance(q, r), rp = math.distance(r, p);
                paredes.Add(pq >= qr && pq >= rp ? (p, q) : qr >= rp ? (q, r) : (r, p));
                continue;
            }
            if (nor.y <= 0f) continue;
            float minX = Mathf.Min(a.x, b.x, c.x), maxX = Mathf.Max(a.x, b.x, c.x), minZ = Mathf.Min(a.z, b.z, c.z), maxZ = Mathf.Max(a.z, b.z, c.z);
            int x0 = Mathf.Max(0, Mathf.FloorToInt((minX + t.ancho * .5f) * 2f - .5f)), x1 = Mathf.Min(w - 1, Mathf.CeilToInt((maxX + t.ancho * .5f) * 2f));
            int z0 = Mathf.Max(0, Mathf.FloorToInt((minZ + t.alto * .5f) * 2f - .5f)), z1 = Mathf.Min(h - 1, Mathf.CeilToInt((maxZ + t.alto * .5f) * 2f));
            float gx = -nor.x / nor.y, gz = -nor.z / nor.y;
            for (int z = z0; z <= z1; z++)
                for (int x = x0; x <= x1; x++)
                {
                    float px = (x + .5f) * .5f - t.ancho * .5f, pz = (z + .5f) * .5f - t.alto * .5f;
                    float e1 = (b.x - a.x) * (pz - a.z) - (b.z - a.z) * (px - a.x), e2 = (c.x - b.x) * (pz - b.z) - (c.z - b.z) * (px - b.x), e3 = (a.x - c.x) * (pz - c.z) - (a.z - c.z) * (px - c.x);
                    const float E = 1e-3f;
                    if (!(e1 <= E && e2 <= E && e3 <= E || e1 >= -E && e2 >= -E && e3 >= -E)) continue;
                    float y = a.y + gx * (px - a.x) + gz * (pz - a.z);
                    int i = z * w + x;
                    if (terreno && y > t.suelo[i].x) t.suelo[i] = new float3(y, gx, gz);
                    if (y > t.tapa[i]) t.tapa[i] = y;
                }
        }
    }

    // Anota que hay un estorbo (un segmento, o un circulo si a y b son iguales)
    void Acercar(NativeArray<float> hueco, float2 a, float2 b, float radio)
    {
        int w = t.ancho * 2, h = t.alto * 2;
        float lejos = Terreno.Lejos + radio;
        int x0 = math.max(0, (int)((math.min(a.x, b.x) - lejos + t.ancho * .5f) * 2f)), x1 = math.min(w - 1, (int)((math.max(a.x, b.x) + lejos + t.ancho * .5f) * 2f));
        int z0 = math.max(0, (int)((math.min(a.y, b.y) - lejos + t.alto * .5f) * 2f)), z1 = math.min(h - 1, (int)((math.max(a.y, b.y) + lejos + t.alto * .5f) * 2f));
        if (x1 < x0 || z1 < z0) return;
        new TrabajoAcercar { hueco = hueco, a = a, b = b, radio = radio, w = w, x0 = x0, x1 = x1, z0 = z0, z1 = z1, mitad = new float2(t.ancho, t.alto) * .5f }.Run();
    }

    [BurstCompile]
    struct TrabajoAcercar : IJob
    {
        public NativeArray<float> hueco;
        public float2 a, b, mitad;
        public float radio;
        public int w, x0, x1, z0, z1;
        public void Execute()
        {
            var d = b - a;
            float l2 = math.max(math.lengthsq(d), 1e-9f);
            for (int z = z0; z <= z1; z++)
                for (int x = x0; x <= x1; x++)
                {
                    var p = new float2(x + .5f, z + .5f) * .5f - mitad;
                    float s = math.saturate(math.dot(p - a, d) / l2);
                    int i = z * w + x;
                    hueco[i] = math.min(hueco[i], math.max(0f, math.distance(p, a + d * s) - radio));
                }
        }
    }

    // Las torres tambien cortan el paso
    public void PonerTorres(List<float2> torres, float radio)
    {
        fijoTribu.CopyTo(t.huecoTribu);
        fijoFiera.CopyTo(t.huecoFiera);
        foreach (var p in torres) { Acercar(t.huecoTribu, p, p, radio); Acercar(t.huecoFiera, p, p, radio); }
    }

    static bool Dentro(float2 p, Vector3[] pol)
    {
        bool si = false;
        for (int i = 0, j = pol.Length - 1; i < pol.Length; j = i++)
            if (pol[i].z > p.y != pol[j].z > p.y && p.x < (pol[j].x - pol[i].x) * (p.y - pol[i].z) / (pol[j].z - pol[i].z) + pol[i].x) si = !si;
        return si;
    }

    // Donde se puede construir: entero dentro de una zona del JSON, sin pisar una rampa, un borde ni otra cosa
    public string PorQueNo(float2 p, float radio)
    {
        MapaJson.Zona zona = null;
        foreach (var z in json.zonas_construibles) if (Dentro(p, z.contorno)) zona = z;
        if (zona == null) return "Fuera de la zona de construir";
        for (int i = 0; i < 12; i++)
        {
            math.sincos(i * math.PI / 6f, out float s, out float c);
            if (!Dentro(p + new float2(c, s) * radio, zona.contorno)) return "Se sale de la zona de construir";
        }
        foreach (var r in json.rampas)
        {
            float2 b = XZ(r.abajo), a = XZ(r.arriba), d = math.normalize(a - b);
            float largo = math.dot(p - b, d), lado = math.abs(math.dot(p - b, new float2(-d.y, d.x)));
            if (largo > -radio && largo < math.distance(a, b) + radio && lado < r.ancho / 2f + radio) return "Aquí hay una rampa";
        }
        return t.Hueco(p, true) < radio ? "No cabe: hay algo al lado" : null;
    }

    public void Dispose()
    {
        t.suelo.Dispose(); t.tapa.Dispose(); t.huecoTribu.Dispose(); t.huecoFiera.Dispose(); fijoTribu.Dispose(); fijoFiera.Dispose();
    }
}

// Un «mapa de flechas»: desde cualquier casilla, hacia donde ir. Lo comparten todos los que van al mismo sitio y son igual de anchos.
// Cada campo es un trabajo aparte, para calcular varios a la vez.
public struct Destino { public float2 meta; public float desde, hasta, radio; public bool tribu; public int campo; }

[BurstCompile]
public struct TrabajoCampo : IJobParallelFor
{
    [ReadOnly] public NativeArray<Destino> destinos;
    public Terreno t;
    [NativeDisableParallelForRestriction] public NativeArray<float> lejos;
    [NativeDisableParallelForRestriction] public NativeArray<float2> flecha;

    public void Execute(int cual)
    {
        var q = destinos[cual];
        float2 meta = q.meta;
        float desde = q.desde, hasta = q.hasta, radio = q.radio;   // se llega a una distancia de la meta entre `desde` y `hasta`
        bool tribu = q.tribu;
        int base_ = q.campo * t.ancho * t.alto;                // donde empieza este campo dentro de los arrays
        int w = t.ancho, h = t.alto, n = w * h;
        var libre = new NativeArray<float>(n, Allocator.Temp);
        var sigue = new NativeArray<int>(n, Allocator.Temp);
        var montonD = new NativeList<float>(4096, Allocator.Temp);
        var montonC = new NativeList<int>(4096, Allocator.Temp);
        for (int i = 0; i < n; i++)
        {
            var p = t.Centro(i);
            libre[i] = t.Hueco(p, tribu) - radio;
            lejos[base_ + i] = float.PositiveInfinity;
            flecha[base_ + i] = float2.zero;
            sigue[i] = -1;
            float d = math.distance(p, meta);
            if (libre[i] > 0.05f && d >= desde && d <= hasta) { lejos[base_ + i] = d; Meter(montonD, montonC, d, i); }
        }
        while (montonD.Length > 0)
        {
            float d = montonD[0]; int c = montonC[0];
            Sacar(montonD, montonC);
            if (d > lejos[base_ + c]) continue;
            int x = c % w, z = c / w;
            for (int a = -2; a <= 2; a++)
                for (int b = -2; b <= 2; b++)
                {
                    int aa = math.abs(a), bb = math.abs(b);
                    if (aa + bb == 0 || aa == 2 && bb != 1 || bb == 2 && aa != 1) continue;
                    int u = x + a, v = z + b;
                    if (u < 0 || v < 0 || u >= w || v >= h) continue;
                    int k = v * w + u;
                    if (libre[k] <= 0.05f) continue;
                    if (aa + bb > 1 && math.min(libre[k], libre[c]) < 1.2f && t.Hueco((t.Centro(k) + t.Centro(c)) * 0.5f, tribu) < radio) continue;
                    // Mas caro cerca de la pared: la manada no la roza y los escuadrones van por donde caben de frente
                    float e = d + math.sqrt(a * a + b * b) * (1f + (tribu ? 1f : 0.5f) * math.saturate(1f - libre[k] / (tribu ? 3.5f : 1.5f)));
                    if (e < lejos[base_ + k] - 1e-5f) { lejos[base_ + k] = e; sigue[k] = c; Meter(montonD, montonC, e, k); }
                }
        }
        // La flecha no apunta a la casilla de al lado sino a la mas lejana a la que se va en linea recta: asi no zigzaguean
        for (int i = 0; i < n; i++)
        {
            if (float.IsInfinity(lejos[base_ + i])) continue;
            var p = t.Centro(i);
            int c = i, mejor = -1;
            for (int k = 0; k < 14 && sigue[c] >= 0; k++)
            {
                c = sigue[c];
                if (k > 0 && k % 3 != 0 && sigue[c] >= 0) continue;
                float pide = tribu ? radio + math.clamp(math.min(libre[i], libre[c]) - 0.5f, 0f, 3f) : radio;
                if (mejor >= 0 && !t.Recto(p, t.Centro(c), pide, tribu)) break;
                mejor = c;
            }
            flecha[base_ + i] = math.normalizesafe((mejor >= 0 ? t.Centro(mejor) : meta) - p);
        }
        // Pegado a la pared no cabe nadie: desde ahi, a la casilla buena mas cercana, pero de este lado
        for (int i = 0; i < n; i++)
        {
            if (!float.IsInfinity(lejos[base_ + i])) continue;
            var p = t.Centro(i);
            float cabe = t.Hueco(p, tribu);
            if (cabe < 0.36f) continue;
            cabe = math.clamp(cabe - 0.05f, 0.35f, radio);
            float menos = float.PositiveInfinity; int mejor = -1;
            for (int a = -4; a <= 4; a++) for (int b = -4; b <= 4; b++)
            {
                int u = i % w + a, v = i / w + b;
                if (u < 0 || v < 0 || u >= w || v >= h) continue;
                int k = v * w + u;
                if (libre[k] <= 0.05f) continue;
                float l = lejos[base_ + k] + 1.1f * math.sqrt(a * a + b * b);
                if (l < menos && t.Recto(p, t.Centro(k), cabe, tribu)) { menos = l; mejor = k; }
            }
            if (mejor >= 0) flecha[base_ + i] = math.normalizesafe(t.Centro(mejor) - p);
        }
    }

    static void Meter(NativeList<float> d, NativeList<int> c, float v, int k)
    {
        d.Add(v); c.Add(k);
        int i = d.Length - 1;
        while (i > 0)
        {
            int p = (i - 1) / 2;
            if (d[p] <= v) break;
            d[i] = d[p]; c[i] = c[p]; i = p;
        }
        d[i] = v; c[i] = k;
    }
    static void Sacar(NativeList<float> d, NativeList<int> c)
    {
        int n = d.Length - 1;
        float v = d[n]; int k = c[n];
        d.RemoveAt(n); c.RemoveAt(n);
        if (n == 0) return;
        int i = 0;
        while (true)
        {
            int j = 2 * i + 1;
            if (j >= n) break;
            if (j + 1 < n && d[j + 1] < d[j]) j++;
            if (d[j] >= v) break;
            d[i] = d[j]; c[i] = c[j]; i = j;
        }
        d[i] = v; c[i] = k;
    }
}
