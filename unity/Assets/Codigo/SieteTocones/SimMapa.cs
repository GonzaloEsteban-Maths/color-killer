using System.Collections.Generic;
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;

public enum Especie : byte { Guerrero, Lancero, Raptor, Gallimimus, Triceratops, CuernoRojo, Gigante }

public struct Unidad
{
    public float2 pos, antes, vel, hacia, mirada, real, destino, golpeHacia;
    public float mira, miraAntes, alto;                       // mira: grados, 0 es +Z
    public float vida, vidaMax, dano, pausa, velocidad, carrera, radio, busca, alcance, acelera, ritmo;
    public Especie especie;
    public int escuadron, rival, objetivo, campo, ataques, delante, puesto;
    public bool tribu, viva, atacando, golpeDado, peleando, quieta, atascada, cediendo, corre, embiste, pega;
    public float ataque, espera, repaso, tapada, lenta, rodeo, esperaPaso, turno, llena, lado, sale, sesgo;
    public uint azar;
    public bool Esta => viva && sale <= 0f;
}

public struct Escuadron
{
    public float2 ancla, dir, destino, frente;
    public float2 caminado;                                   // para medir lo que tarda en volver a formar
    public int primero, cuantos, vivos, campo, filas, grupo;  // filas: cuantos van hombro con hombro
    public bool moviendo, ataca, propio, lanceros, parado, recolocar;
    public float ritmo, desorden;
}

// Las reglas de la prueba del mapa, sin dibujo y a 60 pasos por segundo.
// Las fichas salen de docs/valores-del-juego.md, en metros. El movimiento entre la multitud es el de Pelea.cs, repartido entre nucleos:
// cada unidad lee como estaban todas al empezar el paso y solo se escribe a si misma.
public class SimMapa : System.IDisposable
{
    public const float Paso = 1f / 60f, AtaqueDura = 0.60f, AtaqueGolpe = 0.30f;
    public const int Nadie = -1, Hoguera = -2, PrimeraTorre = -10;  // las torres son -10, -11...
    public const int Campos = 20, CamposFiera = 4;
    public const float RadioHoguera = 4f, RadioTorre = 14f / 12f, Ancho = 9f;
    public static readonly float[] RadiosFiera = { 14f / 12f, 2.5f, 37f / 12f, 56f / 12f };

    public class Torre { public float2 pos; public float vida = 300f, espera; }
    public struct Proyectil { public float2 de, a; public float altoDe, altoA, va, dura, dano; public int objetivo; }
    public struct Suceso { public bool muerte; public int quien, aQuien; public float2 hacia; }
    public enum Fase { Elegir, Preparacion, Combate, Victoria, Derrota, Carga }
    public class Tocon { public int cargas; public bool prendido, gastado; public float prendiendo; }

    public readonly MapaDatos mapa;
    public NativeArray<Unidad> u;
    NativeArray<Unidad> leidas;
    public NativeArray<Escuadron> esc;
    public int cuantas, escuadrones;
    NativeArray<float> lejos;
    NativeArray<float2> flecha;
    readonly float2[] metaCampo = new float2[Campos];
    readonly int[] usoCampo = new int[Campos];
    int turnoCampo = CamposFiera;
    NativeArray<int> primera, siguiente;
    NativeList<Suceso> golpes;
    public readonly List<Suceso> sucesos = new List<Suceso>();
    public readonly List<Torre> torres = new List<Torre>();
    public readonly List<Proyectil> proyectiles = new List<Proyectil>();
    public Tocon[] tocones;
    public int hogar = -1, oleada, paso, torresLibres, sinBrasa, prendidoEnOleada = -1, grupos, gigantesLlegados;
    public float vidaHoguera, vidaMaxHoguera, esperaHoguera, duracionOleada;
    public int enemigos = 1;                                  // cuantas veces mas enemigos, para probar el mapa con presion
    public bool hayBrasa = true;
    public Fase fase = Fase.Elegir;
    public readonly List<int> entradasOleada = new List<int>();
    public int vivosTribu, vivosFieras;
    Unity.Mathematics.Random azar;

    public const int Oleadas = 6;

    public SimMapa(MapaDatos mapa, uint semilla = 1)
    {
        this.mapa = mapa;
        azar = new Unity.Mathematics.Random(math.max(1u, semilla * 7919u));
        int n = mapa.t.ancho * mapa.t.alto;
        u = new NativeArray<Unidad>(1600, Allocator.Persistent);
        leidas = new NativeArray<Unidad>(1600, Allocator.Persistent);
        esc = new NativeArray<Escuadron>(320, Allocator.Persistent);
        lejos = new NativeArray<float>(n * Campos, Allocator.Persistent);
        flecha = new NativeArray<float2>(n * Campos, Allocator.Persistent);
        primera = new NativeArray<int>(Rejilla.Ancho * Rejilla.Alto, Allocator.Persistent);
        siguiente = new NativeArray<int>(1600, Allocator.Persistent);
        golpes = new NativeList<Suceso>(2048, Allocator.Persistent);
        mapa.PonerTorres(new List<float2>(), 0f);
        tocones = new Tocon[mapa.json.bases.Length];
        for (int i = 0; i < tocones.Length; i++) tocones[i] = new Tocon { cargas = mapa.json.bases[i].cargas_ambar };
    }

    public void Dispose()
    {
        u.Dispose(); leidas.Dispose(); esc.Dispose(); lejos.Dispose(); flecha.Dispose(); primera.Dispose(); siguiente.Dispose(); golpes.Dispose();
    }

    public float2 PosBase(int i) => MapaDatos.XZ(mapa.json.bases[i].posicion);
    public float2 PosHogar => PosBase(hogar);

    // ------------------------------------------------------------ fichas
    public static Unidad Ficha(Especie e)
    {
        var f = new Unidad { especie = e, pausa = 1f, alcance = 0f, acelera = 6f, busca = 20f, viva = true, rival = Nadie, objetivo = Nadie, delante = Nadie, escuadron = -1, turno = 1f, quieta = true, ritmo = 1f };
        const float Correr = 100f / 12f;                      // el ritmo de Selva 2, con el que se diseno el mapa
        switch (e)
        {
            case Especie.Guerrero: f.tribu = true; f.vida = 110; f.dano = 15; f.velocidad = f.carrera = 2f; f.radio = 9f / 12f; f.busca = 12f; f.acelera = 12f; break;
            case Especie.Lancero: f.tribu = true; f.vida = 60; f.dano = 20; f.pausa = 1.5f; f.velocidad = f.carrera = 2f; f.radio = 9f / 12f; f.busca = 8f; f.alcance = 8f; f.acelera = 12f; break;
            case Especie.Raptor: f.vida = 70; f.dano = 10; f.velocidad = 2.5f; f.carrera = Correr; f.radio = 14f / 12f; break;
            case Especie.Gallimimus: f.vida = 45; f.dano = 10; f.velocidad = 4.5f; f.carrera = 135f / 12f; f.radio = 14f / 12f; f.busca = 3f; break;
            case Especie.Triceratops: f.vida = 400; f.dano = 25; f.velocidad = 1.2f; f.carrera = Correr; f.radio = 2.5f; f.embiste = true; f.campo = 1; break;
            case Especie.CuernoRojo: f.vida = 800; f.dano = 25; f.velocidad = 1.2f; f.carrera = Correr; f.radio = 37f / 12f; f.embiste = true; f.campo = 2; break;
            case Especie.Gigante: f.vida = 8000; f.dano = 60; f.velocidad = 1.2f; f.carrera = Correr; f.radio = 56f / 12f; f.campo = 3; break;
        }
        f.vidaMax = f.vida;
        return f;
    }

    public int Poner(Especie e, float2 pos, float2 dir, float sale = 0f)
    {
        if (cuantas == u.Length) return -1;
        var f = Ficha(e);
        f.pos = f.antes = f.destino = pos;
        f.mirada = dir; f.mira = f.miraAntes = Angulo(dir);
        f.azar = azar.NextUInt(1, uint.MaxValue);
        f.repaso = azar.NextFloat(0f, 0.15f); f.espera = azar.NextFloat(0f, 0.25f);
        f.sesgo = azar.NextFloat(-1f, 1f);
        f.sale = sale;
        f.alto = mapa.t.Altura(pos);
        u[cuantas] = f;
        return cuantas++;
    }

    public int PonerEscuadron(Especie e, int cuantos, float2 pos, float2 dir)
    {
        var s = new Escuadron { ancla = pos, destino = pos, dir = dir, frente = dir, primero = cuantas, cuantos = cuantos, vivos = cuantos, campo = -1, filas = cuantos, lanceros = e == Especie.Lancero, ritmo = 2.7f, recolocar = true, grupo = -1 };
        for (int i = 0; i < cuantos; i++)
        {
            int k = Poner(e, pos + new float2(-dir.y, dir.x) * ((i - (cuantos - 1) / 2f) * 1.7f), dir);
            if (k < 0) return -1;
            var x = u[k]; x.escuadron = escuadrones; u[k] = x;
        }
        esc[escuadrones] = s;
        return escuadrones++;
    }

    public static float Angulo(float2 d) => math.degrees(math.atan2(d.x, d.y));

    // ------------------------------------------------------------ caminos
    void Calcular(int c, float2 meta, float desde, float hasta, float radio, bool tribu)
    {
        pendientes.Add(new Destino { meta = meta, desde = desde, hasta = hasta, radio = radio, tribu = tribu, campo = c });
        metaCampo[c] = meta;
    }
    readonly List<Destino> pendientes = new List<Destino>();
    void Resolver()
    {
        var d = new NativeArray<Destino>(pendientes.ToArray(), Allocator.TempJob);
        new TrabajoCampo { t = mapa.t, destinos = d, lejos = lejos, flecha = flecha }.Schedule(d.Length, 1).Complete();
        d.Dispose();
        pendientes.Clear();
    }
    void PedirHogar() { for (int i = 0; i < CamposFiera; i++) Calcular(i, PosHogar, RadioHoguera, RadioHoguera + RadiosFiera[i] + 1.6f, RadiosFiera[i], false); }

    public void CaminosAlHogar()
    {
        PedirHogar();
        Resolver();
    }

    // Metros que faltan por ese campo
    public float Falta(int campo, float2 p) => lejos[campo * mapa.t.ancho * mapa.t.alto + mapa.t.Casilla(p)];
    public float2 Flecha(int campo, float2 p) => flecha[campo * mapa.t.ancho * mapa.t.alto + mapa.t.Casilla(p)];

    int CampoPara(float2 meta)
    {
        for (int i = CamposFiera; i < Campos; i++) if (usoCampo[i] > 0 && math.distance(metaCampo[i], meta) < 0.5f) return i;
        int c = -1;
        for (int k = 0; k < Campos - CamposFiera && c < 0; k++)
        {
            int i = CamposFiera + (turnoCampo - CamposFiera + k) % (Campos - CamposFiera);
            bool libre = true;
            for (int e = 0; e < escuadrones; e++) if (esc[e].campo == i && esc[e].vivos > 0 && (esc[e].moviendo || esc[e].desorden > 1f)) libre = false;
            if (libre) c = i;
        }
        if (c < 0) c = turnoCampo;                            // todos ocupados: se pisa el mas viejo y los suyos van rectos
        for (int e = 0; e < escuadrones; e++) if (esc[e].campo == c) { var s = esc[e]; s.campo = -1; esc[e] = s; }
        turnoCampo = CamposFiera + (c + 1 - CamposFiera) % (Campos - CamposFiera);
        Calcular(c, meta, 0f, 1.2f, 0.8f, true);
        Resolver();
        usoCampo[c] = 1;
        return c;
    }

    // ------------------------------------------------------------ ordenes
    public void Mandar(List<int> cuales, float2 clic, bool ataca)
    {
        cuales = cuales.FindAll(e => esc[e].vivos > 0);
        if (cuales.Count == 0) return;
        // Si se pulsa en una pared, al sitio libre mas cercano
        var meta = Hueco(clic, 1.5f, -1, clic, null);
        int campo = CampoPara(meta);
        var centro = float2.zero;
        foreach (int e in cuales) centro += Centro(e);
        centro /= cuales.Count;
        var dir = math.normalizesafe(meta - centro, new float2(0f, 1f));
        var lado = new float2(dir.y, -dir.x);
        // Muro: dos escuadrones de frente; con muchos, mas
        int porFila = cuales.Count == 1 ? 1 : math.max(2, (int)math.ceil(math.sqrt(cuales.Count * 0.6f)));
        var puestos = new List<float2>();
        cuales.Sort((a, b) => esc[a].lanceros != esc[b].lanceros ? (esc[a].lanceros ? 1 : -1) : math.dot(Centro(b) - centro, dir).CompareTo(math.dot(Centro(a) - centro, dir)));
        for (int i = 0; i < cuales.Count; i += porFila)
        {
            int n = math.min(porFila, cuales.Count - i);
            var fila = cuales.GetRange(i, n);
            fila.Sort((a, b) => math.dot(Centro(a) - centro, lado).CompareTo(math.dot(Centro(b) - centro, lado)));
            for (int k = 0; k < n; k++)
            {
                var quiere = meta + lado * ((k - (n - 1) / 2f) * 9f) - dir * (i / porFila * 3.4f);
                var puesto = cuales.Count == 1 ? meta : Hueco(quiere, 2.6f, campo, meta, puestos, dir);
                puestos.Add(puesto);
                var s = esc[fila[k]];
                s.destino = puesto; s.frente = dir; s.campo = campo; s.moviendo = true; s.ataca = ataca; s.parado = false; s.recolocar = true; s.propio = false; s.grupo = grupos;
                // El ancla sale de donde esta la tropa: asi empiezan a andar todos a la vez
                s.ancla = Centro(fila[k]);
                if (mapa.t.Hueco(s.ancla, true) < 0.8f) s.ancla = Hueco(s.ancla, 0.8f, -1, s.ancla, null);
                esc[fila[k]] = s;
            }
        }
        grupos++;
    }

    public float2 Centro(int e)
    {
        var s = esc[e];
        var c = float2.zero; int n = 0;
        for (int i = s.primero; i < s.primero + s.cuantos; i++) if (u[i].viva) { c += u[i].pos; n++; }
        return n > 0 ? c / n : s.ancla;
    }

    // El sitio libre mas cercano. Con campo, uno al que se llegue sin dar un rodeo desde la meta
    float2 Hueco(float2 p, float hueco, int campo, float2 meta, List<float2> ocupados, float2 dir = default)
    {
        var limite = new float2(mapa.t.ancho, mapa.t.alto) * 0.5f - 1f;
        for (float r = 0f; r < 60f; r += 0.8f)
        {
            int n = math.max(1, (int)(r * 5f));
            for (int i = 0; i < n; i++)
            {
                math.sincos(i * math.PI2 / n, out float s, out float c);
                var q = p + new float2(c, s) * r;
                if (math.any(math.abs(q) > limite) || mapa.t.Hueco(q, true) < hueco) continue;
                if (campo >= 0 && !(Falta(campo, q) < math.distance(q, meta) * 1.5f + 5f)) continue;
                if (ocupados != null && ocupados.Exists(o => math.abs(math.dot(q - o, dir)) < 3f && math.abs(math.dot(q - o, new float2(dir.y, -dir.x))) < 8f)) continue;
                return q;
            }
        }
        return meta;
    }

    // ------------------------------------------------------------ partida
    public void Empezar(int toconInicial)
    {
        hogar = toconInicial;
        tocones[hogar].prendido = true;
        vidaHoguera = vidaMaxHoguera = 1800f;
        torresLibres = 2;
        fase = Fase.Preparacion;
        CaminosAlHogar();
        for (int i = 0; i < 6; i++) PonerEscuadron(Especie.Guerrero, 5, PuestoInicial(i), new float2(0f, -1f));
        for (int i = 6; i < 8; i++) PonerEscuadron(Especie.Lancero, 3, PuestoInicial(i), new float2(0f, -1f));
        SortearOleada();
        Contar();
    }

    // Alrededor de la hoguera, en los angulos donde quepan
    float2 PuestoInicial(int i)
    {
        math.sincos(i * math.PI2 / 8f + 0.4f, out float s, out float c);
        return Hueco(PosHogar + new float2(c, s) * 11f, 2f, -1, PosHogar + new float2(0f, -7f), null);
    }

    static readonly int[] Caminos = { 1, 1, 2, 1, 2, 2 };
    void SortearOleada()
    {
        entradasOleada.Clear();
        var validas = new List<string>(mapa.json.bases[hogar].entradas_validas);
        for (int i = 0; i < Caminos[math.min(oleada, Oleadas - 1)] && validas.Count > 0; i++)
        {
            int k = azar.NextInt(validas.Count);
            entradasOleada.Add(mapa.entradas[validas[k]]);
            validas.RemoveAt(k);
        }
    }

    public void LanzarOleada()
    {
        if (fase != Fase.Preparacion) return;
        fase = Fase.Combate;
        duracionOleada = 0f;
        prendidoEnOleada = -1;
        // Cada combate gasta un ambar. Sin ambar, la hoguera no dispara y aguanta menos
        hayBrasa = tocones[hogar].cargas > 0;
        if (hayBrasa) tocones[hogar].cargas--;
        else { sinBrasa++; vidaMaxHoguera = sinBrasa == 1 ? 900f : 450f; vidaHoguera = math.min(vidaHoguera, vidaMaxHoguera); }
        switch (oleada)
        {
            case 0: Manada(Especie.Raptor, 8, 0.24f); break;
            case 1: Manada(Especie.Raptor, 14, 0.24f); break;
            case 2: Manada(Especie.Raptor, 20, 0.24f); break;
            case 3: Manada(Especie.Raptor, 18, 0.24f); Manada(Especie.Triceratops, 3, 0.52f); break;
            case 4: Manada(Especie.Raptor, 50, 0.2f); Manada(Especie.Gallimimus, 30, 0.33f); break;
            default: Manada(Especie.Raptor, 24, 0.24f); Manada(Especie.Triceratops, 3, 0.52f); Manada(Especie.CuernoRojo, 1, 1f, 3f); break;
        }
    }

    // Repartidos entre las entradas de la oleada, en columnas
    void Manada(Especie e, int cuantos, float cada, float tarda = 0f)
    {
        if (e != Especie.CuernoRojo) { cuantos *= enemigos; cada /= enemigos; }
        int caminos = entradasOleada.Count, columnas = e == Especie.Raptor || e == Especie.Gallimimus ? 5 : 2;
        for (int i = 0; i < cuantos; i++)
        {
            int orden = i / caminos;
            Soltar(e, entradasOleada[i % caminos], cuantos == 1 ? 0f : (orden % columnas - (columnas - 1) / 2f) * (columnas == 5 ? 1.7f * 1.6f : 6f), tarda + i * cada);
        }
    }

    public int Soltar(Especie e, int entrada, float lado, float tarda)
    {
        float2 p = MapaDatos.XZ(mapa.json.entradas[entrada].posicion), limite = new float2(mapa.t.ancho, mapa.t.alto) * 0.5f - 0.5f;
        bool vertical = math.abs(p.y) > limite.y;
        var dir = vertical ? new float2(0f, -math.sign(p.y)) : new float2(-math.sign(p.x), 0f);
        p += vertical ? new float2(lado, 0f) : new float2(0f, lado);
        return Poner(e, math.clamp(p, -limite, limite), dir, tarda + 0.001f);
    }

    void AcabarOleada()
    {
        oleada++;
        if (oleada >= Oleadas) { fase = Fase.Victoria; return; }
        fase = Fase.Preparacion;
        torresLibres++;
        // Las bajas vuelven junto a la hoguera: aqui no hay chozas ni carne
        for (int e = 0; e < escuadrones; e++)
        {
            var s = esc[e];
            if (s.vivos == 0) { s.ancla = s.destino = PuestoInicial(e); s.moviendo = false; }
            for (int i = s.primero; i < s.primero + s.cuantos; i++)
            {
                var x = u[i];
                x.vida = x.vidaMax; x.rival = x.objetivo = Nadie;
                if (!x.viva)
                {
                    x.viva = true; x.pos = x.antes = s.ancla + new float2(-s.dir.y, s.dir.x) * ((i - s.primero - (s.cuantos - 1) / 2f) * 0.9f);
                    if (mapa.t.Hueco(x.pos, true) < 0.7f) x.pos = x.antes = s.ancla;
                    x.vel = float2.zero; x.atacando = x.peleando = x.atascada = false; x.tapada = x.lenta = x.llena = 0f;
                }
                u[i] = x;
            }
            s.vivos = s.cuantos; s.recolocar = true;
            esc[e] = s;
        }
        QuitarFieras();
        SortearOleada();
    }

    void QuitarFieras()
    {
        // Las fieras siempre van detras de la tribu en la lista
        int n = 0;
        while (n < cuantas && u[n].tribu) n++;
        cuantas = n;
        proyectiles.Clear();
        for (int i = 0; i < cuantas; i++) { var x = u[i]; x.rival = x.objetivo = x.delante = Nadie; x.peleando = false; u[i] = x; }
    }

    public bool PuedeMudarse(int i) => fase == Fase.Preparacion && i != hogar && tocones[i].prendido && !tocones[i].gastado;
    public void Mudar(int i)
    {
        if (!PuedeMudarse(i)) return;
        tocones[hogar].gastado = true;
        hogar = i;
        if (tocones[i].cargas > 0) { sinBrasa = 0; vidaMaxHoguera = 1800f; }
        CaminosAlHogar();
        SortearOleada();
    }

    public string PonerTorre(float2 p)
    {
        if (fase != Fase.Preparacion && fase != Fase.Combate) return "Ahora no se puede";
        if (torresLibres <= 0) return "No quedan torres: llega otra al superar la oleada";
        string no = mapa.PorQueNo(p, RadioTorre);
        if (no != null) return no;
        for (int i = 0; i < cuantas; i++) if (u[i].Esta && math.distance(u[i].pos, p) < u[i].radio * 0.75f + RadioTorre) return "Hay alguien encima";
        torres.Add(new Torre { pos = p });
        RehacerTorres();
        foreach (var e in mapa.json.bases[hogar].entradas_validas)
            if (float.IsInfinity(Falta(2, MapaDatos.XZ(mapa.json.entradas[mapa.entradas[e]].posicion))))
            {
                torres.RemoveAt(torres.Count - 1);
                RehacerTorres();
                return "Cerraría el paso del todo";
            }
        torresLibres--;
        return null;
    }

    public bool QuitarTorre(float2 p)
    {
        int i = torres.FindIndex(t => t.vida > 0f && math.distance(t.pos, p) < 2f);
        if (i < 0 || fase != Fase.Preparacion) return false;
        torres.RemoveAt(i);
        torresLibres++;
        RehacerTorres();
        return true;
    }

    void RehacerTorres()
    {
        var sitios = new List<float2>();
        foreach (var t in torres) if (t.vida > 0f) sitios.Add(t.pos);
        mapa.PonerTorres(sitios, RadioTorre);
        PedirHogar();
        for (int i = CamposFiera; i < Campos; i++)
        {
            bool usado = false;
            for (int e = 0; e < escuadrones; e++) usado |= esc[e].campo == i && esc[e].vivos > 0;
            if (usado) Calcular(i, metaCampo[i], 0f, 1.2f, 0.8f, true); else usoCampo[i] = 0;
        }
        Resolver();
    }

    // ------------------------------------------------------------ prueba de carga: todos andando sin parar y sin pelear
    public void EmpezarCarga(int total)
    {
        fase = Fase.Carga;
        cuantas = escuadrones = 0;
        torres.Clear(); proyectiles.Clear();
        if (hogar < 0) hogar = System.Array.FindIndex(mapa.json.bases, b => b.id == "plaza");
        RehacerTorres();
        int tribu = total / 10 * 5, tri = math.max(1, total / 50), galli = total / 10, raptor = total - tribu - tri - galli;
        for (int i = 0; i < tribu / 5; i++)
        {
            var b = PosBase(i % 7);
            math.sincos(i * 2.4f, out float s, out float c);
            PonerEscuadron(Especie.Guerrero, 5, Hueco(b + new float2(c, s) * (8f + i % 5 * 2f), 1.5f, -1, b + new float2(0f, -6f), null), new float2(0f, 1f));
        }
        int k = 0;
        void Fieras(Especie e, int n) { for (int i = 0; i < n; i++, k++) Repartida(Soltar(e, k % mapa.json.entradas.Length, 0f, 0f), true); }
        Fieras(Especie.Triceratops, tri); Fieras(Especie.Gallimimus, galli); Fieras(Especie.Raptor, raptor);
        MandarCarga();
        Contar();
    }

    // Ya por el camino y no todas en la entrada
    void Repartida(int i, bool lejosTambien)
    {
        var x = u[i];
        for (int k = 0; k < 400; k++)
        {
            var p = azar.NextFloat2(new float2(-140f, -122f), new float2(140f, 122f));
            if (!(Falta(x.campo, p) < 1e6f) || Falta(x.campo, p) < 30f || mapa.t.Hueco(p, false) < x.radio) continue;
            x.pos = x.antes = p; x.alto = mapa.t.Altura(p); break;
        }
        u[i] = x;
    }

    void MandarCarga()
    {
        var b = new List<int>[7];
        for (int i = 0; i < 7; i++) b[i] = new List<int>();
        for (int e = 0; e < escuadrones; e++) if (!esc[e].moviendo) b[azar.NextInt(7)].Add(e);
        for (int i = 0; i < 7; i++) if (b[i].Count > 0) Mandar(b[i], PosBase(i) + new float2(0f, -7f), false);
    }

    // ------------------------------------------------------------ un paso
    public void Avanzar()
    {
        paso++;
        sucesos.Clear();
        if (fase == Fase.Elegir || fase == Fase.Victoria || fase == Fase.Derrota) { Quietos(); return; }
        var h = new Preparar { u = u, esc = esc, cuantas = cuantas, escuadrones = escuadrones, primera = primera, siguiente = siguiente, t = mapa.t, flecha = flecha, lejos = lejos, rapido = fase == Fase.Combate ? 1.35f : 3f, leidas = leidas, maximo = new NativeReference<float>(Allocator.TempJob) };
        h.Run();
        float maximo = h.maximo.Value;
        h.maximo.Dispose();
        var torresAhora = new NativeArray<float2>(torres.Count, Allocator.TempJob);
        for (int i = 0; i < torres.Count; i++) torresAhora[i] = torres[i].vida > 0f ? torres[i].pos : new float2(1e5f, 1e5f);
        new Mover
        {
            leidas = leidas, u = u, esc = esc, primera = primera, siguiente = siguiente, t = mapa.t, flecha = flecha, lejos = lejos, torres = torresAhora,
            hogar = PosHogar, maximo = maximo, paz = fase == Fase.Carga,
        }.Schedule(cuantas, 16).Complete();
        torresAhora.Dispose();
        golpes.Clear();
        new Golpear { u = u, cuantas = cuantas, golpes = golpes, esc = esc }.Run();
        Edificios();
        foreach (var g in golpes)
        {
            if (g.aQuien >= 0) { sucesos.Add(g); continue; }
            float dano = u[g.quien].dano;
            if (g.aQuien == Hoguera) vidaHoguera -= dano;
            else
            {
                int t = PrimeraTorre - g.aQuien;
                if (t < torres.Count && torres[t].vida > 0f && (torres[t].vida -= dano) <= 0f) RehacerTorres();
            }
        }
        foreach (var s in sucesos) if (!s.muerte && u[s.quien].especie == Especie.Lancero) Lanzar(u[s.quien].pos, u[s.quien].alto + 1.4f, s.aQuien, 0f);
        // El gigante solo sirve para probar los pasos: llega a la hoguera y desaparece
        for (int i = 0; i < cuantas; i++) if (u[i].especie == Especie.Gigante && u[i].viva && math.distance(u[i].pos, PosHogar) < u[i].radio + RadioHoguera + 1.6f) { var x = u[i]; x.viva = false; u[i] = x; gigantesLlegados++; }
        Contar();
        if (paso % 30 == 0 && fase != Fase.Carga) Rezagados();
        if (fase == Fase.Carga) { Vueltas(); return; }
        if (fase == Fase.Combate)
        {
            duracionOleada += Paso;
            Prender();
            if (vidaHoguera <= 0f) { vidaHoguera = 0f; fase = Fase.Derrota; }
            else if (vivosFieras == 0) AcabarOleada();
        }
    }

    // Si alguien se queda al otro lado de algo, su escuadron pide un camino hasta su propio sitio
    void Rezagados()
    {
        for (int e = 0; e < escuadrones; e++)
        {
            var s = esc[e];
            if (s.moviendo || s.propio || s.vivos == 0 || s.desorden < 0.8f) continue;
            bool pelea = false;
            for (int i = s.primero; i < s.primero + s.cuantos; i++) pelea |= u[i].rival != Nadie;
            if (pelea) continue;
            int c = CampoPara(s.ancla);
            s = esc[e]; s.campo = c; s.propio = true; esc[e] = s;
            return;
        }
    }

    void Quietos() { for (int i = 0; i < cuantas; i++) { var x = u[i]; x.antes = x.pos; x.miraAntes = x.mira; x.vel = float2.zero; u[i] = x; } }

    void Contar()
    {
        vivosTribu = vivosFieras = 0;
        for (int i = 0; i < cuantas; i++) if (u[i].viva) { if (u[i].tribu) vivosTribu++; else vivosFieras++; }
    }

    void Vueltas()
    {
        for (int i = 0; i < cuantas; i++)
            if (!u[i].tribu && Falta(u[i].campo, u[i].pos) < 14f)
            {
                var x = u[i];
                var e = MapaDatos.XZ(mapa.json.entradas[azar.NextInt(mapa.json.entradas.Length)].posicion);
                x.pos = x.antes = math.clamp(e + azar.NextFloat2(-5f, 5f), new float2(-143f, -125f), new float2(143f, 125f));
                u[i] = x;
            }
        if (paso % 20 == 0) MandarCarga();
    }

    // Un escuadron junto a un hogar apagado, sin enemigos a menos de un ancho, lo prende en 20 segundos. Solo uno por oleada.
    public const float Prendido = 20f;
    void Prender()
    {
        if (prendidoEnOleada >= 0) return;
        for (int b = 0; b < tocones.Length; b++)
        {
            if (tocones[b].prendido || tocones[b].gastado) continue;
            var p = PosBase(b);
            bool alguien = false;
            for (int e = 0; e < escuadrones && !alguien; e++) alguien = esc[e].vivos > 0 && !esc[e].moviendo && math.distance(Centro(e), p) < Ancho && math.abs(mapa.t.Altura(Centro(e)) - mapa.json.bases[b].posicion.y) < 1f;
            if (!alguien) continue;
            bool enemigo = false;
            for (int i = 0; i < cuantas && !enemigo; i++) enemigo = !u[i].tribu && u[i].Esta && math.distance(u[i].pos, p) < Ancho;
            if (enemigo) continue;
            tocones[b].prendiendo += Paso;
            if (tocones[b].prendiendo >= Prendido) { tocones[b].prendido = true; prendidoEnOleada = b; return; }
        }
    }

    // La hoguera y las torres disparan, y su dano llega con el proyectil
    void Edificios()
    {
        if (fase == Fase.Combate)
        {
            esperaHoguera -= Paso;
            if (hayBrasa && esperaHoguera <= 0f) { esperaHoguera = Disparar(PosHogar, mapa.json.bases[hogar].posicion.y + 4f, 17f, 20f) ? 1f : 0.15f; }
            foreach (var t in torres)
            {
                if (t.vida <= 0f || (t.espera -= Paso) > 0f) continue;
                t.espera = Disparar(t.pos, mapa.t.Altura(t.pos) + 4f, 14f, 18f) ? 1.5f : 0.15f;
            }
        }
        for (int i = proyectiles.Count - 1; i >= 0; i--)
        {
            var p = proyectiles[i];
            if (p.objetivo < cuantas && u[p.objetivo].viva) { p.a = u[p.objetivo].pos; p.altoA = u[p.objetivo].alto + 1f; }
            p.va += Paso;
            if (p.va < p.dura) { proyectiles[i] = p; continue; }
            proyectiles.RemoveAt(i);
            if (p.dano <= 0f || p.objetivo >= cuantas || !u[p.objetivo].viva) continue;
            var x = u[p.objetivo];
            x.vida -= p.dano;
            if (x.vida <= 0f) { x.vida = 0f; x.viva = false; sucesos.Add(new Suceso { muerte = true, quien = -1, aQuien = p.objetivo, hacia = math.normalizesafe(p.a - p.de) }); }
            u[p.objetivo] = x;
        }
    }

    bool Disparar(float2 de, float alto, float alcance, float dano)
    {
        int mejor = -1; float cerca = alcance * alcance;
        for (int i = 0; i < cuantas; i++)
        {
            if (u[i].tribu || !u[i].Esta) continue;
            float d = math.distancesq(u[i].pos, de);
            if (d < cerca && mapa.t.Ve(de, alto, u[i].pos, u[i].alto + 1f)) { cerca = d; mejor = i; }
        }
        if (mejor >= 0) Lanzar(de, alto, mejor, dano);
        return mejor >= 0;
    }

    void Lanzar(float2 de, float alto, int a, float dano) =>
        proyectiles.Add(new Proyectil { de = de, a = u[a].pos, altoDe = alto, altoA = u[a].alto + 1f, dura = math.max(0.05f, math.distance(de, u[a].pos) / 25f), dano = dano, objetivo = a });

    public ulong Huella()
    {
        ulong h = 14695981039346656037UL;
        for (int i = 0; i < cuantas; i++) { h = (h ^ math.asuint(u[i].pos.x)) * 1099511628211UL; h = (h ^ math.asuint(u[i].pos.y)) * 1099511628211UL; h = (h ^ math.asuint(u[i].vida)) * 1099511628211UL; }
        return h;
    }
}

public static class Rejilla
{
    public const float Lado = 2.5f;
    public const int Ancho = 116, Alto = 102;                 // 290 x 255 m: cabe el mapa entero
    public static int X(float v) => math.clamp((int)math.floor(v / Lado) + Ancho / 2, 0, Ancho - 1);
    public static int Z(float v) => math.clamp((int)math.floor(v / Lado) + Alto / 2, 0, Alto - 1);
}

// Mueve las anclas de los escuadrones, da a cada uno su puesto y anota quien esta cerca de quien
[BurstCompile]
struct Preparar : IJob
{
    public NativeArray<Unidad> u, leidas;
    public NativeArray<Escuadron> esc;
    public NativeArray<int> primera, siguiente;
    [ReadOnly] public Terreno t;
    [ReadOnly] public NativeArray<float2> flecha;
    [ReadOnly] public NativeArray<float> lejos;
    public NativeReference<float> maximo;
    public int cuantas, escuadrones;
    public float rapido;
    const float Paso = SimMapa.Paso, Sitio = 1.7f;            // metros de hombro a hombro

    public void Execute()
    {
        for (int i = 0; i < primera.Length; i++) primera[i] = -1;
        float m = 0.75f;
        for (int i = cuantas - 1; i >= 0; i--)
        {
            var x = u[i];
            x.antes = x.pos; x.miraAntes = x.mira; x.pega = false;
            if (x.viva && x.sale > 0f) x.sale -= Paso;
            if (x.Esta)
            {
                int c = Rejilla.Z(x.pos.y) * Rejilla.Ancho + Rejilla.X(x.pos.x);
                siguiente[i] = primera[c]; primera[c] = i;
                m = math.max(m, x.radio);
            }
            u[i] = x;
        }
        maximo.Value = m;
        for (int e = 0; e < escuadrones; e++) Escuadra(e);
        NativeArray<Unidad>.Copy(u, leidas, cuantas);
    }

    void Escuadra(int e)
    {
        var s = esc[e];
        int vivos = 0; bool pelea = false; float desorden = 0f;
        for (int i = s.primero; i < s.primero + s.cuantos; i++)
        {
            if (!u[i].viva) continue;
            vivos++;
            pelea |= u[i].rival != SimMapa.Nadie;
            desorden += math.distance(u[i].pos, u[i].destino);
        }
        if (vivos != s.vivos) s.recolocar = true;
        s.vivos = vivos;
        if (vivos == 0) { s.moviendo = false; esc[e] = s; return; }
        s.desorden = desorden / vivos;
        float2 dir = s.dir;
        if (s.moviendo)
        {
            s.parado = s.ataca && pelea;
            float ritmo = 2f * rapido;
            float falta = math.distance(s.ancla, s.destino);
            bool recto = falta < 25f && t.Recto(s.ancla, s.destino, math.clamp(math.min(t.Hueco(s.ancla, true), t.Hueco(s.destino, true)) - 0.3f, 0.8f, 4f), true) || falta < 14f && t.Recto(s.ancla, s.destino, 0.8f, true);
            // Al final del camino y sin paso hasta su sitio: se queda donde esta
            if (!recto && s.campo >= 0 && lejos[s.campo * t.ancho * t.alto + t.Casilla(s.ancla)] < 1.5f) { s.destino = s.ancla; falta = 0f; }
            float2 rumbo = recto || s.campo < 0 ? math.normalizesafe(s.destino - s.ancla) : t.Flecha(flecha, s.campo, s.ancla, true);
            if (math.all(rumbo == 0f)) rumbo = math.normalizesafe(s.destino - s.ancla);
            // Las anclas del mismo grupo van a la par y no una encima de otra
            float2 aparta = float2.zero; float freno = 1f;
            for (int o = 0; o < escuadrones; o++)
            {
                if (o == e || !esc[o].moviendo || esc[o].vivos == 0) continue;
                var d = esc[o].ancla - s.ancla;
                float l = math.length(d);
                if (l > 7f) continue;
                float de = math.dot(d, rumbo), al = math.dot(d, new float2(rumbo.y, -rumbo.x));
                if (esc[o].grupo == s.grupo) aparta -= new float2(rumbo.y, -rumbo.x) * ((al >= 0f ? 1f : -1f) * (1f - l / 7f) * (math.abs(al) < 0.05f && e < o ? -1f : 1f));
                // En un paso estrecho, detras del que va delante
                if (de > 0.5f && de < 4f && math.abs(al) < 1.5f && math.dot(esc[o].dir, rumbo) > 0f) freno = math.min(freno, math.max(0.35f, de / 4f));
            }
            // Solo frena si la tropa se ha quedado muy atras (por una pelea o un atasco)
            freno *= math.clamp(1f - (s.desorden - 3.5f) / 4f, 0.1f, 1f);
            if (s.parado) freno = 0f;
            s.ritmo = ritmo;
            float anda = math.min(ritmo * freno * Paso, falta);
            var va = math.normalizesafe(rumbo + aparta * (recto && falta < 9f ? 0f : 0.8f)) * anda;
            s.ancla += va;
            float h = t.Hueco(s.ancla, true);
            if (h < 0.85f) s.ancla += t.Salida(s.ancla, true) * (0.85f - h);
            dir = rumbo;
            if (falta < 0.3f) { s.moviendo = false; s.parado = false; dir = s.frente; }
        }
        else { dir = s.frente; s.ritmo = 2f * rapido; }
        // Gira poco a poco
        float giro = math.radians(200f) * Paso;
        float angulo = math.atan2(s.dir.x * dir.y - s.dir.y * dir.x, math.dot(s.dir, dir));
        math.sincos(math.clamp(angulo, -giro, giro), out float sn, out float cs);
        s.dir = math.normalizesafe(new float2(s.dir.x * cs - s.dir.y * sn, s.dir.x * sn + s.dir.y * cs), dir);

        // Cuantos caben de frente aqui y un poco mas adelante
        float ancho = t.Hueco(s.ancla, true);
        if (s.moviendo) ancho = math.min(ancho, math.max(t.Hueco(s.ancla + s.dir * 3f, true), 0.8f));
        int caben = math.clamp((int)math.floor((2f * ancho - 1.5f) / Sitio) + 1, 1, vivos);
        if (caben < s.filas || caben > s.filas && (caben == vivos || 2f * ancho - 1.5f > (caben - 1) * Sitio + 0.5f)) { s.filas = caben; s.recolocar = true; }
        if (s.filas > vivos) { s.filas = vivos; s.recolocar = true; }
        Puestos(ref s);
        esc[e] = s;
    }

    // Cada uno va al puesto que le pilla de frente: primero por filas, de delante a atras, y dentro de cada fila por su lado
    void Puestos(ref Escuadron s)
    {
        var lado = new float2(s.dir.y, -s.dir.x);
        System.Span<int> quien = stackalloc int[8];
        int n = 0;
        for (int i = s.primero; i < s.primero + s.cuantos && n < 8; i++) if (u[i].viva) quien[n++] = i;
        int filas = math.max(1, s.filas), hondo = (n + filas - 1) / filas;
        if (s.recolocar)
        {
            for (int a = 1; a < n; a++) for (int b = a; b > 0 && math.dot(u[quien[b]].pos, s.dir) > math.dot(u[quien[b - 1]].pos, s.dir); b--) (quien[b], quien[b - 1]) = (quien[b - 1], quien[b]);
            for (int f = 0; f < hondo; f++)
            {
                int desde = f * filas, hasta = math.min(n, desde + filas);
                for (int a = desde + 1; a < hasta; a++) for (int b = a; b > desde && math.dot(u[quien[b]].pos, lado) < math.dot(u[quien[b - 1]].pos, lado); b--) (quien[b], quien[b - 1]) = (quien[b - 1], quien[b]);
            }
            for (int k = 0; k < n; k++) { var x = u[quien[k]]; x.objetivo = x.atacando ? x.objetivo : SimMapa.Nadie; x.puesto = k; u[quien[k]] = x; }
            s.recolocar = false;
        }
        for (int j = 0; j < n; j++)
        {
            var x = u[quien[j]];
            int k = x.puesto >= n ? j : x.puesto;
            int f = k / filas, deFila = math.min(filas, n - f * filas);
            // Si entre el ancla y su puesto hay una pared, el puesto se acerca al ancla
            var sitio = lado * ((k % filas - (deFila - 1) / 2f) * Sitio) - s.dir * (f * Sitio);
            for (int r = 4; r > 0; r--) { x.destino = s.ancla + sitio * (r / 4f); if (t.Recto(s.ancla, x.destino, 0.35f, true)) break; }
            for (int r = 0; r < 2; r++)
            {
                float h = t.Hueco(x.destino, true);
                if (h < 0.8f) x.destino += t.Salida(x.destino, true) * (0.8f - h);
            }
            x.campo = s.campo;
            x.ritmo = s.ritmo / x.velocidad;
            u[quien[j]] = x;
        }
    }
}

// Elegir rival, pelear y andar. Una unidad cada vez, repartidas entre los nucleos.
[BurstCompile]
struct Mover : IJobParallelFor
{
    [ReadOnly] public NativeArray<Unidad> leidas;
    [NativeDisableParallelForRestriction] public NativeArray<Unidad> u;
    [ReadOnly] public NativeArray<Escuadron> esc;
    [ReadOnly] public NativeArray<int> primera, siguiente;
    [ReadOnly] public Terreno t;
    [ReadOnly] public NativeArray<float2> flecha;
    [ReadOnly] public NativeArray<float> lejos;
    [ReadOnly] public NativeArray<float2> torres;
    public float2 hogar;
    public float maximo;
    public bool paz;

    const float Paso = SimMapa.Paso, Nucleo = 0.75f, Medio = 1f / 12f;

    public void Execute(int i)
    {
        var x = leidas[i];
        if (!x.Esta) return;
        Turno(ref x, i);
        x.alto = t.Altura(x.pos);
        u[i] = x;
    }

    static float Azar(ref Unidad x, float a, float b)
    {
        x.azar ^= x.azar << 13; x.azar ^= x.azar >> 17; x.azar ^= x.azar << 5;
        return a + (b - a) * ((x.azar & 0xFFFFFF) / 16777216f);
    }

    bool Sitio(int quien, out float2 p, out float radio)
    {
        p = float2.zero; radio = 0f;
        if (quien == SimMapa.Nadie) return false;
        if (quien == SimMapa.Hoguera) { p = hogar; radio = SimMapa.RadioHoguera; return true; }
        if (quien <= SimMapa.PrimeraTorre) { int k = SimMapa.PrimeraTorre - quien; if (k >= torres.Length || torres[k].x > 1e4f) return false; p = torres[k]; radio = SimMapa.RadioTorre; return true; }
        if (!leidas[quien].Esta) return false;
        p = leidas[quien].pos; radio = leidas[quien].radio;
        return true;
    }

    void Turno(ref Unidad x, int i)
    {
        x.espera -= Paso;
        bool obedece = false;                                 // va a donde le han mandado, sin pelear
        Escuadron s = default;
        if (x.tribu) { s = esc[x.escuadron]; obedece = s.moviendo && !s.ataca; }
        if (paz || obedece) { x.rival = SimMapa.Nadie; if (obedece) x.atacando = false; }
        else Elegir(ref x, i);
        bool hay = Sitio(x.rival, out var rp, out float rr);
        if (!hay) x.rival = SimMapa.Nadie;
        if (x.atacando)
        {
            x.ataque += Paso;
            if (!x.golpeDado && x.ataque >= SimMapa.AtaqueGolpe) { x.golpeDado = true; x.pega = true; }
            if (x.ataque >= SimMapa.AtaqueDura) x.atacando = false;
            Andar(ref x, i, float2.zero, hay, rp);
            return;
        }
        float alcance = x.alcance > 0f ? x.alcance : x.radio + rr + 2f * Medio;
        x.peleando = hay && math.distance(rp, x.pos) <= alcance + (x.peleando ? 3f * Medio : 0f);
        if (x.peleando)
        {
            x.corre = false;
            Andar(ref x, i, float2.zero, true, rp);
            Girar(ref x, rp - x.pos);
            if (x.espera <= 0f) { x.objetivo = x.rival; x.atacando = true; x.golpeDado = false; x.ataque = 0f; x.ataques++; x.espera = x.pausa; }
            return;
        }
        float2 rumbo;
        bool quieto = false;
        if (x.tribu)
        {
            var falta = x.destino - x.pos;
            float l = math.length(falta);
            x.corre = false;
            if (hay && x.alcance <= 0f) rumbo = math.normalizesafe(rp - x.pos);
            else if (s.moviendo && !s.parado)
            {
                // Se coloca andando: su paso mas lo que le falta para su puesto. El retrasado aprieta; nadie se para a esperar
                if (l > 2.5f && !t.Recto(x.pos, x.destino, 0.6f, true) && x.campo >= 0) rumbo = t.Flecha(flecha, x.campo, x.pos, true) * 1.25f;
                else if (l > 4f) rumbo = falta * (1.3f / l);     // muy atras: derecho a su puesto
                else
                {
                    rumbo = s.dir + falta * 0.7f;
                    float de = math.dot(rumbo, s.dir);
                    if (de < 0.55f) rumbo += s.dir * (0.55f - de);   // el que va adelantado afloja, pero no se da la vuelta
                    float m = math.length(rumbo);
                    if (m > 1.3f) rumbo *= 1.3f / m;
                }
            }
            else if (l < 0.3f) { rumbo = float2.zero; quieto = true; }
            else if (l > 3f && !t.Recto(x.pos, x.destino, 0.6f, true))
            {
                // El camino lleva al centro del grupo; cerca de el, se rodea lo que estorbe
                if (x.campo >= 0 && (s.propio || lejos[x.campo * t.ancho * t.alto + t.Casilla(x.pos)] > 16f)) rumbo = t.Flecha(flecha, x.campo, x.pos, true);
                else rumbo = math.normalizesafe(falta / l + new float2(-falta.y, falta.x) / l * (x.sesgo >= 0f ? 0.9f : -0.9f));
            }
            else rumbo = falta / l * math.clamp(l / 2f, 0.3f, 1f);
        }
        else
        {
            float cerca = hay ? math.distance(rp, x.pos) - x.radio - rr : 99f;
            x.corre = cerca > 2f || x.embiste;
            if (hay) rumbo = math.normalizesafe(rp - x.pos);
            else
            {
                rumbo = t.Flecha(flecha, x.campo, x.pos, false);
                if (math.all(rumbo == 0f)) rumbo = math.normalizesafe(hogar - x.pos);
                // Cada uno por su lado del camino, si hay sitio
                float sitio = math.saturate((t.Hueco(x.pos, false) - x.radio - 0.8f) / 4f);
                rumbo = math.normalizesafe(rumbo + new float2(-rumbo.y, rumbo.x) * (x.sesgo * 0.3f * sitio));
            }
        }
        Andar(ref x, i, rumbo, false, float2.zero);
        if (math.all(rumbo == 0f)) { if (quieto) Girar(ref x, s.dir); }
        else if (!x.atascada) Girar(ref x, x.mirada);
    }

    void Elegir(ref Unidad x, int i)
    {
        bool vale = Sitio(x.rival, out var rp, out _);
        if (!vale) x.rival = SimMapa.Nadie;
        x.repaso -= Paso;
        if (x.repaso > 0f || x.especie == Especie.Gigante) return;
        x.repaso = 0.15f;
        int nuevo = Buscar(x);
        if (nuevo == SimMapa.Nadie && !x.tribu) nuevo = Edificio(x);
        if (vale && x.rival >= 0 && nuevo >= 0 && math.distance(leidas[nuevo].pos, x.pos) + 0.5f >= math.distance(rp, x.pos) && Llega(x, rp, leidas[x.rival].alto)) return;
        x.rival = nuevo;
    }

    bool Llega(in Unidad x, float2 p, float alto)
    {
        if (x.alcance > 0f) return math.distance(x.pos, p) <= x.alcance + 0.25f && t.Ve(x.pos, x.alto + 1.5f, p, alto + 1.2f);
        // De cuerpo a cuerpo: solo si se puede ir en linea recta. Quien esta sobre una pared no cuenta
        return math.abs(alto - x.alto) < 3.5f && t.Recto(x.pos, p, 0.35f, x.tribu);
    }

    int Edificio(in Unidad x)
    {
        for (int k = 0; k < torres.Length; k++)
            if (math.distance(torres[k], x.pos) < x.radio + SimMapa.RadioTorre + 3f && math.abs(t.Altura(torres[k]) - x.alto) < 1f && x.especie != Especie.Gallimimus) return SimMapa.PrimeraTorre - k;
        return math.distance(hogar, x.pos) < x.radio + SimMapa.RadioHoguera + 2f && math.abs(t.Altura(hogar) - x.alto) < 1f ? SimMapa.Hoguera : SimMapa.Nadie;
    }

    int Buscar(in Unidad x)
    {
        int mejor = SimMapa.Nadie;
        float busca = x.alcance > 0f ? x.alcance : x.busca, cerca = busca * busca;
        // Nadie se aleja de su puesto persiguiendo
        float2 puesto = x.destino;
        int cx = Rejilla.X(x.pos.x), cz = Rejilla.Z(x.pos.y), tope = (int)math.ceil(busca / Rejilla.Lado);
        for (int r = 0; r <= tope; r++)
        {
            float borde = (r - 1) * Rejilla.Lado;
            if (r > 1 && borde * borde > cerca) break;
            for (int z = cz - r; z <= cz + r; z++)
            {
                if (z < 0 || z >= Rejilla.Alto) continue;
                int salto = z == cz - r || z == cz + r || r == 0 ? 1 : 2 * r;
                for (int c = cx - r; c <= cx + r; c += salto)
                {
                    if (c < 0 || c >= Rejilla.Ancho) continue;
                    for (int k = primera[z * Rejilla.Ancho + c]; k >= 0; k = siguiente[k])
                    {
                        var o = leidas[k];
                        if (o.tribu == x.tribu) continue;
                        float d = math.distancesq(o.pos, x.pos);
                        if (d >= cerca || x.tribu && x.alcance <= 0f && math.distancesq(o.pos, puesto) > 256f) continue;
                        if (!Llega(x, o.pos, o.alto)) continue;
                        cerca = d; mejor = k;
                    }
                }
            }
        }
        return mejor;
    }

    static void Girar(ref Unidad x, float2 hacia)
    {
        if (math.lengthsq(hacia) < 1e-6f) return;
        float falta = SimMapa.Angulo(hacia) - x.mira;
        falta -= 360f * math.round(falta / 360f);
        x.mira += math.clamp(falta, -360f * Paso, 360f * Paso);
    }

    // ------------------------------------------------------------ andar entre la multitud: lo mismo que Pelea.cs
    void Andar(ref Unidad x, int i, float2 rumbo, bool pelea, float2 contra)
    {
        float maxima = (x.corre ? x.carrera : x.velocidad) * (x.tribu ? x.ritmo : 1f);
        float fuerza = math.length(rumbo);
        x.hacia = math.normalizesafe(rumbo);
        if (fuerza > 1f) maxima *= fuerza;
        bool parado = fuerza == 0f, cede = parado && !pelea;
        x.cediendo = false;
        float libre = maxima * math.min(1f, fuerza);
        float2 empuje = float2.zero, arreglo = float2.zero;
        x.delante = -1;
        x.quieta = parado || x.atascada && x.esperaPaso > 0f;
        float alcance = x.radio + maximo;
        int x0 = Rejilla.X(x.pos.x - alcance), x1 = Rejilla.X(x.pos.x + alcance), z0 = Rejilla.Z(x.pos.y - alcance), z1 = Rejilla.Z(x.pos.y + alcance);
        for (int z = z0; z <= z1; z++)
            for (int c = x0; c <= x1; c++)
                for (int k = primera[z * Rejilla.Ancho + c]; k >= 0; k = siguiente[k])
                {
                    if (k == i) continue;
                    var o = leidas[k];
                    float hueco = x.radio + o.radio;
                    var resto = o.pos - x.pos;
                    float d2 = math.lengthsq(resto);
                    if (d2 >= hueco * hueco || math.abs(o.alto - x.alto) > 1.5f) continue;
                    float d = math.sqrt(d2);
                    var dir = d > 0.001f ? resto / d : new float2(i < k ? 1f : -1f, 0f);
                    float nucleo = hueco * Nucleo;
                    if (d < nucleo) arreglo -= dir * (nucleo - d) * Parte(x, o);
                    if (o.tribu != x.tribu) continue;
                    float apretada = math.saturate((hueco - d) / (hueco * (1f - Nucleo)));
                    if (!x.quieta || o.quieta && math.all(o.hacia == 0f)) empuje -= dir * apretada;
                    else if (cede && o.tapada > 0.5f)
                    {
                        x.cediendo = true;
                        var lado = new float2(-o.hacia.y, o.hacia.x);
                        empuje += lado * (math.dot(lado, resto) <= 0f ? 1f : -1f);
                    }
                    if (math.all(x.hacia == 0f) || math.dot(resto, x.hacia) <= 0f || math.abs(resto.x * x.hacia.y - resto.y * x.hacia.x) > hueco * Nucleo * 0.8f) continue;
                    float permitida = math.lerp(maxima, math.max(0f, math.dot(o.vel, x.hacia)), apretada);
                    if (permitida < libre) { libre = permitida; x.delante = k; }
                }
        bool tapa = x.delante >= 0;
        x.tapada = tapa ? x.tapada + Paso : math.max(0f, x.tapada - Paso * 2f);
        x.llena = tapa && (leidas[x.delante].peleando || leidas[x.delante].atascada) ? x.llena + Paso : math.max(0f, x.llena - Paso);
        var querida = Querer(ref x, libre, maxima);
        var separa = empuje * (maxima * 0.35f / math.max(1f, math.length(empuje)));
        if (pelea) { var fuera = math.normalizesafe(x.pos - contra); separa -= fuera * math.max(0f, math.dot(separa, fuera)); }
        if (math.length(separa) < maxima * 0.05f) separa = float2.zero;
        var va = querida + separa;
        float m = math.length(va);
        if (m > maxima) va *= maxima / m;
        var cambio = va - x.vel;
        float cl = math.length(cambio), acelera = maxima * x.acelera * Paso;
        x.vel = cl <= acelera ? va : x.vel + cambio * (acelera / cl);
        var desde = x.pos;
        x.pos += x.vel * Paso;
        float al = math.length(arreglo) * 0.5f;
        if (al > 0f) x.pos += arreglo * (0.5f * math.min(1f, 5f * Paso / al));
        // Las paredes: nadie mete el cuerpo en ellas
        for (int r = 0; r < 2; r++)
        {
            float h = t.Hueco(x.pos, x.tribu);
            if (h >= x.radio) break;
            x.pos += t.Salida(x.pos, x.tribu) * (x.radio - h);
        }
        x.pos = math.clamp(x.pos, new float2(-t.ancho, -t.alto) * 0.5f + 0.3f, new float2(t.ancho, t.alto) * 0.5f - 0.3f);
        Medir(ref x, (x.pos - desde) / Paso, parado, maxima);
        if (math.any(x.hacia != 0f) && !x.atascada) x.mirada = math.lerp(x.mirada, x.hacia, 1f - math.exp(-Paso / 0.2f));
    }

    static float Parte(in Unidad x, in Unidad o) { float suyo = Peso(o, x.cediendo); return suyo / (suyo + Peso(x, o.cediendo)); }
    static float Peso(in Unidad x, bool leCeden) => x.radio * x.radio * ((!x.quieta ? x.tapada > 1.5f && leCeden : !x.cediendo) ? 4f : 1f);

    float2 Querer(ref Unidad x, float libre, float maxima)
    {
        x.rodeo -= Paso;
        if (math.all(x.hacia == 0f)) return float2.zero;
        if (x.atascada && x.esperaPaso > 0f)
        {
            x.esperaPaso -= Paso;
            if (x.esperaPaso <= 0f) { x.lado = -x.lado; x.rodeo = 0.6f; x.lenta = -0.6f; }
            return libre > maxima * 0.25f ? x.hacia * libre : float2.zero;
        }
        if (x.delante < 0) return x.hacia * libre;
        var o = leidas[x.delante];
        if (math.dot(o.vel, x.hacia) > maxima * 0.25f) return x.hacia * libre;
        if (x.tapada > 1.5f && o.cediendo) return x.hacia * maxima * 0.5f;
        if (x.llena > 6f) { x.llena = 4.8f; x.atascada = true; Esperar(ref x); return float2.zero; }
        var costado = new float2(-x.hacia.y, x.hacia.x);
        if (x.rodeo <= 0f || x.lado == 0f)
        {
            float desvio = math.dot(costado, o.pos - x.pos);
            x.lado = math.abs(desvio) < 2f * Medio ? 1f : -math.sign(desvio);
        }
        x.rodeo = 0.6f;
        float p = math.min(maxima, x.velocidad * 2f);
        return x.hacia * libre + costado * (x.lado * math.max(0f, p - libre) * 0.8f);
    }

    void Medir(ref Unidad x, float2 avance, bool parado, float maxima)
    {
        x.real = math.lerp(x.real, avance, 1f - math.exp(-Paso / 0.1f));
        if (parado) { x.atascada = false; x.lenta = 0f; x.turno = 1f; return; }
        float parte = math.length(x.real) / math.min(maxima, x.velocidad);
        if (x.atascada)
        {
            if (parte > 0.25f) { x.atascada = false; x.lenta = 0f; }
            else if (x.esperaPaso <= 0f && (x.lenta += Paso) > 0.2f) Esperar(ref x);
        }
        else if (parte < 0.15f) { if ((x.lenta += Paso) > 0.2f) { x.atascada = true; Esperar(ref x); } }
        else { x.lenta = 0f; if (parte > 0.8f && x.delante < 0) x.turno = 1f; }
    }

    static void Esperar(ref Unidad x)
    {
        x.esperaPaso = x.turno * Azar(ref x, 0.8f, 1.2f);
        x.turno = math.min(x.turno * 2f, 4f);
        x.quieta = true;
    }
}

// Los golpes de este paso, uno detras de otro
[BurstCompile]
struct Golpear : IJob
{
    public NativeArray<Unidad> u;
    public NativeArray<Escuadron> esc;
    public NativeList<SimMapa.Suceso> golpes;
    public int cuantas;

    public void Execute()
    {
        for (int i = 0; i < cuantas; i++)
        {
            var x = u[i];
            if (!x.pega || !x.viva) continue;
            float dano = x.dano;
            if (x.embiste) { dano *= x.especie == Especie.CuernoRojo ? 3f : 2f; x.embiste = false; u[i] = x; }
            if (x.objetivo == SimMapa.Nadie) continue;
            if (x.objetivo < 0) { golpes.Add(new SimMapa.Suceso { quien = i, aQuien = x.objetivo }); continue; }
            var a = u[x.objetivo];
            if (!a.viva) continue;
            if (x.especie == Especie.Lancero && (a.especie == Especie.Triceratops || a.especie == Especie.CuernoRojo)) dano *= 1.75f;
            var hacia = math.normalizesafe(a.pos - x.pos);
            golpes.Add(new SimMapa.Suceso { quien = i, aQuien = x.objetivo, hacia = hacia });
            a.vida -= dano;
            if (a.vida <= 0f) { a.vida = 0f; a.viva = a.atacando = a.peleando = false; golpes.Add(new SimMapa.Suceso { muerte = true, quien = i, aQuien = x.objetivo, hacia = hacia }); }
            u[x.objetivo] = a;
        }
    }
}
