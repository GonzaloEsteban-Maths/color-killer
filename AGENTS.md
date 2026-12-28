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
- **Efectos visuales** (sangre, polvo, chispas, estelas, destellos...): sigue los pasos de «Cómo añadir un efecto visual». No se hace ninguno nuevo sin que la persona lo apruebe.
- Para medir si el juego va fluido con muchas unidades: `herramientas/prueba_rendimiento.gd`. Hazlo con el cargador puesto y de una en una.
- Imágenes y sonidos solo propios o con licencia libre: el proyecto es público.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.

## Cómo añadir un efecto visual (VFX)

Todos los efectos de la pelea pasan por `juego/efectos.gd`. **No crees nodos, `GPUParticles2D`, `CPUParticles2D`, luces ni `Tween` en cada unidad:** con cientos de unidades, el juego se frena.

### 1. Propón la ficha y espera

Antes de escribir código, enseña una ficha con: nombre, unidad, cuándo sale, qué se ve, cantidad de partículas, duración, técnica, coste estimado, qué pasa en una oleada masiva y alternativa más económica. Pregunta «¿Quieres que implemente este efecto?» con estas opciones: **A** sí · **B** más económico · **C** más espectacular · **D** no · **E** modificarlo.

**El silencio no es un sí.** Haz solo lo aprobado: si se aprueban chispas, no añadas también una estela.

### 2. Dibújalo

- Los dibujos están en `disenos/efectos/efectos.png`, en casillas de 48x48 y 8 por fila. Al principio de `disenos/efectos/generar_efectos.js` pone qué hay en cada número. Reutiliza los que ya hay si sirven; `colores` los tiñe.
- Para uno nuevo, cambia el programa, sube `FILAS` si hace falta y ejecuta `node disenos/efectos/generar_efectos.js`. Los números llegan como mucho al 63.
- Una animación ocupa casillas seguidas, 7 como mucho. Lo que vuela se dibuja mirando a la derecha y lleva `"apunta": true`.
- Después, `godot --headless --path . --import`, para que Godot vea el dibujo nuevo.

### 3. Conéctalo

En `juego/efectos.gd`:

1. **`FICHAS`:** cómo es el efecto. Encima están explicados todos los campos.
2. **`AVISOS`:** cuándo sale y para quién. Hay cuatro avisos: `golpe` (quien lo da), `muerte` (quien cae), `disparo` (quien lo suelta) y `llegada` (cuando llega el proyectil).

```gdscript
"polvo_muerte": {"prioridad": BAJA, "grupo": "muerte", "agrupa": 16.0, "cantidad": 5, "dibujos": [20, 21],
	"dura": [0.3, 0.6], "tamano": [6, 12], "velocidad": [20, 60]},
```

Es solo un ejemplo: no está aprobado ni puesto en el juego. Ten en cuenta:

- `"todos"` vale para quien no tiene línea propia. **Si una unidad tiene la suya, no recibe también lo de `"todos"`:** repítelo en su lista.
- Los héroes van por su nombre (`"gorak"`) y los lobos de Ruk son `"lobo"`.
- El impacto de quien lanza algo va en `llegada`, no en `golpe`.
- Pon `prioridad`, `grupo` (`impacto`, `muerte` o `estela`) y, si pueden salir muchos juntos, `agrupa`. La sangre lleva siempre `"sangre": true`, para que se pueda quitar en Ajustes.
- La capa del suelo (`"suelo": true`) hoy solo tiene sangre, y al quitar la sangre se vacía entera. Si pones ahí otra cosa, cambia eso.
- Lo que sigue a un proyectil va en `disparo` con `"recorre": true`: se reparte solo por el camino, sin código en cada fotograma.
- Para un jefe, no hagas otra ficha: ponle `set_meta("tamano_efectos", 2.5)` y su golpe y su sangre salen más grandes.
- Si hace falta un aviso nuevo, añade una llamada a `Efectos.avisar(que, quien, donde, hacia)` donde ocurra. **La pelea no puede depender del efecto:** ni el daño, ni los tiempos, ni el azar.
- No subas los topes (1.000 partículas en el aire, 150 manchas...) para que quepa un efecto: hazlo más barato.

### 4. Pruébalo y mídelo

1. Añade el efecto a la comprobación de los aprobados de `herramientas/prueba_efectos.gd` y pásala. Tiene que acabar en `FALLOS: 0`:
   `godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_efectos.gd`
2. Míralo en el juego, en la selva y en el valle nevado, con el zoom normal. Tiene que entenderse la pelea.
3. Mide con `herramientas/prueba_rendimiento.gd`, con y sin efectos (`efectos=no` quita todos; `quita=golpe`, `disparo`, `llegada` o `muerte`, solo los de ese aviso). Prueba 100 unidades (`casos=basica`), 500 (`grande`), 500 muertes a la vez (`muertes`) y la oleada real (`real`). Repite 3 veces, alternando, y compara solo medidas con un `ritmo` parecido.
4. **Límites, sumando todos los efectos:** como mucho un 5 % más de tiempo por fotograma y un 10 % peor en el 1 % más lento. El 28 de diciembre de 2026 ya iban por el 4,6 %: abarata antes de añadir. Si se pasa, hazlo más barato y vuelve a medir. Si no se consigue, no lo pongas y ofrece otra opción.

### 5. Cuéntalo

Apunta el efecto y sus medidas en `docs/efectos-visuales.md`, y en `Spec.md` que está hecho. Enseña a la persona el antes y el después con números medidos, **nunca inventados**, y pídele que lo pruebe. Solo entonces propón el siguiente.
