# Tower defense del Paleolítico: instrucciones para la IA

Juego de ordenador en 2D, de tipo tower defense, ambientado en el Paleolítico y creado con **Godot**, hecho en una jam familiar. Lo decidido y lo pendiente está en `Spec.md`: no des por hecho lo pendiente; pregúntalo.

**El modo de juego actual es el RTS:** vista en diagonal y mapa grande, en `juego/nivel_oblicuo.tscn` (la selva) y `juego/nivel_nevado.tscn` (el valle nevado). Todo lo nuevo se hace, se prueba y se mide ahí. El modo antiguo, visto desde arriba (`juego/prueba.tscn`), está **abandonado**: no lo mejores ni lo uses de referencia. Pero no borres `juego/prueba.gd`: el RTS está construido encima de él. El volcán todavía se abre con el modo antiguo, hasta que tenga su mapa RTS.

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Cómo trabajar

1. Al empezar: `node tareas actualizar`.
2. Haz un cambio pequeño y que se pueda probar.
3. Pide a la persona que lo pruebe en Godot y arregla lo que falle.
4. Cuando le guste o diga "guarda": `node tareas guardar "qué se ha hecho"`. Esto lo comparte con todos. No comprueba si el juego funciona, así que pruébalo antes.

No uses otros comandos de git. Si `guardar` o `actualizar` fallan por un conflicto, no intentes resolverlo: di a la persona que avise al arquitecto. Nunca uses `push --force`, `reset --hard` ni borres trabajo.

## Reglas técnicas

- Motor: **Godot 4.8 estable, versión normal (sin C#)**, en 2D. Todos deben usar la misma. El proyecto se abre con `project.godot`, en la carpeta principal.
- El código va en `juego/` y los dibujos en `disenos/`. Los PNG de `disenos/` los crean los programas `generar_*.js`: cambia el programa, no el PNG.
- Guarda también los archivos `.import` y `.uid` que crea Godot.
- **Efectos visuales** (sangre, polvo, chispas, estelas, destellos...): cada tipo nuevo se propone antes con una ficha y **no se hace hasta que la persona lo aprueba**. Después se mide. Las normas y las medidas de referencia están en `docs/efectos-visuales.md`. Todos pasan por `juego/efectos.gd`: no crees nodos ni partículas sueltos en cada unidad.
- Para medir si el juego va fluido con muchas unidades: `herramientas/prueba_rendimiento.gd`. Hazlo con el cargador puesto y de una en una.
- Imágenes y sonidos solo propios o con licencia libre: el proyecto es público.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.
