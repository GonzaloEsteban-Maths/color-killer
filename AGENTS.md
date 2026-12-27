# Tower defense del Paleolítico: instrucciones para la IA

Juego de ordenador en 2D, de tipo tower defense, ambientado en el Paleolítico y creado con **Godot**, hecho en una jam familiar. **Está en fase de diseño**: todavía no hay código del juego ni decisiones tomadas más allá del género, la ambientación y el motor. No des por hecho nada más; pregúntalo.

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Cómo trabajar

1. Al empezar: `node tareas actualizar`.
2. Haz un cambio pequeño y que se pueda probar.
3. Ejecuta `node tareas comprobar` y arregla lo que falle.
4. Pide a la persona que lo pruebe en el juego (`node tareas jugar`, déjalo en segundo plano).
5. Cuando le guste o diga "guarda": `node tareas guardar "qué se ha hecho"`. Esto lo comparte con todos y lo publica en la web.

No uses otros comandos de git. Si `guardar` o `actualizar` fallan por un conflicto, no intentes resolverlo: di a la persona que avise al arquitecto. Nunca uses `push --force`, `reset --hard` ni borres trabajo.

## Reglas técnicas

- Motor: Godot, en 2D. El proyecto de Godot aún no está creado y la versión está por decidir: todos deben usar la misma.
- `node tareas jugar` y `node tareas comprobar` todavía son los de la web: solo abren y revisan la página provisional. Hay que adaptarlos al crear el proyecto de Godot.
- Imágenes y sonidos solo propios o con licencia libre: el proyecto es público.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.
