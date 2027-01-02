using System.Collections.Generic;
using UnityEngine;

[System.Serializable]
public class AspectoMapa
{
    public GameObject prefab;
    public Material[] materiales;
    public float escala = 1f, correNatural, ritmoAtaque = 1f, atras, altoBarra;
    public bool animado = true;
    public Horneado horneado;                                 // para verlas de lejos
    public Material[] materialesLejos;
}

// Dibuja de cerca las unidades que se ven con los modelos del juego, un objeto por unidad. Solo lee: nunca cambia las reglas.
public class DibujoUnidades
{
    static readonly int Idle = Animator.StringToHash("Idle"), Run = Animator.StringToHash("Run"), Attack = Animator.StringToHash("Attack"), Death = Animator.StringToHash("Death");
    class Vista { public GameObject objeto; public Transform sitio; public Animator anim; public int estado, ataques, especie; public float muerta; }

    readonly AspectoMapa[] aspectos;
    readonly Transform padre;
    readonly List<Vista> vistas = new List<Vista>();
    readonly Queue<Vista>[] guardadas;

    public DibujoUnidades(AspectoMapa[] aspectos, Transform padre)
    {
        this.aspectos = aspectos; this.padre = padre;
        guardadas = new Queue<Vista>[aspectos.Length];
        for (int i = 0; i < guardadas.Length; i++) guardadas[i] = new Queue<Vista>();
    }

    public void Limpiar() { foreach (var v in vistas) Guardar(v); vistas.Clear(); }
    void Guardar(Vista v) { if (v == null) return; v.objeto.SetActive(false); guardadas[v.especie].Enqueue(v); }

    Vista Vestir(int especie, int id)
    {
        var a = aspectos[especie];
        Vista v;
        if (guardadas[especie].Count > 0) v = guardadas[especie].Dequeue();
        else
        {
            var o = Object.Instantiate(a.prefab, padre);
            o.transform.localScale *= a.escala;
            v = new Vista { objeto = o, sitio = o.transform, especie = especie, anim = o.GetComponentInChildren<Animator>() };
            if (v.anim != null)
            {
                AnimatorUtility.OptimizeTransformHierarchy(v.anim.gameObject, null);
                v.anim.cullingMode = AnimatorCullingMode.CullUpdateTransforms;
            }
            o.GetComponentInChildren<Renderer>().sharedMaterials = a.materiales;
        }
        v.objeto.SetActive(true);
        v.estado = Idle; v.ataques = 0; v.muerta = -1f;
        if (v.anim != null && a.animado) { v.anim.speed = 1f; v.anim.Play(Idle, 0, id * 0.37f % 1f); }
        return v;
    }

    public void Dibujar(SimMapa sim, float entre, float dt, Camera camara)
    {
        var ve = camara.worldToCameraMatrix;
        float mx = camara.orthographicSize * camara.aspect + 7f, my = camara.orthographicSize + 7f;
        while (vistas.Count > sim.cuantas) { Guardar(vistas[vistas.Count - 1]); vistas.RemoveAt(vistas.Count - 1); }
        while (vistas.Count < sim.cuantas) vistas.Add(null);
        for (int i = 0; i < sim.cuantas; i++)
        {
            var u = sim.u[i];
            var v = vistas[i];
            var q = ve.MultiplyPoint3x4(new Vector3(u.pos.x, u.alto, u.pos.y));
            bool fuera = Mathf.Abs(q.x) > mx || Mathf.Abs(q.y) > my;
            if (u.viva && (u.sale > 0f || fuera)) { if (v != null) { Guardar(v); vistas[i] = null; } continue; }
            if (v != null && (v.especie != (int)u.especie || u.viva && v.muerta >= 0f)) { Guardar(v); v = vistas[i] = null; }
            if (v == null) { if (!u.viva) continue; v = vistas[i] = Vestir((int)u.especie, i); }
            var a = aspectos[v.especie];
            float mira = Mathf.LerpAngle(u.miraAntes, u.mira, entre);
            var giro = Quaternion.Euler(0f, mira, 0f);
            var p = Vector2.LerpUnclamped(u.antes, u.pos, entre);
            v.sitio.SetPositionAndRotation(new Vector3(p.x, u.alto, p.y) - giro * Vector3.forward * (a.atras * a.escala), giro);
            if (!u.viva)
            {
                if (v.muerta < 0f) { v.muerta = 0f; if (a.animado) Gesto(v, Death, 0.08f); }
                v.muerta += dt;
                if (v.anim != null) v.anim.speed = 1f;
                if (v.muerta > (a.animado ? 2.8f : 0.2f)) v.objeto.SetActive(false);
                continue;
            }
            if (!a.animado || v.anim == null) continue;
            float ritmo = 1f;
            if (u.atacando)
            {
                ritmo = a.ritmoAtaque;
                if (v.ataques != u.ataques) { v.ataques = u.ataques; Gesto(v, Attack, 0.06f); }
            }
            else
            {
                float anda = ((Vector2)u.vel).magnitude;
                if (anda > (v.estado == Run ? 0.35f : 0.8f)) { if (v.estado != Run) Gesto(v, Run, 0.12f); ritmo = Mathf.Max(0.45f, anda / (a.correNatural * a.escala)); }
                else if (v.estado != Idle) Gesto(v, Idle, 0.18f);
            }
            if (v.anim.speed != ritmo) v.anim.speed = ritmo;
        }
    }

    static void Gesto(Vista v, int estado, float mezcla) { v.estado = estado; v.anim.CrossFadeInFixedTime(estado, mezcla, 0, 0f); }
}
