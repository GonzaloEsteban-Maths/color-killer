using System.Collections.Generic;
using System.Linq;
using Unity.Collections;
using UnityEditor;
using UnityEngine;

// Saca de un prefab animado una version ligera para verla de lejos. Solo lee el original: lo que crea va en archivos aparte.
public static class HornearAnimaciones
{
    static readonly string[] Nombres = { "Idle", "Run", "Attack", "Death" };

    public static Horneado Hacer(GameObject prefab, string ruta, int trisMedia, int trisBaja)
    {
        var o = Object.Instantiate(prefab, Vector3.zero, Quaternion.identity);
        try
        {
            var anim = o.GetComponentInChildren<Animator>();
            var piel = o.GetComponentInChildren<SkinnedMeshRenderer>();
            var quieta = piel == null ? o.GetComponentInChildren<MeshFilter>() : null;
            var original = piel != null ? piel.sharedMesh : quieta.sharedMesh;
            var sitio = piel != null ? piel.transform : quieta.transform;

            // Mallas ligeras hechas por Unity sobre una copia
            var copia = new Mesh { indexFormat = UnityEngine.Rendering.IndexFormat.UInt32 };
            copia.SetVertices(original.vertices); copia.SetNormals(original.normals); copia.SetUVs(0, original.uv);
            copia.subMeshCount = original.subMeshCount;
            for (int s = 0; s < original.subMeshCount; s++) copia.SetTriangles(original.GetTriangles(s), s);
            MeshLodUtility.GenerateMeshLods(copia, 8);
            var media = Nivel(copia, trisMedia); var baja = Nivel(copia, trisBaja);
            var usados = media.Concat(baja).SelectMany(t => t).Distinct().OrderBy(i => i).ToArray();
            var nuevo = new Dictionary<int, int>();
            for (int i = 0; i < usados.Length; i++) nuevo[usados[i]] = i;

            var clips = new Vector3[4];
            var pos = new List<Vector3>(); var nor = new List<Vector3>();
            var m = new Mesh();
            void Foto()
            {
                Vector3[] v, n;
                if (piel != null) { piel.BakeMesh(m, true); v = m.vertices; n = m.normals; } else { v = original.vertices; n = original.normals; }
                foreach (int i in usados) { pos.Add(sitio.TransformPoint(v[i])); nor.Add(sitio.TransformDirection(n[i]).normalized); }
            }
            int fotos = 0;
            for (int c = 0; c < 4; c++)
            {
                var clip = anim != null && anim.runtimeAnimatorController != null ? anim.runtimeAnimatorController.animationClips.FirstOrDefault(k => k.name.EndsWith(Nombres[c])) : null;
                if (clip == null) { if (fotos == 0) { Foto(); fotos = 1; } clips[c] = new Vector3(0, 1, 1); continue; }
                float fps = c == 0 ? 12f : 30f;
                int cuantas = Mathf.Max(2, Mathf.RoundToInt(clip.length * fps));
                clips[c] = new Vector3(fotos, cuantas, c == 3 ? (cuantas - 1) / clip.length : cuantas / clip.length);
                for (int f = 0; f < cuantas; f++) { clip.SampleAnimation(anim.gameObject, c == 3 ? clip.length * f / (cuantas - 1) : clip.length * f / cuantas); Foto(); }
                fotos += cuantas;
            }

            AssetDatabase.DeleteAsset(ruta);
            var h = ScriptableObject.CreateInstance<Horneado>();
            AssetDatabase.CreateAsset(h, ruta);
            h.puntos = usados.Length; h.clips = clips;
            int alto = (pos.Count + Horneado.Ancho - 1) / Horneado.Ancho;
            var medios = new ushort[alto * Horneado.Ancho * 4]; var octetos = new Color32[alto * Horneado.Ancho];
            for (int i = 0; i < pos.Count; i++)
            {
                for (int e = 0; e < 3; e++) medios[i * 4 + e] = Mathf.FloatToHalf(pos[i][e]);
                octetos[i] = new Color(nor[i].x * .5f + .5f, nor[i].y * .5f + .5f, nor[i].z * .5f + .5f, 1f);
            }
            h.posiciones = new Texture2D(Horneado.Ancho, alto, TextureFormat.RGBAHalf, false, true) { name = "posiciones", filterMode = FilterMode.Point };
            h.posiciones.SetPixelData(medios, 0); h.posiciones.Apply(false, false);
            h.normales = new Texture2D(Horneado.Ancho, alto, TextureFormat.RGBA32, false, true) { name = "normales", filterMode = FilterMode.Point };
            h.normales.SetPixels32(octetos); h.normales.Apply(false, false);

            Mesh Malla(string nombre, List<int[]> tris)
            {
                var suyos = tris.SelectMany(t => t).Distinct().OrderBy(i => i).ToArray();
                var aqui = new Dictionary<int, int>();
                for (int i = 0; i < suyos.Length; i++) aqui[suyos[i]] = i;
                var uv = original.uv;
                var x = new Mesh { name = nombre };
                x.SetVertices(suyos.Select(i => pos[nuevo[i]]).ToList());
                x.SetUVs(0, suyos.Select(i => uv[i]).ToList());
                x.SetUVs(1, suyos.Select(i => new Vector2(nuevo[i], 0f)).ToList());
                x.subMeshCount = tris.Count;
                for (int s = 0; s < tris.Count; s++) x.SetTriangles(tris[s].Select(i => aqui[i]).ToArray(), s);
                AssetDatabase.AddObjectToAsset(x, h);
                return x;
            }
            h.media = Malla("media", media); h.baja = Malla("baja", baja);
            AssetDatabase.AddObjectToAsset(h.posiciones, h); AssetDatabase.AddObjectToAsset(h.normales, h);
            EditorUtility.SetDirty(h);
            return h;
        }
        finally { Object.DestroyImmediate(o); }
    }

    // El nivel de detalle que menos se pasa de esos triangulos, separado por materiales
    static List<int[]> Nivel(Mesh m, int tope)
    {
        int nivel = 0, total = int.MaxValue;
        for (int l = 0; l < m.lodCount && total > tope; l++) { nivel = l; total = Enumerable.Range(0, m.subMeshCount).Sum(s => (int)Rango(m, s, l).indexCount / 3); }
        using var datos = Mesh.AcquireReadOnlyMeshData(m);
        var indices = datos[0].GetIndexData<uint>();
        var salida = new List<int[]>();
        for (int s = 0; s < m.subMeshCount; s++)
        {
            var r = Rango(m, s, nivel); var sub = m.GetSubMesh(s);
            var t = new int[r.indexCount];
            for (int i = 0; i < t.Length; i++) t[i] = (int)indices[sub.indexStart + (int)r.indexStart + i] + sub.baseVertex;
            salida.Add(t);
        }
        return salida;
    }
    static MeshLodRange Rango(Mesh m, int s, int l) { var r = new List<MeshLodRange>(); m.GetLods(r, s); return r[Mathf.Min(l, r.Count - 1)]; }
}
