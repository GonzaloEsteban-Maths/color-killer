using UnityEngine;

// Que se ve en cada efecto: cuantas piezas, cuanto duran y de que color. Aqui solo entra lo aprobado
// (docs/efectos-visuales.md). Es solo dibujo: nada de esto cambia el dano, los tiempos ni el azar de la pelea.
public static class FichasEfectos
{
    public enum Forma { Esquirla, Gota, Polvo, Hueso, Aranazo }
    public enum Prioridad { Baja, Media, Alta }

    // Topes, haya las unidades que haya. Son los que funcionaron en Godot: no se suben para que quepa un efecto.
    public const int Particulas = 1000, Manchas = 150, Impactos = 100, Muertes = 75, Cuerpos = 40, NuevasPorFotograma = 200, ManchasPorFotograma = 50;

    // Como responde quien recibe el golpe
    public const float Destello = 0.06f, DestelloCada = 0.22f;
    public const float RetrocesoMaza = 0.30f, RetrocesoMordisco = 0.12f, RetrocesoVuelve = 0.16f;
    public const float PausaMaza = 0.05f;                      // se congelan los dos dibujos; la pelea sigue
    // El cuerpo, desde que acaba de caer
    public const float CuerpoQueda = 1.6f, CuerpoDeshace = 0.7f;

    public class Parte
    {
        public Forma forma;
        public Prioridad prioridad;
        public bool sangre, anillo, rebota;
        public int cantidad;
        public Vector2 dura, tamano, velocidad;
        public float abanico, sube, gravedad;                  // grados a cada lado; m/s hacia arriba; m/s2
        public Color color, color2;
    }

    static Color C(string hex) { ColorUtility.TryParseHtmlString(hex, out var c); return c.linear; }
    static readonly Color Piedra = C("#8D8A82"), PiedraOscura = C("#5F5C57"), HuesoClaro = C("#E6D9B8"), HuesoViejo = C("#BFA77A"),
        Polvo = C("#7D6A4D"), PolvoClaro = C("#94815F"), Sangre = C("#8E1B14"), SangreOscura = C("#5E120E");
    public static readonly Color Mancha = C("#4A0F0B");

    // Mazazo (version espectacular): esquirlas de piedra, polvo y una onda a ras de suelo
    public static readonly Parte[] Maza =
    {
        new Parte { forma = Forma.Esquirla, prioridad = Prioridad.Alta, cantidad = 12, dura = new Vector2(0.35f, 0.6f), tamano = new Vector2(0.09f, 0.2f), velocidad = new Vector2(2.5f, 6f), abanico = 75f, sube = 3.2f, gravedad = 16f, rebota = true, color = Piedra, color2 = PiedraOscura },
        new Parte { forma = Forma.Polvo, prioridad = Prioridad.Media, cantidad = 3, dura = new Vector2(0.3f, 0.45f), tamano = new Vector2(0.45f, 0.75f), velocidad = new Vector2(0.5f, 1.4f), abanico = 120f, sube = 0.7f, color = PolvoClaro, color2 = Polvo },
    };
    public static readonly Parte OndaMaza = new Parte { forma = Forma.Polvo, prioridad = Prioridad.Media, cantidad = 10, anillo = true, dura = new Vector2(0.35f, 0.45f), tamano = new Vector2(0.35f, 0.55f), velocidad = new Vector2(3.2f, 3.8f), sube = 0.25f, color = Polvo, color2 = PolvoClaro };

    // Mordisco: tres aranazos y unas lascas de hueso
    public static readonly Parte Aranazos = new Parte { forma = Forma.Aranazo, prioridad = Prioridad.Alta, cantidad = 3, dura = new Vector2(0.16f, 0.2f), tamano = new Vector2(0.75f, 0.9f), color = HuesoClaro, color2 = HuesoClaro };
    public static readonly Parte[] Mordisco =
    {
        new Parte { forma = Forma.Esquirla, prioridad = Prioridad.Media, cantidad = 8, dura = new Vector2(0.22f, 0.4f), tamano = new Vector2(0.05f, 0.1f), velocidad = new Vector2(2f, 4.5f), abanico = 50f, sube = 2f, gravedad = 16f, color = HuesoClaro, color2 = HuesoViejo },
    };

    // Sangre
    public static readonly Parte Herida = new Parte { forma = Forma.Gota, prioridad = Prioridad.Baja, sangre = true, cantidad = 10, dura = new Vector2(0.3f, 0.5f), tamano = new Vector2(0.1f, 0.2f), velocidad = new Vector2(2f, 5f), abanico = 28f, sube = 2f, gravedad = 14f, color = Sangre, color2 = SangreOscura };
    public static readonly Parte Salpicadura = new Parte { forma = Forma.Gota, prioridad = Prioridad.Media, sangre = true, cantidad = 16, dura = new Vector2(0.35f, 0.6f), tamano = new Vector2(0.12f, 0.24f), velocidad = new Vector2(1.5f, 4.5f), abanico = 180f, sube = 3.2f, gravedad = 14f, color = Sangre, color2 = SangreOscura };
    public static readonly Vector2 ManchaHerida = new Vector2(0.35f, 0.6f), ManchaMuerte = new Vector2(1.3f, 1.9f);
    public static readonly Vector2 ManchaHeridaDura = new Vector2(3f, 5f), ManchaMuerteDura = new Vector2(7f, 10f);

    // Al tocar el suelo
    public static readonly Parte[] Caida =
    {
        new Parte { forma = Forma.Polvo, prioridad = Prioridad.Media, cantidad = 26, anillo = true, dura = new Vector2(0.45f, 0.8f), tamano = new Vector2(0.4f, 0.8f), velocidad = new Vector2(0.9f, 2.6f), sube = 0.5f, color = Polvo, color2 = PolvoClaro },
        new Parte { forma = Forma.Hueso, prioridad = Prioridad.Media, cantidad = 4, dura = new Vector2(2.6f, 3.6f), tamano = new Vector2(0.22f, 0.36f), velocidad = new Vector2(0.8f, 2.2f), abanico = 180f, sube = 3f, gravedad = 13f, rebota = true, color = HuesoClaro, color2 = HuesoViejo },
    };
}
