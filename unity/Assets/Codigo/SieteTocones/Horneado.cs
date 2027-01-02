using UnityEngine;

// Las animaciones de un modelo guardadas en una textura, y dos mallas ligeras que la leen. Lo crea HornearAnimaciones.cs.
[PreferBinarySerialization]
public class Horneado : ScriptableObject
{
    public const int Ancho = 1024;                            // puntos por fila de la textura
    public Texture2D posiciones, normales;
    public Mesh media, baja;
    public int puntos;
    public Vector3[] clips;                                   // Idle, Run, Attack, Death: primer fotograma, cuantos, cuantos por segundo
}
