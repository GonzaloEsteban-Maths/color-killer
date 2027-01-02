using System.Collections.Generic;
using UnityEngine;

// Las formas de los efectos, hechas por codigo: pocas caras y planas, como los modelos. Todas miden 1 m.
public static class MallasEfectos
{
    class Obra
    {
        readonly List<Vector3> v = new List<Vector3>(), n = new List<Vector3>();
        readonly List<int> t = new List<int>();
        public void Cara(Vector3 a, Vector3 b, Vector3 c, Vector3? normal = null)
        {
            var m = normal ?? Vector3.Cross(b - a, c - a).normalized;
            foreach (var p in new[] { a, b, c }) { t.Add(v.Count); v.Add(p); n.Add(m); }
        }
        // Caras de un cuerpo convexo alrededor de un centro: las pone siempre hacia fuera
        public void Fuera(Vector3 centro, Vector3 a, Vector3 b, Vector3 c)
        {
            if (Vector3.Dot(Vector3.Cross(b - a, c - a), a - centro) < 0f) Cara(a, c, b); else Cara(a, b, c);
        }
        public void Suavizar() { for (int i = 0; i < v.Count; i++) n[i] = v[i].normalized; }
        public Mesh Acabar(string nombre)
        {
            var m = new Mesh { name = nombre, hideFlags = HideFlags.DontSave };
            m.SetVertices(v); m.SetNormals(n); m.SetTriangles(t, 0);
            m.RecalculateBounds();
            m.UploadMeshData(false);
            return m;
        }
    }

    static void Octaedro(Obra o, Vector3 c, Vector3 r, System.Random z = null)
    {
        float D() => z == null ? 1f : 0.65f + 0.7f * (float)z.NextDouble();
        Vector3 x1 = c + Vector3.right * r.x * D(), x0 = c - Vector3.right * r.x * D(), y1 = c + Vector3.up * r.y * D(),
                y0 = c - Vector3.up * r.y * D(), z1 = c + Vector3.forward * r.z * D(), z0 = c - Vector3.forward * r.z * D();
        foreach (var y in new[] { y0, y1 })
        {
            o.Fuera(c, y, x1, z1); o.Fuera(c, y, z1, x0); o.Fuera(c, y, x0, z0); o.Fuera(c, y, z0, x1);
        }
    }

    public static Mesh Esquirla()
    {
        var o = new Obra();
        Octaedro(o, Vector3.zero, new Vector3(0.32f, 0.22f, 0.55f), new System.Random(4));
        return o.Acabar("esquirla");
    }

    // Alargada hacia +Z, que es hacia donde vuela
    public static Mesh Gota()
    {
        var o = new Obra();
        Octaedro(o, Vector3.zero, new Vector3(0.2f, 0.2f, 0.5f));
        return o.Acabar("gota");
    }

    // La unica forma con las caras suavizadas: es polvo, no una piedra
    public static Mesh Polvo()
    {
        var o = new Obra();
        var z = new System.Random(11);
        float f = (1f + Mathf.Sqrt(5f)) / 2f;
        var p = new[] { new Vector3(-1,f,0), new Vector3(1,f,0), new Vector3(-1,-f,0), new Vector3(1,-f,0), new Vector3(0,-1,f), new Vector3(0,1,f),
                        new Vector3(0,-1,-f), new Vector3(0,1,-f), new Vector3(f,0,-1), new Vector3(f,0,1), new Vector3(-f,0,-1), new Vector3(-f,0,1) };
        for (int i = 0; i < p.Length; i++) p[i] = p[i].normalized * (0.42f + 0.14f * (float)z.NextDouble());
        int[] c = { 0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11, 1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8, 3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9, 4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1 };
        for (int i = 0; i < c.Length; i += 3) o.Fuera(Vector3.zero, p[c[i]], p[c[i + 1]], p[c[i + 2]]);
        o.Suavizar();
        return o.Acabar("polvo");
    }

    public static Mesh Hueso()
    {
        var o = new Obra();
        Octaedro(o, Vector3.zero, new Vector3(0.1f, 0.1f, 0.5f));
        foreach (float s in new[] { -1f, 1f })
            foreach (float l in new[] { -1f, 1f })
                Octaedro(o, new Vector3(l * 0.1f, 0f, s * 0.4f), new Vector3(0.13f, 0.11f, 0.13f));
        return o.Acabar("hueso");
    }

    // Una media luna plana en el plano XY, a lo largo de Y
    public static Mesh Aranazo()
    {
        var o = new Obra();
        const int n = 8;
        Vector3 P(int i, float g) { float a = Mathf.PI * i / n; return new Vector3(0.22f * Mathf.Sin(a) + g * Mathf.Sin(a) * 0.1f, -0.5f * Mathf.Cos(a), 0f); }
        for (int i = 0; i < n; i++)
        {
            o.Cara(P(i, 0), P(i + 1, 0), P(i + 1, 1), Vector3.back);
            o.Cara(P(i, 0), P(i + 1, 1), P(i, 1), Vector3.back);
        }
        return o.Acabar("aranazo");
    }

    public static Mesh Mancha(int semilla)
    {
        var o = new Obra();
        var z = new System.Random(semilla);
        void Charco(Vector3 c, float r, int n)
        {
            var p = new Vector3[n];
            for (int i = 0; i < n; i++)
            {
                float a = -2f * Mathf.PI * (i + 0.5f * (float)z.NextDouble()) / n, q = r * (0.6f + 0.55f * (float)z.NextDouble());
                p[i] = c + new Vector3(Mathf.Cos(a) * q, 0f, Mathf.Sin(a) * q);
            }
            for (int i = 0; i < n; i++) o.Cara(c, p[i], p[(i + 1) % n], Vector3.up);
        }
        Charco(Vector3.zero, 0.42f, 11);
        for (int i = 0; i < 4; i++)
        {
            float a = 6.283f * (float)z.NextDouble(), d = 0.48f + 0.16f * (float)z.NextDouble();
            Charco(new Vector3(Mathf.Cos(a) * d, 0f, Mathf.Sin(a) * d), 0.05f + 0.06f * (float)z.NextDouble(), 6);
        }
        return o.Acabar("mancha");
    }

    public static Mesh Cuadro()
    {
        var o = new Obra();
        Vector3 a = new Vector3(0f, -0.5f), b = new Vector3(0f, 0.5f), c = new Vector3(1f, 0.5f), d = new Vector3(1f, -0.5f);
        o.Cara(a, b, c, Vector3.back); o.Cara(a, c, d, Vector3.back);
        return o.Acabar("cuadro");
    }
}

// Muchas piezas iguales dibujadas de una vez.
public class Lote
{
    const int Tanda = 256;
    static readonly int Tinte = Shader.PropertyToID("_Tinte");
    readonly Mesh malla;
    readonly RenderParams pintura;
    readonly Matrix4x4[] sitios = new Matrix4x4[Tanda];
    readonly Vector4[] colores = new Vector4[Tanda];
    readonly List<MaterialPropertyBlock> bloques = new List<MaterialPropertyBlock>();
    int cuantas, tandas;

    public Lote(Mesh malla, Material material)
    {
        this.malla = malla;
        pintura = new RenderParams(material) { worldBounds = new Bounds(Vector3.zero, Vector3.one * 500f) };
    }

    public void Poner(in Matrix4x4 sitio, in Color color)
    {
        sitios[cuantas] = sitio;
        colores[cuantas++] = color;
        if (cuantas == Tanda) Soltar();
    }

    public void Dibujar() { Soltar(); tandas = 0; }

    void Soltar()
    {
        if (cuantas == 0) return;
        if (bloques.Count == tandas) bloques.Add(new MaterialPropertyBlock());
        var p = pintura;
        p.matProps = bloques[tandas++];
        p.matProps.SetVectorArray(Tinte, colores);
        Graphics.RenderMeshInstanced(p, malla, 0, sitios, cuantas);
        cuantas = 0;
    }
}
