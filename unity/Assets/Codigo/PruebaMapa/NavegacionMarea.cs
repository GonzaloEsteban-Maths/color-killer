using System.Collections.Generic;
using UnityEngine;

// Doble mapa de paso (Bajamar y Pleamar) de 1 m por celda (216 x 144),
// horneado directamente de la geometria real del FBX importado.
// Permite calcular campos de direccion (flow fields) instantaneos para 1000 unidades.
public class NavegacionMarea
{
    public const byte BLOQUEADO = 0;
    public const byte ARENA_BAJA = 1;       // transitable en bajamar, bloqueado en pleamar
    public const byte BASALTO_SECO = 2;     // siempre seco y construible
    public const byte ATALAYA = 3;          // +6 m: solo tribu, construible
    public const byte RAMPA_ANCHA = 4;      // todos: conecta arena baja <-> basalto
    public const byte RAMPA_ATALAYA = 5;    // solo tribu: conecta basalto <-> atalaya
    public const byte ISLOTE_NIDO = 6;      // z = 1.8 m: asoma en pleamar, aislado sin agua baja

    public readonly int ancho, alto;
    public readonly float minX, minZ;
    public readonly float[] alturas;
    public readonly byte[] tipo;
    public readonly bool[] bloqueadoPorTorre;
    public readonly bool[] zonaInundable;
    public bool pleamar;

    // Cola reutilizable para BFS/Dijkstra sin generar basura en memoria
    readonly int[] cola;
    static readonly int[] Dx = { 1, -1, 0, 0, 1, -1, 1, -1 };
    static readonly int[] Dz = { 0, 0, 1, -1, 1, 1, -1, -1 };
    static readonly float[] Coste = { 1f, 1f, 1f, 1f, 1.4142f, 1.4142f, 1.4142f, 1.4142f };

    public NavegacionMarea(Bounds boundsMapa, DatosMapaMarea datos)
    {
        minX = Mathf.Round(boundsMapa.min.x);
        minZ = Mathf.Round(boundsMapa.min.z);
        ancho = Mathf.Max(1, Mathf.RoundToInt(boundsMapa.size.x));
        alto = Mathf.Max(1, Mathf.RoundToInt(boundsMapa.size.z));

        int total = ancho * alto;
        alturas = new float[total];
        tipo = new byte[total];
        bloqueadoPorTorre = new bool[total];
        zonaInundable = new bool[total];
        cola = new int[total * 2];

        HornearDesdeFisica(datos);
    }

    public int Indice(int cx, int cz) => cz * ancho + cx;
    public bool Dentro(int cx, int cz) => cx >= 0 && cx < ancho && cz >= 0 && cz < alto;
    public int CeldaX(float x) => Mathf.Clamp(Mathf.FloorToInt(x - minX), 0, ancho - 1);
    public int CeldaZ(float z) => Mathf.Clamp(Mathf.FloorToInt(z - minZ), 0, alto - 1);
    public Vector2 CentroCelda(int cx, int cz) => new Vector2(minX + cx + 0.5f, minZ + cz + 0.5f);

    void HornearDesdeFisica(DatosMapaMarea datos)
    {
        int mascara = LayerMask.GetMask("Default");
        var hits = new RaycastHit[12];
        var rectsInundables = new List<Rect>();
        foreach (var z in datos.zonasInundables) rectsInundables.Add(datos.AUnityRect(z.rectBlender));

        for (int cz = 0; cz < alto; cz++)
        {
            for (int cx = 0; cx < ancho; cx++)
            {
                int idx = Indice(cx, cz);
                float wx = minX + cx + 0.5f;
                float wz = minZ + cz + 0.5f;
                var origen = new Vector3(wx, 30f, wz);
                int n = Physics.RaycastNonAlloc(origen, Vector3.down, hits, 50f, mascara);
                if (n == 0)
                {
                    alturas[idx] = datos.zMar;
                    tipo[idx] = BLOQUEADO;
                    continue;
                }

                // Elegir el impacto de terreno/rampa mas alto (ignorando hitos, nidos, monolitos, agua, referencias)
                float mejorY = -999f;
                string mejorNom = "";
                bool esRampa = false;
                bool esRampaAtalaya = false;
                for (int i = 0; i < n; i++)
                {
                    var h = hits[i];
                    string nom = h.collider.gameObject.name;
                    bool terreno = nom.StartsWith("LBM_Terreno_") || nom.StartsWith("Terreno_");
                    bool rampa = nom.StartsWith("LBM_Rampa_") || nom.StartsWith("Rampa_");
                    if (!terreno && !rampa) continue;
                    if (h.point.y > mejorY)
                    {
                        mejorY = h.point.y;
                        mejorNom = nom;
                        esRampa = rampa;
                        esRampaAtalaya = rampa && (nom.StartsWith("LBM_Rampa_Atalaya_") || nom.StartsWith("Rampa_Atalaya_"));
                    }
                }

                if (mejorY < -100f)
                {
                    alturas[idx] = datos.zMar;
                    tipo[idx] = BLOQUEADO;
                    continue;
                }

                alturas[idx] = mejorY;
                if (esRampaAtalaya) tipo[idx] = RAMPA_ATALAYA;
                else if (esRampa) tipo[idx] = RAMPA_ANCHA;
                else if (mejorY >= datos.zAcantilados - 0.5f) tipo[idx] = BLOQUEADO;
                else if (mejorY >= datos.zAtalayas - 0.5f) tipo[idx] = ATALAYA;
                else if (mejorY >= datos.zBasalto - 0.5f) tipo[idx] = BASALTO_SECO;
                else if (mejorY >= datos.zIslotesNido - 0.5f) tipo[idx] = ISLOTE_NIDO;
                else if (mejorY >= datos.zArena - 0.5f) tipo[idx] = ARENA_BAJA;
                else tipo[idx] = BLOQUEADO;

                if (tipo[idx] == ARENA_BAJA)
                {
                    var p = new Vector2(wx, wz);
                    foreach (var r in rectsInundables)
                        if (r.Contains(p)) { zonaInundable[idx] = true; break; }
                }
            }
        }
    }

    public bool Transitable(int cx, int cz, bool tribu)
    {
        if (!Dentro(cx, cz)) return false;
        int idx = Indice(cx, cz);
        if (bloqueadoPorTorre[idx]) return false;
        byte t = tipo[idx];
        if (t == BLOQUEADO) return false;
        if (pleamar && t == ARENA_BAJA) return false;
        if (!tribu && (t == ATALAYA || t == RAMPA_ATALAYA)) return false;
        return true;
    }

    public bool TransitableMundo(Vector2 p, bool tribu) => Transitable(CeldaX(p.x), CeldaZ(p.y), tribu);

    public bool PuedeTransitarEntre(int x0, int z0, int x1, int z1, bool tribu)
    {
        if (!Transitable(x1, z1, tribu)) return false;
        // Sin escalones verticales imposibles entre celdas adyacentes
        float y0 = alturas[Indice(x0, z0)];
        float y1 = alturas[Indice(x1, z1)];
        float diff = Mathf.Abs(y1 - y0);
        byte t0 = tipo[Indice(x0, z0)];
        byte t1 = tipo[Indice(x1, z1)];
        bool enRampa = t0 == RAMPA_ANCHA || t1 == RAMPA_ANCHA || t0 == RAMPA_ATALAYA || t1 == RAMPA_ATALAYA;
        if (diff > (enRampa ? 1.6f : 1.0f)) return false;
        // En diagonal, impedir cortar esquinas
        if (x0 != x1 && z0 != z1)
        {
            if (!Transitable(x1, z0, tribu) || !Transitable(x0, z1, tribu)) return false;
        }
        return true;
    }

    public float AlturaMundo(float x, float z)
    {
        int cx = CeldaX(x), cz = CeldaZ(z);
        return alturas[Indice(cx, cz)];
    }

    public byte TipoMundo(float x, float z) => tipo[Indice(CeldaX(x), CeldaZ(z))];

    // 0 = no construible, 1 = seco permanente (+3/+6 m), 2 = arena baja inundable
    public int EstadoConstruible(float x, float z, float radio = 1.6f)
    {
        int x0 = CeldaX(x - radio), x1 = CeldaX(x + radio);
        int z0 = CeldaZ(z - radio), z1 = CeldaZ(z + radio);
        bool hayInundable = false;
        for (int cz = z0; cz <= z1; cz++)
        {
            for (int cx = x0; cx <= x1; cx++)
            {
                int idx = Indice(cx, cz);
                if (bloqueadoPorTorre[idx]) return 0;
                byte t = tipo[idx];
                if (t == BASALTO_SECO || t == ATALAYA) continue;
                if (t == ARENA_BAJA && !pleamar) { hayInundable = true; continue; }
                return 0;
            }
        }
        return hayInundable ? 2 : 1;
    }

    public void MarcarTorre(float x, float z, float radio, bool ocupada)
    {
        int x0 = CeldaX(x - radio), x1 = CeldaX(x + radio);
        int z0 = CeldaZ(z - radio), z1 = CeldaZ(z + radio);
        for (int cz = z0; cz <= z1; cz++)
            for (int cx = x0; cx <= x1; cx++)
                bloqueadoPorTorre[Indice(cx, cz)] = ocupada;
    }

    public bool EstaInundada(Vector2 p)
    {
        if (!pleamar) return false;
        return tipo[Indice(CeldaX(p.x), CeldaZ(p.y))] == ARENA_BAJA;
    }

    // Busca la celda seca mas cercana (para empujar unidades atrapadas en pleamar o destinos invalidos)
    public Vector2 CeldaTransitableCercana(Vector2 p, bool tribu, bool evitarArenaBaja = false)
    {
        int sx = CeldaX(p.x), sz = CeldaZ(p.y);
        bool Vale(int cx, int cz)
        {
            if (!Transitable(cx, cz, tribu)) return false;
            if (evitarArenaBaja && tipo[Indice(cx, cz)] == ARENA_BAJA) return false;
            return true;
        }
        if (Vale(sx, sz)) return p;
        for (int r = 1; r <= 40; r++)
        {
            float mejorD = 1e9f;
            int bx = -1, bz = -1;
            for (int dz = -r; dz <= r; dz++)
            {
                int cz = sz + dz;
                if (cz < 0 || cz >= alto) continue;
                int paso = (dz == -r || dz == r) ? 1 : 2 * r;
                for (int dx = -r; dx <= r; dx += paso)
                {
                    int cx = sx + dx;
                    if (cx < 0 || cx >= ancho) continue;
                    if (!Vale(cx, cz)) continue;
                    float d = dx * dx + dz * dz;
                    if (d < mejorD) { mejorD = d; bx = cx; bz = cz; }
                }
            }
            if (bx >= 0) return CentroCelda(bx, bz);
        }
        return p;
    }

    // Campo de direccion (Flow Field): para un destino dado, calcula distancia y vector de avance en cada celda.
    public class CampoFlujo
    {
        public readonly int ancho, alto;
        public readonly float minX, minZ;
        public readonly float[] dist;
        public readonly Vector2[] dir;
        public Vector2 destino;
        public bool paraTribu;
        public bool enPleamar;

        public CampoFlujo(int ancho, int alto, float minX, float minZ)
        {
            this.ancho = ancho;
            this.alto = alto;
            this.minX = minX;
            this.minZ = minZ;
            dist = new float[ancho * alto];
            dir = new Vector2[ancho * alto];
        }

        public Vector2 Direccion(Vector2 p)
        {
            int cx = Mathf.Clamp(Mathf.FloorToInt(p.x - minX), 0, ancho - 1);
            int cz = Mathf.Clamp(Mathf.FloorToInt(p.y - minZ), 0, alto - 1);
            return dir[cz * ancho + cx];
        }

        public float Distancia(Vector2 p)
        {
            int cx = Mathf.Clamp(Mathf.FloorToInt(p.x - minX), 0, ancho - 1);
            int cz = Mathf.Clamp(Mathf.FloorToInt(p.y - minZ), 0, alto - 1);
            return dist[cz * ancho + cx];
        }
    }

    public CampoFlujo CalcularCampo(Vector2 destinoMundo, bool tribu, CampoFlujo reutilizar = null)
    {
        var campo = reutilizar ?? new CampoFlujo(ancho, alto, minX, minZ);
        Vector2 dest = CeldaTransitableCercana(destinoMundo, tribu);
        campo.destino = dest;
        campo.paraTribu = tribu;
        campo.enPleamar = pleamar;

        int total = ancho * alto;
        for (int i = 0; i < total; i++) { campo.dist[i] = 1e9f; campo.dir[i] = Vector2.zero; }

        int gx = CeldaX(dest.x), gz = CeldaZ(dest.y);
        int gIdx = Indice(gx, gz);
        campo.dist[gIdx] = 0f;

        // Dijkstra ligero con cola circular de refresco (SPFA) — rapidisimo en rejilla 216x144 (~2-4 ms)
        int head = 0, tail = 0, cap = cola.Length;
        cola[tail++] = gIdx;
        while (head != tail)
        {
            int cur = cola[head];
            head = (head + 1) % cap;
            int cx = cur % ancho;
            int cz = cur / ancho;
            float d0 = campo.dist[cur];

            for (int k = 0; k < 8; k++)
            {
                int nx = cx + Dx[k];
                int nz = cz + Dz[k];
                if (!Dentro(nx, nz)) continue;
                int ni = Indice(nx, nz);
                if (!PuedeTransitarEntre(nx, nz, cx, cz, tribu)) continue;
                // Coste extra muy bajo cerca de paredes? No: dejamos coste geometrico puro para rutas limpias
                float nd = d0 + Coste[k];
                if (nd + 0.001f < campo.dist[ni])
                {
                    campo.dist[ni] = nd;
                    cola[tail] = ni;
                    tail = (tail + 1) % cap;
                    if (tail == head) break;
                }
            }
        }

        // Vector de direccion suave hacia el vecino con menor distancia
        for (int cz = 0; cz < alto; cz++)
        {
            for (int cx = 0; cx < ancho; cx++)
            {
                int idx = Indice(cx, cz);
                float best = campo.dist[idx];
                if (best > 1e8f || best < 0.01f) continue;
                int bx = cx, bz = cz;
                for (int k = 0; k < 8; k++)
                {
                    int nx = cx + Dx[k], nz = cz + Dz[k];
                    if (!Dentro(nx, nz)) continue;
                    if (!PuedeTransitarEntre(cx, cz, nx, nz, tribu)) continue;
                    float nd = campo.dist[Indice(nx, nz)];
                    if (nd < best) { best = nd; bx = nx; bz = nz; }
                }
                if (bx != cx || bz != cz)
                    campo.dir[idx] = new Vector2(bx - cx, bz - cz).normalized;
            }
        }
        return campo;
    }

    // Estima el ancho libre perpendicular a la direccion de avance (para comprimir formaciones en pasos estrechos)
    public float AnchoLibre(Vector2 pos, Vector2 forward, bool tribu, float maxLado = 14f)
    {
        if (forward.sqrMagnitude < 1e-4f) return maxLado * 2f;
        var side = new Vector2(-forward.y, forward.x).normalized;
        float posL = 0f, negL = 0f;
        for (float d = 1f; d <= maxLado; d += 1f)
        {
            if (posL == 0f && !TransitableMundo(pos + side * d, tribu)) posL = d;
            if (negL == 0f && !TransitableMundo(pos - side * d, tribu)) negL = d;
            if (posL > 0f && negL > 0f) break;
        }
        if (posL == 0f) posL = maxLado;
        if (negL == 0f) negL = maxLado;
        return posL + negL;
    }
}
