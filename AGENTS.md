# Tower defense del Paleolítico: instrucciones para la IA

Juego de ordenador en 2D, de tipo tower defense, ambientado en el Paleolítico y creado con **Godot**, hecho en una jam familiar. Lo decidido y lo pendiente está en `Spec.md`: no des por hecho lo pendiente; pregúntalo. El juego por oleadas (construir, desplegar y aguantar) está en `juego/prueba.tscn`.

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
- Imágenes y sonidos solo propios o con licencia libre: el proyecto es público.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.
