using System.Collections.Generic;
using UnityEngine;

// Formaciones de escuadron inspiradas en referencia_godot/juego/formaciones.gd y en Imperium 3:
// se forman en marcha siguiendo un guia, se comprimen al pasar pasos estrechos y se recomponen al salir.
public static class FormacionesMarea
{
    public enum Tipo { Grupo, Linea, Columna, Cuna, Dispersa }
    public static readonly string[] Nombres = { "Grupo", "Línea", "Columna", "Cuña", "Dispersa" };
    public const float Holgura = 4f / 12f; // 4 u Godot = 0.33 m

    public static Tipo Siguiente(Tipo actual, int lado)
    {
        int n = System.Enum.GetValues(typeof(Tipo)).Length;
        return (Tipo)(((int)actual + lado + n) % n);
    }

    // Calcula los desplazamientos locales (x = derecha, y = adelante) respecto al centro del escuadron.
    // anchoDisponible: si es menor que el ancho de la formacion, comprime lateralmente sin frenar el grupo.
    public static void CalcularSitios(Tipo tipo, int cuantas, float radio, float anchoDisponible, List<Vector2> salida)
    {
        salida.Clear();
        if (cuantas <= 0) return;
        float paso = radio * 2f + Holgura;

        for (int j = 0; j < cuantas; j++)
        {
            float lado = j - (cuantas - 1) * 0.5f;
            Vector2 p;
            switch (tipo)
            {
                case Tipo.Grupo:
                    int cols = Mathf.Max(2, Mathf.CeilToInt(Mathf.Sqrt(cuantas * 1.4f)));
                    int fila = j / cols;
                    int enFila = Mathf.Min(cols, cuantas - fila * cols);
                    p = new Vector2((j % cols - (enFila - 1) * 0.5f) * paso, -fila * paso);
                    break;
                case Tipo.Columna:
                    p = new Vector2(0f, -j * paso);
                    break;
                case Tipo.Cuna:
                    int atras = (j + 1) / 2;
                    p = new Vector2(atras * (j % 2 == 1 ? 1f : -1f) * paso * 0.8f, -atras * paso * 0.8f);
                    break;
                case Tipo.Dispersa:
                    p = new Vector2(lado * 1.4f * paso, -(j % 2) * 1.5f * paso);
                    break;
                default: // Linea
                    p = new Vector2(lado * paso, 0f);
                    break;
            }
            salida.Add(p);
        }

        // Centrar
        Vector2 c = Vector2.zero;
        for (int i = 0; i < salida.Count; i++) c += salida[i];
        c /= salida.Count;
        float minX = 1e9f, maxX = -1e9f;
        for (int i = 0; i < salida.Count; i++)
        {
            var v = salida[i] - c;
            salida[i] = v;
            if (v.x < minX) minX = v.x;
            if (v.x > maxX) maxX = v.x;
        }

        // Compresion en marcha para pasos estrechos (sin perder velocidad):
        // los que no caben a lo ancho se repliegan en columna detras.
        float anchoForm = maxX - minX + radio * 2f;
        float usable = Mathf.Max(radio * 2.2f, anchoDisponible - 1.2f);
        if (anchoForm > usable && cuantas > 1)
        {
            int maxCols = Mathf.Max(1, Mathf.FloorToInt((usable + Holgura) / paso));
            for (int i = 0; i < salida.Count; i++)
            {
                int col = i % maxCols;
                int row = i / maxCols;
                int enEsta = Mathf.Min(maxCols, cuantas - row * maxCols);
                salida[i] = new Vector2((col - (enEsta - 1) * 0.5f) * paso, -row * paso);
            }
            // Recentrar
            c = Vector2.zero;
            for (int i = 0; i < salida.Count; i++) c += salida[i];
            c /= salida.Count;
            for (int i = 0; i < salida.Count; i++) salida[i] -= c;
        }
    }

    public static Vector2 LocalAMundo(Vector2 centro, Vector2 forward, Vector2 local)
    {
        if (forward.sqrMagnitude < 1e-6f) forward = Vector2.right;
        else forward.Normalize();
        var right = new Vector2(forward.y, -forward.x);
        return centro + right * local.x + forward * local.y;
    }
}
