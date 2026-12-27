# Color Killer: instrucciones para la IA

Juego web para móvil hecho en una jam familiar. Una bola blanca esquiva balas de colores. Hay dos modos, **ritmo** y **survivor**, sobre un núcleo común.

Quien te habla probablemente **no sabe programar ni usar git**. Habla en español sencillo, explica qué va a notar en el juego y encárgate tú de los comandos.

## Cómo trabajar

1. Al empezar: `node tareas actualizar`.
2. Haz un cambio pequeño y que se pueda probar.
3. Ejecuta `node tareas comprobar` y arregla lo que falle.
4. Pide a la persona que lo pruebe en el juego (`node tareas jugar`, déjalo en segundo plano) y dale el enlace directo a lo que ha cambiado.
5. Cuando le guste o diga "guarda": `node tareas guardar "qué se ha hecho"`. Esto lo comparte con todos y lo publica en la web.

No uses otros comandos de git. Si `guardar` o `actualizar` fallan por un conflicto, no intentes resolverlo: di a la persona que avise al arquitecto. Nunca uses `push --force`, `reset --hard` ni borres trabajo.

## Dónde va cada cosa

| Quiero... | Carpeta |
|---|---|
| Un patrón de balas | `src/modos/ritmo/patrones/` |
| Una canción | `src/modos/ritmo/canciones/` |
| Un enemigo | `src/modos/survivor/enemigos/` |
| Un arma | `src/modos/survivor/armas/` |
| Una mejora al subir de nivel | `src/modos/survivor/mejoras/` |
| Una prueba libre (laboratorio) | `src/modos/pruebas/` |

Para añadir algo: crea **un archivo nuevo** copiando la forma de uno que ya exista en la carpeta y añade **una línea** al `index.js` de esa carpeta: `export { default as nombre } from './nombre.js';`. No hace falta tocar nada más.

**Zona del arquitecto**: `src/nucleo/`, `src/escenas/`, los dos `modo.js`, `src/config.js`, `src/main.js`, `herramientas/` y este archivo. Si la idea exige cambiarlos, párate, explica qué haría falta y pide que lo hable con el arquitecto. Si quien te habla es el arquitecto, adelante.

## Laboratorios

Cada persona tiene un archivo propio en `src/modos/pruebas/` (`nono.js`, `juanjose.js`, `gonzalo.js`) que sale en el menú. Pregunta de quién es el ordenador y toca **solo el suyo**. Dentro hay libertad total: forma del protagonista, colores, controles, reglas y dibujo.

- Es una clase con `static titulo`, `constructor(juego)`, `actualizar(dt, entrada)` y `pintar(ctx)`. Mantén el botón de volver al menú.
- `entrada`: `mover {x, y}` (-1 a 1), `arrastre {x, y}`, `lado` (-1, 0, 1: mitad de pantalla pulsada o flechas), `cambiarColor`, `toques [{x, y}]`.
- Puedes importar del núcleo, pero no cambiarlo: si necesitas otra versión de algo, escríbela en tu laboratorio.
- Para tener otro laboratorio, copia el archivo con otro nombre, cambia `titulo` y añade su línea a `index.js`.
- Para probarlo: `http://localhost:8080/?modo=nono`.

## Contenido: forma y opciones

- **Patrón**: `{ nombre, pulsos, alPulso(n, api) }`. `n` va de 0 a `pulsos - 1`; un pulso es media negra. `api`: `ancho`, `alto`, `jugador`, `disparar({ x, y, angulo, velocidad, color, r })`, `anillo({ x, y, cantidad, giro, velocidad, color })`. No guardes estado en el patrón: calcúlalo todo a partir de `n`.
- **Canción**: `{ nombre, bpm, alPulso(n, sonido) }`. `n` no se reinicia. `sonido`: `bombo()`, `platillo()`, `caja()`, `wobble(frecuencia, duracion, vibraciones, volumen)`, `nota(frecuencia, duracion, tipo, volumen)`.
- **Enemigo**: `{ nombre, desdeSegundo, peso, vida, velocidad, radio, xp, mover?(e, dt, api) }`. Sin `mover`, persigue al jugador. `peso` es la frecuencia con la que sale. Lo propio de cada enemigo se guarda en `e`, no en el tipo. `api`: `jugador`, `dispararEnemigo({ x, y, angulo, velocidad, color })`.
- **Arma**: `{ nombre, descripcion, espera, disparar(api, nivel) }`. `espera`: segundos entre disparos. `api`: `jugador`, `objetivo()` (puede ser `null`), `disparar({ angulo, velocidad, dano, r, vida })`.
- **Mejora**: `{ nombre, descripcion, aplicar(jugador) }`. Campos: `vida`, `vidaMax`, `velocidad`, `cadencia`, `dano`, `iman`.

## Probar algo concreto

Con `node tareas jugar` abierto:

- `http://localhost:8080/?modo=ritmo&patron=espiral&invencible=1`
- `http://localhost:8080/?modo=ritmo&cancion=base`
- `http://localhost:8080/?modo=survivor&enemigo=tirador&arma=abanico`

## Reglas técnicas

- JavaScript sin dependencias ni compilación: no instales paquetes ni añadas frameworks.
- El mundo mide 360 × 720 en ritmo; en survivor es infinito y la cámara sigue al jugador. Ángulos en radianes: 0 es derecha, `Math.PI / 2` es abajo.
- Los movimientos se multiplican por `dt` (segundos). Nada de `setTimeout`, `setInterval` ni `Date.now()` en la lógica.
- Los colores son índices (0, 1, 2) de `COLORES` en `src/config.js`. La lógica no toca el navegador (`document`, `window`), porque `comprobar` la ejecuta sin pantalla.
- Tiene que ir fluido en un móvil: sin `shadowBlur` y sin cientos de balas por pulso.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.
- Imágenes y sonidos en `recursos/`, solo propios o con licencia libre: el proyecto es público.
