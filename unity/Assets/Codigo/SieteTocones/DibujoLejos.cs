using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

// Dibuja de una vez todas las unidades que se ven, con la postura sacada de una textura. Para la camara alejada.
public class DibujoLejos
{
    const int Tanda = 256;
    static readonly int Postura = Shader.PropertyToID("_Postura");
    class Grupo { public readonly Matrix4x4[] sitios = new Matrix4x4[Tanda]; public readonly Vector4[] posturas = new Vector4[Tanda]; public int cuantas; }
    struct Gesto { public int clip, ataques; public float tiempo; }

    readonly AspectoMapa[] aspectos;
    readonly Grupo[] grupos;
    readonly Gesto[] gestos = new Gesto[1600];
    readonly List<MaterialPropertyBlock> bloques = new List<MaterialPropertyBlock>();
    int tandas;
    bool baja;

    public DibujoLejos(AspectoMapa[] aspectos)
    {
        this.aspectos = aspectos;
        grupos = new Grupo[aspectos.Length];
        for (int i = 0; i < grupos.Length; i++) grupos[i] = new Grupo();
    }

    public void Limpiar() => System.Array.Clear(gestos, 0, gestos.Length);

    public void Dibujar(SimMapa sim, float entre, float dt, Camera camara, bool pocoDetalle)
    {
        baja = pocoDetalle; tandas = 0;
        var ve = camara.worldToCameraMatrix;
        float mx = camara.orthographicSize * camara.aspect + 8f, my = camara.orthographicSize + 8f;
        for (int i = 0; i < sim.cuantas; i++)
        {
            var u = sim.u[i];
            if (u.viva && u.sale > 0f) { gestos[i] = default; continue; }
            var a = aspectos[(int)u.especie];
            ref var g = ref gestos[i];
            float anda = ((Vector2)u.vel).magnitude, ritmo = 1f;
            int clip = !u.viva ? 3 : u.atacando ? 2 : anda > (g.clip == 1 ? 0.35f : 0.8f) ? 1 : 0;
            if (clip != g.clip || clip == 2 && g.ataques != u.ataques) { g.clip = clip; g.tiempo = clip < 2 ? i * 0.37f % 1f : 0f; g.ataques = u.ataques; }
            if (clip == 1 && a.animado) ritmo = Mathf.Max(0.45f, anda / (a.correNatural * a.escala)); else if (clip == 2) ritmo = a.ritmoAtaque;
            g.tiempo += dt * ritmo;
            if (clip == 3 && g.tiempo > (a.animado ? 2.8f : 0.2f)) continue;
            var p = Vector2.LerpUnclamped(u.antes, u.pos, entre);
            var sitio = new Vector3(p.x, u.alto, p.y);
            var v = ve.MultiplyPoint3x4(sitio);
            if (v.x < -mx || v.x > mx || v.y < -my || v.y > my) continue;
            var c = a.horneado.clips[clip];
            float f = g.tiempo * c.z, f0, f1;
            if (clip < 2) { f %= c.y; f0 = Mathf.Floor(f); f1 = (f0 + 1f) % c.y; } else { f = Mathf.Min(f, c.y - 1f); f0 = Mathf.Floor(f); f1 = Mathf.Min(f0 + 1f, c.y - 1f); }
            var giro = Quaternion.Euler(0f, Mathf.LerpAngle(u.miraAntes, u.mira, entre), 0f);
            var gr = grupos[(int)u.especie];
            gr.sitios[gr.cuantas] = Matrix4x4.TRS(sitio - giro * Vector3.forward * (a.atras * a.escala), giro, Vector3.one * a.escala);
            gr.posturas[gr.cuantas++] = new Vector4(c.x + f0, c.x + f1, f - f0, 0f);
            if (gr.cuantas == Tanda) Soltar((int)u.especie);
        }
        for (int e = 0; e < grupos.Length; e++) Soltar(e);
    }

    void Soltar(int e)
    {
        var g = grupos[e];
        if (g.cuantas == 0) return;
        if (bloques.Count == tandas) bloques.Add(new MaterialPropertyBlock());
        var b = bloques[tandas++];
        b.SetVectorArray(Postura, g.posturas);
        var malla = baja ? aspectos[e].horneado.baja : aspectos[e].horneado.media;
        for (int s = 0; s < malla.subMeshCount; s++)
            Graphics.RenderMeshInstanced(new RenderParams(aspectos[e].materialesLejos[s]) { matProps = b, worldBounds = new Bounds(Vector3.zero, Vector3.one * 400f), shadowCastingMode = ShadowCastingMode.On, receiveShadows = true }, malla, s, g.sitios, g.cuantas);
        g.cuantas = 0;
    }
}
