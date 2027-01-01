# Primal Defense: instrucciones para la IA

Juego de ordenador de estrategia y defensa, ambientado en el Paleolítico. **Se está pasando de Godot, en 2D, a Unity 6.7, todo en 3D.**

Lee antes de empezar:

| Documento | Para qué |
|---|---|
| `docs/estado-migracion.md` | Qué está hecho, qué falta y qué hay que saber antes de compartir. **Léelo siempre y mantenlo al día** |
| `Spec.md` | Las reglas y el aspecto. Lo pendiente no se da por hecho: se pregunta |
| `docs/valores-del-juego.md` | Los números y comportamientos que solo estaban en el código |
| `skills/migrar-unidad-3d-unity/SKILL.md` | Cómo se pasa una unidad a 3D |
| `docs/como-anadir-efectos.md` | Antes de hacer cualquier efecto visual |

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Cómo trabajar

1. Al empezar: `node tareas actualizar`.
2. Haz un cambio pequeño y que se pueda probar.
3. Pruébalo tú, pide a la persona que lo pruebe en Unity y arregla lo que falle.
4. Apunta en `docs/estado-migracion.md` lo que se termine.
5. Cuando le guste o diga «guarda»: `node tareas guardar "qué se ha hecho"`. Esto lo comparte con todos. No comprueba si el juego funciona, así que pruébalo antes.

El repositorio es **público**: no subas imágenes de otros juegos ni archivos de más de 100 MB, que GitHub rechaza.

No uses otros comandos de git. Si hay un conflicto, no lo resuelvas: di a la persona que avise al arquitecto. Nunca uses `push --force`, `reset --hard` ni borres trabajo.

## Reglas técnicas

- Motor: **Unity 6.7 (6000.7.1f1)**, en 3D. Todos deben usar la misma versión.
- **`referencia_godot/` es solo para consultar.** No la ejecutes, no la arregles y no copies su código línea a línea: copia lo que hace.
- **Las reglas no cambian al migrar.** Si algo tiene que ser distinto en 3D, pregúntalo y apúntalo en `Spec.md`.
- **12 unidades de Godot son 1 metro.** En Unity se trabaja en metros.
- La pelea va a ritmo fijo y no depende del dibujo: ni de la animación, ni de los efectos, ni de la fluidez.
- Mide la fluidez con 100 y 500 unidades, con el cargador puesto y de una en una. El objetivo son 60 imágenes por segundo.
- Imágenes, modelos y sonidos, solo propios o con licencia libre: el proyecto es público. Apunta los sonidos en `sonidos/LICENCIAS.md`.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.

## Decisiones que no se tocan sin preguntar

La persona ya las tomó:

- **Interfaz de abajo:** solo para mandar a la tribu, más el botón «Construir» junto al minimapa. Sin compras, pestañas ni una banda que tape el mapa. Lo del poblado sale en un menú al pulsar en el mapa.
- **Órdenes:** los mismos controles en la preparación y en el combate, siempre a escuadrones enteros. Sin plantillas que enseñen dónde quedarán: van andando a donde se pulsa.
- **Bendiciones:** tres tablillas de piedra sobre el mapa, sin abrir otra escena ni tapar el poblado. Los héroes solo llegan por su carta: no se venden. Las mejoras de tribu están deshabilitadas.
- **Iconos:** pinturas rupestres de trazo liso, nunca pixel art.
- **Textos:** sin nada dibujado detrás. Solo dos letras, Finger Paint y Averia Sans Libre, que están en `disenos/letras` y `disenos/menu/letra`.
- **El azul es solo de la tribu.**
- **Todo precio lleva al lado el dibujo** de su recurso: hueso, carne o madera.
- **Efectos visuales:** ninguno sin una ficha aprobada. El silencio no es un sí.

## Dónde está cada cosa

| Carpeta | Qué hay |
|---|---|
| `disenos/modelos/` | Modelos de Blender, los programas que los crean y `paleta.json`, con los colores. **Los originales no se tocan:** son la referencia |
| `disenos/migracion/` | Las versiones nuevas en 3D y sus programas |
| `disenos/unidades/`, `disenos/edificios/` | Sprites de Godot. **No los borres:** el control de silueta compara con ellos |
| `disenos/interfaz/`, `pinturas/`, `menu/`, `letras/` | Iconos, retratos, paneles, menú y letras. Los PNG los crean los programas `generar_*.js`: cambia el programa, no el PNG |
| `disenos/efectos/` | Dibujos de los efectos de Godot, como referencia |
| `sonidos/` | Música y sonidos, con sus licencias |
| `copia_godot/` | El juego de Godot completo, en un zip, para jugarlo o recuperar algo |
| `referencia_godot/` | Código, mapas y documentos de antes. Empieza por su `LEEME.md` |

Las pinturas rupestres nuevas usan el lápiz de `disenos/pinturas/lapiz.js`.
