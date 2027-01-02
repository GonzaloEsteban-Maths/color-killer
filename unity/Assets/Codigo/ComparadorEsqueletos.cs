using System;
using System.Linq;
using UnityEngine;
using UnityEngine.Animations;
using UnityEngine.InputSystem;
using UnityEngine.Playables;
using UnityEngine.Rendering;

// Escena de prueba: los mismos movimientos a la vez en varios esqueletos, para compararlos.
// Todos siguen el mismo reloj. No forma parte del juego.
public class ComparadorEsqueletos : MonoBehaviour
{
    [Serializable]
    public class Animal
    {
        public string titulo;
        public Animator animator;
        public AnimationClip[] clips; // en el orden de Nombres
    }

    static readonly string[] Nombres = { "Idle", "Run", "Attack", "Death" };
    static readonly string[] Textos = { "1  Quieto", "2  Correr", "3  Atacar", "4  Morir" };
    const float Pausa = 0.8f; // segundos entre repeticiones de las que no son bucle

    public Animal[] animales;
    public Camera camara;
    public Vector3 centro = new Vector3(0f, 1.2f, 0f);

    PlayableGraph grafo;
    AnimationMixerPlayable[] mezclas;
    Material lineas;
    int actual;
    float reloj, ritmo = 1f, giro = 90f, altura = 12f, distancia = 19f;
    bool huesos, pausado;

    void OnEnable()
    {
        grafo = PlayableGraph.Create("Comparador");
        grafo.SetTimeUpdateMode(DirectorUpdateMode.Manual);
        mezclas = new AnimationMixerPlayable[animales.Length];
        for (int i = 0; i < animales.Length; i++)
        {
            mezclas[i] = AnimationMixerPlayable.Create(grafo, Nombres.Length);
            for (int c = 0; c < Nombres.Length; c++)
                grafo.Connect(AnimationClipPlayable.Create(grafo, animales[i].clips[c]), 0, mezclas[i], c);
            AnimationPlayableOutput.Create(grafo, animales[i].titulo, animales[i].animator).SetSourcePlayable(mezclas[i]);
        }
        grafo.Play();
        lineas = new Material(Shader.Find("Hidden/Internal-Colored"));
        lineas.SetInt("_ZTest", (int)CompareFunction.Always);
        lineas.SetInt("_ZWrite", 0);
        RenderPipelineManager.endCameraRendering += DibujarHuesos;
    }

    void OnDisable()
    {
        RenderPipelineManager.endCameraRendering -= DibujarHuesos;
        if (grafo.IsValid()) grafo.Destroy();
        Destroy(lineas);
    }

    void Elegir(int clip) { actual = clip; reloj = 0f; pausado = false; }

    void Update()
    {
        var teclas = Keyboard.current;
        if (teclas != null)
        {
            if (teclas.digit1Key.wasPressedThisFrame) Elegir(0);
            if (teclas.digit2Key.wasPressedThisFrame) Elegir(1);
            if (teclas.digit3Key.wasPressedThisFrame) Elegir(2);
            if (teclas.digit4Key.wasPressedThisFrame) Elegir(3);
            if (teclas.eKey.wasPressedThisFrame) huesos = !huesos;
            if (teclas.spaceKey.wasPressedThisFrame) pausado = !pausado;
        }
        var raton = Mouse.current;
        if (raton != null)
        {
            if (raton.rightButton.isPressed)
            {
                Vector2 d = raton.delta.ReadValue();
                giro += d.x * 0.3f;
                altura = Mathf.Clamp(altura - d.y * 0.3f, -2f, 85f);
            }
            distancia = Mathf.Clamp(distancia - Mathf.Clamp(raton.scroll.ReadValue().y, -1f, 1f), 4f, 30f);
        }

        if (!pausado) reloj += Time.deltaTime * ritmo;
        for (int i = 0; i < animales.Length; i++)
        {
            AnimationClip clip = animales[i].clips[actual];
            float t = clip.isLooping ? Mathf.Repeat(reloj, clip.length)
                                     : Mathf.Min(Mathf.Repeat(reloj, clip.length + Pausa), clip.length);
            for (int c = 0; c < Nombres.Length; c++) mezclas[i].SetInputWeight(c, c == actual ? 1f : 0f);
            mezclas[i].GetInput(actual).SetTime(t);
        }
        grafo.Evaluate();

        var mira = Quaternion.Euler(altura, giro, 0f);
        camara.transform.SetPositionAndRotation(centro - mira * Vector3.forward * distancia, mira);
    }

    void DibujarHuesos(ScriptableRenderContext contexto, Camera quien)
    {
        if (!huesos || quien != camara) return;
        lineas.SetPass(0);
        GL.Begin(GL.LINES);
        foreach (var a in animales)
            foreach (Transform h in a.animator.GetComponentInChildren<SkinnedMeshRenderer>().bones)
            {
                if (h.parent == null || h.parent.name == "raiz") continue;
                GL.Color(h.name == "mandibula" ? Color.cyan : Color.yellow);
                GL.Vertex(h.parent.position);
                GL.Vertex(h.position);
            }
        GL.End();
    }

    void OnGUI()
    {
        float k = Mathf.Max(1f, Screen.height / 720f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1f));
        float ancho = Screen.width / k, alto = Screen.height / k;

        var boton = new GUIStyle(GUI.skin.button) { fontSize = 16 };
        for (int i = 0; i < Textos.Length; i++)
        {
            GUI.backgroundColor = i == actual ? Color.yellow : Color.white;
            if (GUI.Button(new Rect(12 + i * 122, 12, 116, 36), Textos[i], boton)) Elegir(i);
        }
        GUI.backgroundColor = huesos ? Color.yellow : Color.white;
        if (GUI.Button(new Rect(520, 12, 130, 36), "E  Esqueleto", boton)) huesos = !huesos;
        GUI.backgroundColor = ritmo < 1f ? Color.yellow : Color.white;
        if (GUI.Button(new Rect(656, 12, 130, 36), "Cámara lenta", boton)) ritmo = ritmo < 1f ? 1f : 0.2f;
        GUI.backgroundColor = Color.white;

        var texto = new GUIStyle(GUI.skin.label) { fontSize = 15, alignment = TextAnchor.MiddleCenter };
        GUI.Label(new Rect(0, alto - 32, ancho, 26),
            "Botón derecho y arrastrar: girar   ·   Rueda: acercar   ·   Espacio: parar", texto);
        texto.fontStyle = FontStyle.Bold;
        foreach (var a in animales)
        {
            Vector3 p = camara.WorldToScreenPoint(a.animator.transform.position + Vector3.left * 1.2f);
            if (p.z > 0f) GUI.Label(new Rect(p.x / k - 150, alto - p.y / k + 14, 300, 26), a.titulo, texto);
        }
    }

    public static AnimationClip[] Ordenar(AnimationClip[] clips) =>
        Nombres.Select(n => clips.Single(c => c.name == n)).ToArray();
}
