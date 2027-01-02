using System.Collections.Generic;
using UnityEngine;

// Simulacion fija a 60 pasos por segundo, completamente separada del dibujo.
// Reutiliza los valores de docs/valores-del-juego.md (12 u Godot = 1 m).
public class SimulacionMarea
{
    public const float Paso = 1f / 60f;
    public const float AtaqueDura = 0.60f, AtaqueGolpe = 0.30f;

    public enum Especie { Guerrero, Raptor, Gallimimus, Triceratops, SarkaRef }
    public enum EstadoPartida { Jugando, Victoria, Derrota }

    public class Ficha
    {
        public Especie especie;
        public string nombre;
        public bool tribu;
        public float vida, dano, pausa, velocidad, carrera, radio, busca, acelera;
    }

    public static readonly Ficha Guerrero = new Ficha { especie = Especie.Guerrero, nombre = "guerrero_maza", tribu = true, vida = 110f, dano = 15f, pausa = 1f, velocidad = 2.0f * 1.35f, carrera = 2.0f * 3.0f, radio = 9f / 12f, busca = 12f, acelera = 12f };
    public static readonly Ficha Raptor = new Ficha { especie = Especie.Raptor, nombre = "raptor", tribu = false, vida = 70f, dano = 10f, pausa = 1f, velocidad = 2.5f, carrera = 134f / 12f, radio = 14f / 12f, busca = 20f, acelera = 6f };
    public static readonly Ficha Gallimimus = new Ficha { especie = Especie.Gallimimus, nombre = "gallimimus", tribu = false, vida = 45f, dano = 10f, pausa = 1f, velocidad = 4.5f, carrera = 180f / 12f, radio = 14f / 12f, busca = 10f, acelera = 6f };
    public static readonly Ficha Triceratops = new Ficha { especie = Especie.Triceratops, nombre = "triceratops", tribu = false, vida = 400f, dano = 25f, pausa = 1f, velocidad = 1.2f, carrera = 134f / 12f, radio = 30f / 12f, busca = 20f, acelera = 6f };
    public static readonly Ficha SarkaRef = new Ficha { especie = Especie.SarkaRef, nombre = "sarka_ref", tribu = false, vida = 8000f, dano = 60f, pausa = 1f, velocidad = 1.2f, carrera = 6.0f, radio = 56f / 12f, busca = 0f, acelera = 6f };

    public class Unidad
    {
        public int id;
        public Ficha ficha;
        public int escuadronId = -1;
        public Vector2 pos, antes, vel, puesto;
        public float altura, mira, miraAntes, vida;
        public Unidad rival, objetivo;
        public bool peleando, atacando, golpeDado, corre, seleccionada;
        public bool enRutaFija;
        public List<Vector2> rutaPts;
        public int rutaIdx;
        public int ataques;
        public float ataque, espera, repaso, radio;
        public float desorden; // s restantes de desorden tras ser arrastrada por pleamar
        public bool Viva => vida > 0f;
    }

    public class Escuadron
    {
        public int id;
        public FormacionesMarea.Tipo formacion = FormacionesMarea.Tipo.Linea;
        public Vector2 guiaPos, destino, forward = Vector2.right;
        public bool enMarcha;
        public float anchoLibre = 28f;
        public float proximaActualizacion;
        public NavegacionMarea.CampoFlujo campo;
        public readonly List<int> miembros = new List<int>();
        public readonly List<Vector2> sitiosTemp = new List<Vector2>();
    }

    public class Torre
    {
        public int id;
        public Vector2 pos;
        public float altura, vida = 300f, maxVida = 300f;
        public float dano = 18f, pausa = 1.5f, alcance = 14f, radio = 1.17f;
        public float espera;
        public bool inundable;
        public bool Viva => vida > 0f;
    }

    public struct Flecha
    {
        public Vector3 desde, pos, hacia;
        public float t, dura, dano;
        public int objetivoId;
        public bool activa;
    }

    public readonly DatosMapaMarea datos;
    public readonly NavegacionMarea nav;
    public readonly List<Unidad> unidades = new List<Unidad>();
    public readonly List<Escuadron> escuadrones = new List<Escuadron>();
    public readonly List<Torre> torres = new List<Torre>();
    public readonly List<Flecha> flechas = new List<Flecha>();

    public Vector2 hogueraPos;
    public float hogueraAltura, hogueraVida, hogueraMaxVida, hogueraEspera, hogueraAlcance;
    public int oleadaActual, oleadasTotales = 3;
    public bool oleadaEnCurso;
    public int vivosTribu, vivosEnemigos;
    public EstadoPartida estado = EstadoPartida.Jugando;
    public int paso;
    public bool sinCombate; // util para pruebas de movimiento y rendimiento puro
    public float radioMax;

    NavegacionMarea.CampoFlujo campoHogueraEnemigos;
    bool camposSucios = true;
    uint azar = 1;

    // Cola de aparicion gradual de la oleada
    struct PendienteSpawn { public Ficha ficha; public int entradaIdx; public float enSegundos; }
    readonly List<PendienteSpawn> colaSpawn = new List<PendienteSpawn>();
    float relojOleada;

    // Rejilla espacial de 2,5 m
    const float Lado = 2.5f;
    readonly int gridW, gridH;
    readonly int[] primera;
    int[] siguiente = new int[256];

    public SimulacionMarea(DatosMapaMarea datos, NavegacionMarea nav, uint semilla = 1)
    {
        this.datos = datos;
        this.nav = nav;
        azar = semilla == 0 ? 1u : semilla;

        var hog = datos.AUnity(datos.hoguera);
        hogueraPos = new Vector2(hog.x, hog.z);
        hogueraAltura = nav.AlturaMundo(hogueraPos.x, hogueraPos.y);
        hogueraMaxVida = hogueraVida = datos.hogueraVida;
        hogueraAlcance = datos.hogueraAlcance;

        gridW = Mathf.CeilToInt(nav.ancho / Lado) + 1;
        gridH = Mathf.CeilToInt(nav.alto / Lado) + 1;
        primera = new int[gridW * gridH];
    }

    float Azar(float a, float b)
    {
        azar ^= azar << 13; azar ^= azar >> 17; azar ^= azar << 5;
        return a + (b - a) * ((azar & 0xFFFFFF) / 16777216f);
    }

    public static Vector2 DirDesdeAngulo(float mira) => new Vector2(Mathf.Sin(mira * Mathf.Deg2Rad), Mathf.Cos(mira * Mathf.Deg2Rad));
    static float Angulo(Vector2 d) => Mathf.Atan2(d.x, d.y) * Mathf.Rad2Deg;

    public void Reiniciar()
    {
        foreach (var t in torres) nav.MarcarTorre(t.pos.x, t.pos.y, t.radio, false);
        torres.Clear();
        unidades.Clear();
        escuadrones.Clear();
        flechas.Clear();
        colaSpawn.Clear();
        hogueraVida = hogueraMaxVida;
        hogueraEspera = 0f;
        oleadaActual = 0;
        oleadaEnCurso = false;
        estado = EstadoPartida.Jugando;
        paso = 0;
        radioMax = Guerrero.radio;
        nav.pleamar = false;
        camposSucios = true;
    }

    public void MarcarCamposSucios() => camposSucios = true;

    public Escuadron CrearEscuadron(Ficha f, int cuantas, Vector2 centro, FormacionesMarea.Tipo form = FormacionesMarea.Tipo.Grupo)
    {
        centro = nav.CeldaTransitableCercana(centro, f.tribu);
        var esc = new Escuadron
        {
            id = escuadrones.Count,
            formacion = form,
            guiaPos = centro,
            destino = centro,
            forward = Vector2.right,
            enMarcha = false
        };
        escuadrones.Add(esc);
        var sitios = new List<Vector2>();
        FormacionesMarea.CalcularSitios(form, cuantas, f.radio, nav.AnchoLibre(centro, esc.forward, f.tribu), sitios);
        for (int i = 0; i < cuantas; i++)
        {
            Vector2 p = nav.CeldaTransitableCercana(FormacionesMarea.LocalAMundo(centro, esc.forward, sitios[i]), f.tribu);
            var u = PonerUnidad(f, p, Angulo(esc.forward));
            u.escuadronId = esc.id;
            u.puesto = p;
            esc.miembros.Add(u.id);
        }
        return esc;
    }

    public Unidad PonerUnidad(Ficha f, Vector2 pos, float mira)
    {
        var u = new Unidad
        {
            id = unidades.Count,
            ficha = f,
            pos = pos,
            antes = pos,
            puesto = pos,
            altura = nav.AlturaMundo(pos.x, pos.y),
            mira = mira,
            miraAntes = mira,
            vida = f.vida,
            radio = f.radio,
            repaso = Azar(0f, 0.15f),
            espera = Azar(0f, 0.25f)
        };
        if (f.radio > radioMax) radioMax = f.radio;
        unidades.Add(u);
        return u;
    }

    public void PonerEnRutaFija(Unidad u, List<Vector2> puntosUnity)
    {
        u.enRutaFija = true;
        u.rutaPts = puntosUnity;
        u.rutaIdx = 0;
    }

    public bool PonerTorre(Vector2 pos)
    {
        int est = nav.EstadoConstruible(pos.x, pos.y, 1.4f);
        if (est == 0) return false;
        var t = new Torre
        {
            id = torres.Count,
            pos = pos,
            altura = nav.AlturaMundo(pos.x, pos.y),
            inundable = (est == 2)
        };
        torres.Add(t);
        nav.MarcarTorre(pos.x, pos.y, t.radio, true);
        camposSucios = true;
        return true;
    }

    // Cambio de marea: bajamar <-> pleamar.
    // Empuja a la orilla seca mas cercana a las unidades atrapadas y destruye torres en arena baja.
    public int CambiarMarea(bool pleamar)
    {
        if (nav.pleamar == pleamar) return 0;
        nav.pleamar = pleamar;
        camposSucios = true;
        int afectadas = 0;
        if (pleamar)
        {
            // Destruir torres dejadas en arena baja
            for (int i = torres.Count - 1; i >= 0; i--)
            {
                var t = torres[i];
                if (nav.TipoMundo(t.pos.x, t.pos.y) == NavegacionMarea.ARENA_BAJA)
                {
                    nav.MarcarTorre(t.pos.x, t.pos.y, t.radio, false);
                    t.vida = 0f;
                    torres.RemoveAt(i);
                }
            }
            // Empujar unidades atrapadas en arena baja a suelo seco cercano con dano leve
            foreach (var u in unidades)
            {
                if (!u.Viva) continue;
                if (nav.EstaInundada(u.pos))
                {
                    var seco = nav.CeldaTransitableCercana(u.pos, u.ficha.tribu, true);
                    u.pos = u.antes = seco;
                    u.altura = nav.AlturaMundo(seco.x, seco.y);
                    float frac = u.ficha.tribu ? 0.20f : (u.ficha.especie == Especie.Triceratops ? 0.15f : 0.30f);
                    if (!sinCombate) u.vida = Mathf.Max(1f, u.vida - u.ficha.vida * frac);
                    u.desorden = 2f;
                    afectadas++;
                }
            }
            foreach (var esc in escuadrones)
            {
                if (nav.EstaInundada(esc.guiaPos)) esc.guiaPos = nav.CeldaTransitableCercana(esc.guiaPos, true, true);
                if (nav.EstaInundada(esc.destino)) esc.destino = nav.CeldaTransitableCercana(esc.destino, true, true);
                esc.campo = null;
            }
        }
        return afectadas;
    }

    public void OrdenMoverSeleccionados(Vector2 destino)
    {
        var grupos = new HashSet<int>();
        foreach (var u in unidades)
            if (u.Viva && u.ficha.tribu && u.seleccionada && u.escuadronId >= 0)
                grupos.Add(u.escuadronId);
        if (grupos.Count == 0) return;

        destino = nav.CeldaTransitableCercana(destino, true);
        int k = 0;
        int cols = Mathf.Max(1, Mathf.CeilToInt(Mathf.Sqrt(grupos.Count)));
        foreach (int id in grupos)
        {
            var esc = escuadrones[id];
            Vector2 offset = grupos.Count == 1 ? Vector2.zero :
                new Vector2((k % cols - (cols - 1) * 0.5f) * 8.5f, (k / cols) * -8.5f);
            Vector2 d = nav.CeldaTransitableCercana(destino + offset, true);
            esc.destino = d;
            Vector2 delta = d - esc.guiaPos;
            if (delta.sqrMagnitude > 0.25f) esc.forward = delta.normalized;
            esc.campo = nav.CalcularCampo(d, true, esc.campo);
            esc.enMarcha = true;
            k++;
        }
    }

    public void CambiarFormacionSeleccionados(int lado)
    {
        var grupos = new HashSet<int>();
        foreach (var u in unidades)
            if (u.Viva && u.ficha.tribu && u.seleccionada && u.escuadronId >= 0)
                grupos.Add(u.escuadronId);
        foreach (int id in grupos)
        {
            var esc = escuadrones[id];
            esc.formacion = FormacionesMarea.Siguiente(esc.formacion, lado);
            ActualizarPuestosEscuadron(esc);
        }
    }

    public void GirarSeleccionados(float grados)
    {
        var grupos = new HashSet<int>();
        foreach (var u in unidades)
            if (u.Viva && u.ficha.tribu && u.seleccionada && u.escuadronId >= 0)
                grupos.Add(u.escuadronId);
        foreach (int id in grupos)
        {
            var esc = escuadrones[id];
            float a = Angulo(esc.forward) + grados;
            esc.forward = DirDesdeAngulo(a);
            ActualizarPuestosEscuadron(esc);
        }
    }

    void ActualizarPuestosEscuadron(Escuadron esc)
    {
        int vivos = 0;
        float rad = Guerrero.radio;
        foreach (int uid in esc.miembros) if (unidades[uid].Viva) { vivos++; rad = unidades[uid].radio; }
        if (vivos == 0) return;

        esc.anchoLibre = nav.AnchoLibre(esc.guiaPos, esc.forward, true);
        FormacionesMarea.CalcularSitios(esc.formacion, vivos, rad, esc.anchoLibre, esc.sitiosTemp);
        int s = 0;
        foreach (int uid in esc.miembros)
        {
            var u = unidades[uid];
            if (!u.Viva) continue;
            Vector2 p = FormacionesMarea.LocalAMundo(esc.guiaPos, esc.forward, esc.sitiosTemp[s++]);
            if (!nav.TransitableMundo(p, true)) p = nav.CeldaTransitableCercana(p, true);
            u.puesto = p;
        }
    }

    public void LanzarOleada()
    {
        if (estado != EstadoPartida.Jugando) return;
        oleadaActual++;
        oleadaEnCurso = true;
        relojOleada = 0f;
        int nRaptors = 8 + oleadaActual * 8;
        int nGalli = oleadaActual >= 2 ? 4 + oleadaActual * 2 : 0;
        int nTri = oleadaActual >= 2 ? oleadaActual : 0;

        for (int i = 0; i < nRaptors; i++)
            colaSpawn.Add(new PendienteSpawn { ficha = Raptor, entradaIdx = i % datos.entradas.Count, enSegundos = i * 0.25f });
        for (int i = 0; i < nGalli; i++)
            colaSpawn.Add(new PendienteSpawn { ficha = Gallimimus, entradaIdx = (i + 1) % datos.entradas.Count, enSegundos = 1.0f + i * 0.35f });
        for (int i = 0; i < nTri; i++)
            colaSpawn.Add(new PendienteSpawn { ficha = Triceratops, entradaIdx = i % datos.entradas.Count, enSegundos = 2.0f + i * 1.4f });
    }

    // ------------------------------------------------------------ paso fijo
    public void Avanzar()
    {
        if (estado != EstadoPartida.Jugando) return;
        paso++;

        if (camposSucios || campoHogueraEnemigos == null || campoHogueraEnemigos.enPleamar != nav.pleamar)
        {
            campoHogueraEnemigos = nav.CalcularCampo(hogueraPos, false, campoHogueraEnemigos);
            foreach (var esc in escuadrones)
                if (esc.enMarcha) esc.campo = nav.CalcularCampo(esc.destino, true, esc.campo);
            camposSucios = false;
        }

        // Generar enemigos pendientes de la oleada
        if (colaSpawn.Count > 0)
        {
            relojOleada += Paso;
            for (int i = colaSpawn.Count - 1; i >= 0; i--)
            {
                if (relojOleada >= colaSpawn[i].enSegundos)
                {
                    var s = colaSpawn[i];
                    colaSpawn.RemoveAt(i);
                    var ent = datos.entradas[Mathf.Clamp(s.entradaIdx, 0, datos.entradas.Count - 1)];
                    var p3 = datos.AUnity(ent.posBlender);
                    var p = nav.CeldaTransitableCercana(new Vector2(p3.x, p3.z) + new Vector2(Azar(-2f, 2f), Azar(-2f, 2f)), false);
                    PonerUnidad(s.ficha, p, Angulo(hogueraPos - p));
                }
            }
        }

        // Actualizar guias de escuadron (formaciones en marcha sin frenar)
        foreach (var esc in escuadrones)
        {
            if (esc.enMarcha)
            {
                float d = (esc.destino - esc.guiaPos).magnitude;
                if (d < 1.2f)
                {
                    esc.enMarcha = false;
                    ActualizarPuestosEscuadron(esc);
                }
                else
                {
                    Vector2 dir = esc.campo != null ? esc.campo.Direccion(esc.guiaPos) : (esc.destino - esc.guiaPos).normalized;
                    if (dir.sqrMagnitude < 0.01f) dir = (esc.destino - esc.guiaPos).normalized;
                    esc.forward = Vector2.Lerp(esc.forward, dir, 1f - Mathf.Exp(-Paso / 0.18f)).normalized;
                    float velGuia = oleadaEnCurso ? Guerrero.velocidad : Guerrero.carrera;
                    Vector2 sig = esc.guiaPos + dir * (velGuia * Paso);
                    if (nav.TransitableMundo(sig, true)) esc.guiaPos = sig;
                    else esc.guiaPos = nav.CeldaTransitableCercana(sig, true);
                    // Recalcular huecos de formacion cada 6 pasos (10 Hz) para 1000 unidades sin perder fluidez
                    if ((paso + esc.id) % 6 == 0) ActualizarPuestosEscuadron(esc);
                }
            }
        }

        RepartirRejilla();
        foreach (var u in unidades) { u.antes = u.pos; u.miraAntes = u.mira; }
        foreach (var u in unidades) if (u.Viva) TurnoUnidad(u);

        if (!sinCombate)
        {
            TurnoHoguera();
            TurnoTorres();
            TurnoFlechas();
        }

        vivosTribu = vivosEnemigos = 0;
        foreach (var u in unidades)
            if (u.Viva) { if (u.ficha.tribu) vivosTribu++; else vivosEnemigos++; }

        if (!sinCombate)
        {
            if (hogueraVida <= 0f)
            {
                hogueraVida = 0f;
                estado = EstadoPartida.Derrota;
            }
            else if (oleadaEnCurso && colaSpawn.Count == 0 && vivosEnemigos == 0)
            {
                oleadaEnCurso = false;
                if (oleadaActual >= oleadasTotales) estado = EstadoPartida.Victoria;
            }
        }
    }

    void TurnoUnidad(Unidad u)
    {
        if (u.desorden > 0f) u.desorden -= Paso;
        u.espera -= Paso;

        if (!sinCombate) ElegirRival(u);
        else u.rival = null;

        var rival = u.rival;
        if (u.atacando)
        {
            u.ataque += Paso;
            if (!u.golpeDado && u.ataque >= AtaqueGolpe)
            {
                u.golpeDado = true;
                if (u.objetivo != null && u.objetivo.Viva)
                {
                    u.objetivo.vida -= u.ficha.dano;
                    if (u.objetivo.vida <= 0f) { u.objetivo.vida = 0f; u.objetivo.atacando = u.objetivo.peleando = false; }
                }
            }
            if (u.ataque >= AtaqueDura) u.atacando = false;
            MoverUnidad(u, Vector2.zero, true);
            return;
        }

        // Enemigo pegando a la Gran Hoguera
        if (!sinCombate && !u.ficha.tribu && u.ficha.especie != Especie.SarkaRef && hogueraVida > 0f)
        {
            float dh = (hogueraPos - u.pos).magnitude;
            float alcH = u.radio + datos.hogueraDiametro * 0.5f + 0.5f;
            if (dh <= alcH)
            {
                u.peleando = true; u.corre = false;
                MoverUnidad(u, Vector2.zero, true);
                Girar(u, hogueraPos - u.pos);
                if (u.espera <= 0f)
                {
                    u.atacando = true; u.golpeDado = true; u.ataque = 0f; u.ataques++;
                    u.espera = u.ficha.pausa;
                    hogueraVida = Mathf.Max(0f, hogueraVida - u.ficha.dano);
                }
                return;
            }
        }

        float alc = rival != null ? u.radio + rival.radio + 0.25f + (u.peleando ? 0.25f : 0f) : 0f;
        u.peleando = rival != null && (rival.pos - u.pos).sqrMagnitude <= alc * alc;
        if (u.peleando)
        {
            u.corre = false;
            MoverUnidad(u, Vector2.zero, true);
            Girar(u, rival.pos - u.pos);
            if (u.espera <= 0f)
            {
                u.objetivo = rival; u.atacando = true; u.golpeDado = false; u.ataque = 0f; u.ataques++;
                u.espera = u.ficha.pausa;
            }
            return;
        }

        Vector2 rumbo = Vector2.zero;
        if (u.enRutaFija && u.rutaPts != null && u.rutaIdx < u.rutaPts.Count)
        {
            Vector2 meta = u.rutaPts[u.rutaIdx];
            Vector2 falta = meta - u.pos;
            if (falta.magnitude < 2.2f) u.rutaIdx++;
            else rumbo = falta.normalized;
            u.corre = !u.ficha.tribu;
        }
        else if (rival != null)
        {
            rumbo = (rival.pos - u.pos).normalized;
            u.corre = !u.ficha.tribu;
        }
        else if (!u.ficha.tribu && u.ficha.especie != Especie.SarkaRef)
        {
            u.corre = true;
            if (campoHogueraEnemigos != null) rumbo = campoHogueraEnemigos.Direccion(u.pos);
            if (rumbo.sqrMagnitude < 0.01f) rumbo = (hogueraPos - u.pos).normalized;
        }
        else if (u.ficha.tribu)
        {
            u.corre = !oleadaEnCurso;
            Vector2 falta = u.puesto - u.pos;
            float lejos = falta.magnitude;
            if (lejos > 0.4f)
            {
                // Si el puesto esta lejos o hay una pared en medio, usa el campo del escuadron
                if (lejos > 12f && u.escuadronId >= 0 && escuadrones[u.escuadronId].campo != null)
                {
                    rumbo = escuadrones[u.escuadronId].campo.Direccion(u.pos);
                    if (rumbo.sqrMagnitude < 0.01f) rumbo = falta / lejos;
                }
                else
                {
                    rumbo = falta / lejos * Mathf.Clamp(lejos / 1.5f, 0.35f, 1f);
                }
            }
        }

        MoverUnidad(u, rumbo, false);
        if (rumbo.sqrMagnitude > 0.01f) Girar(u, rumbo);
        else if (u.ficha.tribu && u.escuadronId >= 0) Girar(u, escuadrones[u.escuadronId].forward);
    }

    void MoverUnidad(Unidad u, Vector2 rumbo, bool pelea)
    {
        float maxVel = u.corre ? (u.ficha.tribu ? u.ficha.carrera : u.ficha.velocidad * 2.2f) : u.ficha.velocidad;
        if (u.desorden > 0f) maxVel *= 0.65f;

        Vector2 separa = Vector2.zero;
        float alcance = u.radio + radioMax;
        int x0 = GridX(u.pos.x - alcance), x1 = GridX(u.pos.x + alcance);
        int z0 = GridZ(u.pos.y - alcance), z1 = GridZ(u.pos.y + alcance);
        for (int gz = z0; gz <= z1; gz++)
        {
            int row = gz * gridW;
            for (int gx = x0; gx <= x1; gx++)
            {
                for (int i = primera[row + gx]; i >= 0; i = siguiente[i])
                {
                    var o = unidades[i];
                    if (o == u || !o.Viva) continue;
                    // Unidades a distinta altura no se estorban
                    if (Mathf.Abs(o.altura - u.altura) > 2.0f) continue;
                    float hueco = u.radio + o.radio;
                    var resto = o.pos - u.pos;
                    float d2 = resto.sqrMagnitude;
                    if (d2 >= hueco * hueco) continue;
                    float d = Mathf.Sqrt(d2);
                    var dir = d > 0.001f ? resto / d : new Vector2(u.id < o.id ? 1f : -1f, 0f);
                    float nucleo = hueco * 0.75f;
                    float fuerza = d < nucleo ? (nucleo - d) / nucleo * 1.4f : (hueco - d) / (hueco * 0.25f) * 0.4f;
                    separa -= dir * fuerza;
                }
            }
        }

        Vector2 deseada = rumbo * maxVel + Vector2.ClampMagnitude(separa, 1f) * maxVel * 0.55f;
        deseada = Vector2.ClampMagnitude(deseada, maxVel);
        if (pelea) deseada = Vector2.zero;
        u.vel = Vector2.MoveTowards(u.vel, deseada, maxVel * u.ficha.acelera * Paso);

        Vector2 nueva = u.pos + u.vel * Paso;
        if (nav.TransitableMundo(nueva, u.ficha.tribu))
        {
            u.pos = nueva;
        }
        else
        {
            // Deslizar por X o por Z para rodear bordes de diques/rampas sin atascarse
            Vector2 soloX = new Vector2(nueva.x, u.pos.y);
            Vector2 soloZ = new Vector2(u.pos.x, nueva.y);
            if (nav.TransitableMundo(soloX, u.ficha.tribu)) u.pos = soloX;
            else if (nav.TransitableMundo(soloZ, u.ficha.tribu)) u.pos = soloZ;
        }
        if ((u.pos - u.antes).sqrMagnitude > 1e-6f)
            u.altura = nav.AlturaMundo(u.pos.x, u.pos.y);
    }

    void ElegirRival(Unidad u)
    {
        if (u.ficha.busca <= 0f) { u.rival = null; return; }
        bool vale = u.rival != null && u.rival.Viva;
        u.repaso -= Paso;
        if (vale && u.repaso > 0f) return;
        u.repaso = 0.15f;

        Unidad mejor = null;
        float cerca = u.ficha.busca * u.ficha.busca;
        int cx = GridX(u.pos.x), cz = GridZ(u.pos.y);
        int rMax = Mathf.CeilToInt(u.ficha.busca / Lado);
        for (int r = 0; r <= rMax; r++)
        {
            float borde = (r - 1) * Lado;
            if (r > 1 && borde * borde > cerca) break;
            for (int gz = cz - r; gz <= cz + r; gz++)
            {
                if (gz < 0 || gz >= gridH) continue;
                int salto = (gz == cz - r || gz == cz + r || r == 0) ? 1 : 2 * r;
                for (int gx = cx - r; gx <= cx + r; gx += salto)
                {
                    if (gx < 0 || gx >= gridW) continue;
                    for (int i = primera[gz * gridW + gx]; i >= 0; i = siguiente[i])
                    {
                        var o = unidades[i];
                        if (!o.Viva || o.ficha.tribu == u.ficha.tribu || o.ficha.especie == Especie.SarkaRef) continue;
                        if (Mathf.Abs(o.altura - u.altura) > 2.2f) continue;
                        float d2 = (o.pos - u.pos).sqrMagnitude;
                        if (d2 < cerca) { cerca = d2; mejor = o; }
                    }
                }
            }
        }
        if (!vale || mejor == null || (mejor.pos - u.pos).magnitude + 0.5f < (u.rival.pos - u.pos).magnitude)
            u.rival = mejor;
    }

    void TurnoHoguera()
    {
        if (hogueraVida <= 0f) return;
        hogueraEspera -= Paso;
        if (hogueraEspera > 0f) return;
        var blanco = EnemigoEnRango(hogueraPos, hogueraAlcance);
        if (blanco == null) return;
        hogueraEspera = 1.0f;
        DispararFlecha(new Vector3(hogueraPos.x, hogueraAltura + 2.8f, hogueraPos.y), blanco, 20f);
    }

    void TurnoTorres()
    {
        foreach (var t in torres)
        {
            if (!t.Viva) continue;
            t.espera -= Paso;
            if (t.espera > 0f) continue;
            var blanco = EnemigoEnRango(t.pos, t.alcance);
            if (blanco == null) continue;
            t.espera = t.pausa;
            DispararFlecha(new Vector3(t.pos.x, t.altura + 3.2f, t.pos.y), blanco, t.dano);
        }
    }

    Unidad EnemigoEnRango(Vector2 origen, float alcance)
    {
        Unidad mejor = null;
        float cerca = alcance * alcance;
        foreach (var u in unidades)
        {
            if (!u.Viva || u.ficha.tribu || u.ficha.especie == Especie.SarkaRef) continue;
            float d2 = (u.pos - origen).sqrMagnitude;
            if (d2 < cerca) { cerca = d2; mejor = u; }
        }
        return mejor;
    }

    void DispararFlecha(Vector3 desde, Unidad blanco, float dano)
    {
        Vector3 hacia = new Vector3(blanco.pos.x, blanco.altura + 1.1f, blanco.pos.y);
        float dist = Vector3.Distance(desde, hacia);
        float dura = Mathf.Max(0.08f, dist / (300f / 12f)); // 300 u/s = 25 m/s
        var f = new Flecha { desde = desde, pos = desde, hacia = hacia, t = 0f, dura = dura, dano = dano, objetivoId = blanco.id, activa = true };
        for (int i = 0; i < flechas.Count; i++)
            if (!flechas[i].activa) { flechas[i] = f; return; }
        flechas.Add(f);
    }

    void TurnoFlechas()
    {
        for (int i = 0; i < flechas.Count; i++)
        {
            var f = flechas[i];
            if (!f.activa) continue;
            f.t += Paso / f.dura;
            if (f.t >= 1f)
            {
                if (f.objetivoId >= 0 && f.objetivoId < unidades.Count)
                {
                    var u = unidades[f.objetivoId];
                    if (u.Viva) { u.vida = Mathf.Max(0f, u.vida - f.dano); if (!u.Viva) u.atacando = u.peleando = false; }
                }
                f.activa = false;
            }
            else
            {
                f.pos = Vector3.Lerp(f.desde, f.hacia, f.t) + Vector3.up * (Mathf.Sin(f.t * Mathf.PI) * 1.8f);
            }
            flechas[i] = f;
        }
    }

    static void Girar(Unidad u, Vector2 hacia)
    {
        if (hacia.sqrMagnitude > 1e-6f) u.mira = Mathf.MoveTowardsAngle(u.mira, Angulo(hacia), 360f * Paso);
    }

    // Rejilla espacial
    int GridX(float x) => Mathf.Clamp(Mathf.FloorToInt((x - nav.minX) / Lado), 0, gridW - 1);
    int GridZ(float z) => Mathf.Clamp(Mathf.FloorToInt((z - nav.minZ) / Lado), 0, gridH - 1);

    void RepartirRejilla()
    {
        if (siguiente.Length < unidades.Count) siguiente = new int[unidades.Count * 2];
        for (int i = 0; i < primera.Length; i++) primera[i] = -1;
        for (int i = unidades.Count - 1; i >= 0; i--)
        {
            var u = unidades[i];
            if (!u.Viva) continue;
            int c = GridZ(u.pos.y) * gridW + GridX(u.pos.x);
            siguiente[i] = primera[c];
            primera[c] = i;
        }
    }
}
