using System;
using System.Collections.Generic;
using System.Globalization;
using UnityEngine;

// Lee el JSON exportado por generar_bloque_gris.py sin dependencias externas.
// Convierte automaticamente de coordenadas SVG/Blender a coordenadas de mundo Unity (1 unidad = 1 metro).
// Blender (axis_forward='-Z', axis_up='Y'):
//   En Blender: X = Este (0..216), Y = Norte (0..144), Z = Arriba.
//   En Unity (tras importar FBX de Blender con axis_forward='-Z', axis_up='Y'):
//   X_unity = -X_blender, Y_unity = Z_blender, Z_unity = -Y_blender.
//   Nota: verificamos el signo exacto con la caja envolvente del FBX al cargar la escena.
public class DatosMapaMarea
{
    public string nombre;
    public float ancho = 216f;
    public float alto = 144f;
    public float anchoEscuadronE = 9f;

    public float zMar = -2f;
    public float zArena = 0f;
    public float zAguaPleamar = 1.5f;
    public float zIslotesNido = 1.8f;
    public float zBasalto = 3f;
    public float zAtalayas = 6f;
    public float zAcantilados = 9f;

    public Vector3 hoguera;
    public float hogueraDiametro = 8f;
    public float hogueraAlcance = 17f;
    public float hogueraVida = 1800f;
    public Vector3 puntoReunion;

    public Rect zonaChozas; // en coordenadas SVG/metros (x0, y0, x1, y1) con y=0 al Norte
    public readonly List<ZonaRect> zonasInundables = new List<ZonaRect>();
    public readonly List<Entrada> entradas = new List<Entrada>();
    public readonly List<Ruta> rutasPrincipales = new List<Ruta>();
    public readonly List<Ruta> rutasBajamar = new List<Ruta>();
    public readonly List<Arrecife> arrecifes = new List<Arrecife>();
    public readonly List<Nido> nidos = new List<Nido>();
    public readonly List<Monolito> monolitos = new List<Monolito>();
    public Vector3 faro;
    public readonly List<Rampa> rampasAnchas = new List<Rampa>();
    public readonly List<Rampa> rampasAtalaya = new List<Rampa>();
    public readonly List<Vector2> penonBlender = new List<Vector2>();

    // Transformacion de coordenadas Blender (x, y, z) -> Unity (x, y, z).
    // Se calibra automaticamente contra los objetos reales del FBX importado.
    public bool invertirX;
    public bool invertirZ;

    public struct ZonaRect { public string id; public Rect rectBlender; public float z; }
    public struct Entrada { public string id, nombre; public Vector3 posBlender; }
    public struct Ruta { public string nombre; public bool soloBajamar; public List<Vector2> puntosBlender; public float longitud; }
    public struct Arrecife { public string id, nombre; public Vector3 posBlender, tam; public string botin; }
    public struct Nido { public string id, nombre; public Vector3 posBlender; public float rx, ry, vida; }
    public struct Monolito { public string id, nombre; public Vector3 posBlender; }
    public struct Rampa { public string nombre; public Vector2 svgPos, dirBajadaSvg; public float ancho, largo, zBaja, zAlta; public bool soloTribu; }

    public Vector3 AUnity(Vector3 blender)
    {
        float x = invertirX ? -blender.x : blender.x;
        float z = invertirZ ? -blender.y : blender.y;
        return new Vector3(x, blender.z, z);
    }

    public Vector2 AUnity2D(Vector2 blender)
    {
        return new Vector2(invertirX ? -blender.x : blender.x, invertirZ ? -blender.y : blender.y);
    }

    public Vector2 ABlender2D(Vector2 unity)
    {
        return new Vector2(invertirX ? -unity.x : unity.x, invertirZ ? -unity.y : unity.y);
    }

    public Rect AUnityRect(Rect blender)
    {
        Vector2 a = AUnity2D(new Vector2(blender.xMin, blender.yMin));
        Vector2 b = AUnity2D(new Vector2(blender.xMax, blender.yMax));
        float minX = Mathf.Min(a.x, b.x), maxX = Mathf.Max(a.x, b.x);
        float minZ = Mathf.Min(a.y, b.y), maxZ = Mathf.Max(a.y, b.y);
        return Rect.MinMaxRect(minX, minZ, maxX, maxZ);
    }

    public void CalibrarConBounds(Bounds b)
    {
        // Si el mapa esta en X negativo (-216..0), entonces invertirX = true.
        invertirX = (b.center.x < -1f);
        // Si el mapa esta en Z negativo (-144..0), entonces invertirZ = true.
        invertirZ = (b.center.z < -1f);
    }

    public static DatosMapaMarea Cargar(string json)
    {
        var d = new DatosMapaMarea();
        var root = JsonMini.Leer(json) as Dictionary<string, object>;
        if (root == null) throw new Exception("No se pudo leer el JSON del mapa.");

        d.nombre = Str(root, "mapa", "la-boca-de-la-marea");
        var dim = Obj(root, "dimensiones");
        if (dim != null)
        {
            d.ancho = Num(dim, "ancho_m", 216f);
            d.alto = Num(dim, "alto_m", 144f);
            d.anchoEscuadronE = Num(dim, "ancho_escuadron_E_m", 9f);
        }

        var alt = Obj(root, "alturas_m");
        if (alt != null)
        {
            d.zMar = Num(alt, "mar_profundo", -2f);
            d.zArena = Num(alt, "arena_baja", 0f);
            d.zAguaPleamar = Num(alt, "agua_pleamar_ref", 1.5f);
            d.zIslotesNido = Num(alt, "islotes_nido", 1.8f);
            d.zBasalto = Num(alt, "basalto_seco", 3f);
            d.zAtalayas = Num(alt, "atalayas", 6f);
            d.zAcantilados = Num(alt, "acantilados_fondo", 9f);
        }

        var bases = Obj(root, "bases");
        if (bases != null)
        {
            var hog = Obj(bases, "gran_hoguera");
            if (hog != null)
            {
                d.hoguera = Vec3(hog, "blender_m");
                d.hogueraDiametro = Num(hog, "diametro_m", 8f);
                d.hogueraAlcance = Num(hog, "alcance_m", 17f);
                d.hogueraVida = Num(hog, "vida", 1800f);
            }
            var reu = Obj(bases, "punto_reunion");
            if (reu != null) d.puntoReunion = Vec3(reu, "blender_m");
            var pen = Arr(bases, "penon_poligono_blender_m");
            if (pen != null)
                foreach (var p in pen) d.penonBlender.Add(ToVec2(p));
        }

        var zc = Obj(root, "zonas_construibles");
        if (zc != null)
        {
            var chozas = Obj(zc, "chozas_poblado");
            if (chozas != null) d.zonaChozas = ToRect(Arr(chozas, "blender_rect_m"));
            var arr = Arr(zc, "arriesgadas_inundables");
            if (arr != null)
                foreach (var item in arr)
                {
                    var o = item as Dictionary<string, object>;
                    if (o == null) continue;
                    d.zonasInundables.Add(new ZonaRect
                    {
                        id = Str(o, "id", ""),
                        rectBlender = ToRect(Arr(o, "blender_rect_m")),
                        z = Num(o, "z_m", 0f)
                    });
                }
        }

        var ents = Arr(root, "entradas_enemigas");
        if (ents != null)
            foreach (var item in ents)
            {
                var o = item as Dictionary<string, object>;
                if (o == null) continue;
                d.entradas.Add(new Entrada
                {
                    id = Str(o, "id", ""),
                    nombre = Str(o, "nombre", ""),
                    posBlender = Vec3(o, "blender_m")
                });
            }

        var rutas = Obj(root, "rutas_enemigas");
        if (rutas != null)
        {
            LeerRutas(Obj(rutas, "principales_siempre_secas"), false, d.rutasPrincipales);
            LeerRutas(Obj(rutas, "desvios_solo_bajamar"), true, d.rutasBajamar);
        }

        var recs = Arr(root, "recursos_arrecifes");
        if (recs != null)
            foreach (var item in recs)
            {
                var o = item as Dictionary<string, object>;
                if (o == null) continue;
                d.arrecifes.Add(new Arrecife
                {
                    id = Str(o, "id", ""),
                    nombre = Str(o, "nombre", ""),
                    posBlender = Vec3(o, "blender_m"),
                    tam = Vec3(o, "tam"),
                    botin = Str(o, "botin", "")
                });
            }

        var objs = Obj(root, "objetivos");
        if (objs != null)
        {
            var nidos = Arr(objs, "nidos");
            if (nidos != null)
                foreach (var item in nidos)
                {
                    var o = item as Dictionary<string, object>;
                    if (o == null) continue;
                    d.nidos.Add(new Nido
                    {
                        id = Str(o, "id", ""),
                        nombre = Str(o, "nombre", ""),
                        posBlender = Vec3(o, "blender_m"),
                        rx = Num(o, "rx", 7f),
                        ry = Num(o, "ry", 6f),
                        vida = Num(o, "vida", 250f)
                    });
                }
            var faro = Obj(objs, "faro_del_muelle");
            if (faro != null) d.faro = Vec3(faro, "blender_m");
            var monos = Arr(objs, "monolitos_marea");
            if (monos != null)
                foreach (var item in monos)
                {
                    var o = item as Dictionary<string, object>;
                    if (o == null) continue;
                    d.monolitos.Add(new Monolito
                    {
                        id = Str(o, "id", ""),
                        nombre = Str(o, "nombre", ""),
                        posBlender = Vec3(o, "blender_m")
                    });
                }
        }

        var rampas = Obj(root, "rampas");
        if (rampas != null)
        {
            LeerRampas(Arr(rampas, "anchas_todos"), false, d.rampasAnchas);
            LeerRampas(Arr(rampas, "atalayas_solo_tribu"), true, d.rampasAtalaya);
        }

        return d;
    }

    static void LeerRutas(Dictionary<string, object> dicc, bool soloBajamar, List<Ruta> salida)
    {
        if (dicc == null) return;
        foreach (var kv in dicc)
        {
            var o = kv.Value as Dictionary<string, object>;
            if (o == null) continue;
            var pts = Arr(o, "blender_m");
            var lista = new List<Vector2>();
            if (pts != null)
                foreach (var p in pts) lista.Add(ToVec2(p));
            salida.Add(new Ruta
            {
                nombre = kv.Key,
                soloBajamar = soloBajamar,
                puntosBlender = lista,
                longitud = Num(o, "longitud_m", 0f)
            });
        }
    }

    static void LeerRampas(List<object> arr, bool soloTribu, List<Rampa> salida)
    {
        if (arr == null) return;
        foreach (var item in arr)
        {
            var o = item as Dictionary<string, object>;
            if (o == null) continue;
            salida.Add(new Rampa
            {
                nombre = Str(o, "nombre", ""),
                svgPos = ToVec2(Arr(o, "svg_m")),
                dirBajadaSvg = ToVec2(Arr(o, "dir_bajada_svg")),
                ancho = Num(o, "ancho_m", 10f),
                largo = Num(o, "largo_m", 8f),
                zBaja = Num(o, "z_baja", 0f),
                zAlta = Num(o, "z_alta", 3f),
                soloTribu = soloTribu
            });
        }
    }

    static Dictionary<string, object> Obj(Dictionary<string, object> d, string k) =>
        d != null && d.TryGetValue(k, out var v) ? v as Dictionary<string, object> : null;
    static List<object> Arr(Dictionary<string, object> d, string k) =>
        d != null && d.TryGetValue(k, out var v) ? v as List<object> : null;
    static string Str(Dictionary<string, object> d, string k, string def) =>
        d != null && d.TryGetValue(k, out var v) && v != null ? v.ToString() : def;
    static float Num(Dictionary<string, object> d, string k, float def) =>
        d != null && d.TryGetValue(k, out var v) && v != null ? Convert.ToSingle(v, CultureInfo.InvariantCulture) : def;
    static Vector3 Vec3(Dictionary<string, object> d, string k)
    {
        var a = Arr(d, k);
        if (a == null || a.Count < 2) return Vector3.zero;
        float x = Convert.ToSingle(a[0], CultureInfo.InvariantCulture);
        float y = Convert.ToSingle(a[1], CultureInfo.InvariantCulture);
        float z = a.Count > 2 ? Convert.ToSingle(a[2], CultureInfo.InvariantCulture) : 0f;
        return new Vector3(x, y, z);
    }
    static Vector2 ToVec2(object obj)
    {
        var a = obj as List<object>;
        if (a == null || a.Count < 2) return Vector2.zero;
        return new Vector2(Convert.ToSingle(a[0], CultureInfo.InvariantCulture), Convert.ToSingle(a[1], CultureInfo.InvariantCulture));
    }
    static Rect ToRect(List<object> a)
    {
        if (a == null || a.Count < 4) return Rect.zero;
        float x0 = Convert.ToSingle(a[0], CultureInfo.InvariantCulture);
        float y0 = Convert.ToSingle(a[1], CultureInfo.InvariantCulture);
        float x1 = Convert.ToSingle(a[2], CultureInfo.InvariantCulture);
        float y1 = Convert.ToSingle(a[3], CultureInfo.InvariantCulture);
        return Rect.MinMaxRect(Mathf.Min(x0, x1), Mathf.Min(y0, y1), Mathf.Max(x0, x1), Mathf.Max(y0, y1));
    }

    // Analizador JSON minimo y rapido (objetos, listas, cadenas, numeros, bool, null).
    class JsonMini
    {
        string s;
        int i;

        public static object Leer(string texto)
        {
            var p = new JsonMini { s = texto, i = 0 };
            return p.Valor();
        }

        void Espacios() { while (i < s.Length && char.IsWhiteSpace(s[i])) i++; }

        object Valor()
        {
            Espacios();
            if (i >= s.Length) return null;
            char c = s[i];
            if (c == '{') return Objeto();
            if (c == '[') return Lista();
            if (c == '"') return Cadena();
            if (c == 't') { i += 4; return true; }
            if (c == 'f') { i += 5; return false; }
            if (c == 'n') { i += 4; return null; }
            return Numero();
        }

        Dictionary<string, object> Objeto()
        {
            var d = new Dictionary<string, object>();
            i++; // '{'
            while (i < s.Length)
            {
                Espacios();
                if (s[i] == '}') { i++; return d; }
                string k = Cadena();
                Espacios();
                if (s[i] == ':') i++;
                d[k] = Valor();
                Espacios();
                if (s[i] == ',') i++;
            }
            return d;
        }

        List<object> Lista()
        {
            var l = new List<object>();
            i++; // '['
            while (i < s.Length)
            {
                Espacios();
                if (s[i] == ']') { i++; return l; }
                l.Add(Valor());
                Espacios();
                if (s[i] == ',') i++;
            }
            return l;
        }

        string Cadena()
        {
            i++; // '"'
            int start = i;
            System.Text.StringBuilder sb = null;
            while (i < s.Length)
            {
                char c = s[i++];
                if (c == '"') return sb != null ? sb.ToString() : s.Substring(start, i - start - 1);
                if (c == '\\')
                {
                    if (sb == null) sb = new System.Text.StringBuilder(s.Substring(start, i - start - 1));
                    char e = s[i++];
                    switch (e)
                    {
                        case '"': sb.Append('"'); break;
                        case '\\': sb.Append('\\'); break;
                        case '/': sb.Append('/'); break;
                        case 'n': sb.Append('\n'); break;
                        case 'r': sb.Append('\r'); break;
                        case 't': sb.Append('\t'); break;
                        case 'u':
                            sb.Append((char)int.Parse(s.Substring(i, 4), NumberStyles.HexNumber));
                            i += 4;
                            break;
                        default: sb.Append(e); break;
                    }
                }
                else if (sb != null) sb.Append(c);
            }
            return "";
        }

        double Numero()
        {
            int start = i;
            while (i < s.Length && "-+0123456789.eE".IndexOf(s[i]) >= 0) i++;
            return double.Parse(s.Substring(start, i - start), CultureInfo.InvariantCulture);
        }
    }
}
