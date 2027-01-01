# Primal Defense: instrucciones para la IA

Juego de ordenador de estrategia y defensa, ambientado en el Paleolítico. **Se está pasando de Godot, en 2D, a Unity 6.7, todo en 3D.**

Lee antes de empezar:

| Documento | Para qué |
|---|---|
| `docs/estado-migracion.md` | Qué está hecho, qué falta y qué hay que saber antes de compartir. **Léelo siempre y mantenlo al día** |
| `Spec.md` | Las reglas y el aspecto. Lo pendiente no se da por hecho: se pregunta |
| `docs/valores-del-juego.md` | Los números y comportamientos que solo estaban en el código |
| `skills/migrar-unidad-3d-unity/SKILL.md` | El método antiguo, a mano. **Retirado:** está pendiente de reescribirse para Meshy |
| `docs/como-anadir-efectos.md` | Antes de hacer cualquier efecto visual |

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Al iniciar cada sesión: comprobar las herramientas

**NonoDevHacker trabaja con Codex y Gonzalo con Claude Code.** Haz siempre estas comprobaciones antes de la primera tarea, lanzándolas a la vez. Solo consultan, no cambian nada.

| Quién | Comando | Qué debe salir |
|---|---|---|
| Los dos | `unity --version` | Una versión (1.4.0 o posterior) |
| Los dos | `unity editors --installed --non-interactive` | `6000.7.1f1` |
| Los dos | `unity auth status` | Sesión iniciada |
| Los dos | `unity license status --non-interactive` | Una licencia de Unity |
| Los dos | `git --version` y `node --version` | Una versión de cada uno |
| Solo Claude Code | `claude plugin list` | `unity@unity-agent-plugin` y `csharp-lsp@claude-plugins-official`, habilitados |
| Solo Claude Code | `dotnet --list-sdks` y `csharp-ls --version` | SDK 11 o posterior y una versión de `csharp-ls` |
| Solo Codex | `unity skill install --list` | Las skills de Unity instaladas para `codex` |

- Si todo está bien, dilo en una línea y sigue.
- Si falta algo, di qué es y para qué sirve, y **pide permiso antes de instalarlo**. Si un comando no aparece, mira primero si basta con abrir otra terminal.
- Cada IA toca solo su propia configuración: Claude Code no cambia la de Codex, ni al revés.
- Si falta la sesión de Unity, la persona ejecuta `unity auth login`. Nunca pidas ni escribas contraseñas.

Para instalar lo que falte en Windows, con permiso:

- Unity CLI: `winget install Unity.CLI`
- Plugin de Unity (Claude Code): `claude plugin marketplace add Unity-Technologies/unity-agent-plugin` y `claude plugin install unity@unity-agent-plugin`
- C# (Claude Code): `winget install --id Microsoft.DotNet.SDK.11 --exact`, `dotnet tool install --global csharp-ls --source https://api.nuget.org/v3/index.json` y `claude plugin install csharp-lsp@claude-plugins-official`
- Skills de Unity (Codex): `unity skill install codex`

## Cómo trabajar

1. Al empezar, tras comprobar las herramientas: `node tareas actualizar`.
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
- **Textos:** sin nada dibujado detrás. Solo dos letras, Finger Paint y Averia Sans Libre, que están en el zip del juego de Godot.
- **El azul es solo de la tribu.**
- **Todo precio lleva al lado el dibujo** de su recurso: hueso, carne o madera.
- **Efectos visuales:** ninguno sin una ficha aprobada. El silencio no es un sí.

## Dónde está cada cosa

| Carpeta | Qué hay |
|---|---|
| `unity/` | El proyecto de Unity. Los modelos de Meshy están en `unity/Assets/Modelos/` (empieza por su `LEEME.md`) y la escena de prueba en `unity/Assets/Escenas/Prueba.unity` |
| `sonidos/` | Música y sonidos, con sus licencias |
| `copia_godot/` | Los zips de lo antiguo: el juego de Godot completo, con todos sus diseños (modelos, sprites, iconos, menú, letras y paleta), y el piloto del guerrero hecho a mano. Solo para consultar |
| `referencia_godot/` | Código, mapas y documentos de antes. Empieza por su `LEEME.md` |

No queda ningún diseño antiguo fuera de `copia_godot/`, por decisión de la persona: quiere el proyecto limpio. Si necesitas uno, descomprime el zip fuera de la carpeta y trae a Unity solo lo que se vaya a usar. Están en su carpeta `disenos/`.
