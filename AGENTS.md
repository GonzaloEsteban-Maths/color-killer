# Primal Defense: instrucciones para la IA

Juego de ordenador de estrategia y defensa, ambientado en el Paleolítico, en 3D. Se hace con **Unity 6.7 (6000.7.1f1)**, **Meshy** para crear los modelos y **Blender 5.3** para esqueletos y animaciones. Antes era un juego 2D de Godot, que solo se consulta.

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Al empezar cada sesión

1. `node tareas comprobar claude` (o `codex`). Si sale bien, dilo en una línea. Si falta algo, sigue `docs/herramientas.md` y **pide permiso antes de instalar**.
2. `node tareas actualizar`.
3. Lee `docs/estado-migracion.md`: qué está hecho y qué falta. Mantenlo al día.

Lo demás, **solo cuando la tarea lo pida**:

| Si vas a tocar | Lee |
|---|---|
| Reglas o aspecto | El apartado que haga falta de `Spec.md`. Lo pendiente no se da por hecho: se pregunta |
| Números o comportamiento de la pelea | `docs/valores-del-juego.md` |
| Cómo eligen, persiguen y atacan los enemigos | `docs/combate-enemigos.md` |
| Modelos o animaciones | `unity/Assets/Modelos/LEEME.md`. Para animar, también `.claude/skills/animar-esqueletos/SKILL.md` |
| Efectos visuales | `docs/como-anadir-efectos.md`, siempre antes de empezar |
| Algo que ya hacía Godot | `referencia_godot/LEEME.md` |

## Cómo trabajar

1. Haz un cambio pequeño y que se pueda probar.
2. Pruébalo tú, pide a la persona que lo pruebe en Unity y arregla lo que falle.
3. Apunta en `docs/estado-migracion.md` lo que se termine.
4. Cuando le guste o diga «guarda»: `node tareas guardar "qué se ha hecho"`. Esto lo comparte con todos. No comprueba si el juego funciona, así que pruébalo antes.

El repositorio es **público**: no subas imágenes de otros juegos ni archivos de más de 100 MB, que GitHub rechaza.

No uses otros comandos de git. Si hay un conflicto, no lo resuelvas: di a la persona que avise al arquitecto. Nunca uses `push --force`, `reset --hard` ni borres trabajo.

## Reglas técnicas

- Todos deben usar la misma versión de Unity.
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
- **Textos:** sin nada dibujado detrás. Solo dos letras, Finger Paint y Averia Sans Libre, que están en el zip del juego de Godot.
- **El azul es solo de la tribu.**
- **Todo precio lleva al lado el dibujo** de su recurso: hueso, carne o madera.
- **Efectos visuales:** ninguno sin una ficha aprobada. El silencio no es un sí.

## Dónde está cada cosa

| Carpeta | Qué hay |
|---|---|
| `unity/` | El proyecto de Unity. Los modelos están en `unity/Assets/Modelos/` y la escena de prueba en `unity/Assets/Escenas/Prueba.unity` |
| `sonidos/` | Música y sonidos, con sus licencias |
| `copia_godot/` | Zips del juego de Godot, con todos los diseños antiguos, y del piloto del guerrero. Para usar algo, descomprime fuera de la carpeta y trae solo lo necesario |
| `referencia_godot/` | Código, mapas y documentos de antes |
