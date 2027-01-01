# Cómo añadir un efecto visual (VFX)


El motor es `juego/efectos.gd` y todo lo que se ajusta (qué se ve, cuánto dura, cuántas partículas, con qué fuerza) está en `juego/efectos_fichas.gd`. **No crees nodos, `GPUParticles2D`, `CPUParticles2D`, luces ni `Tween` en cada unidad:** con cientos de unidades, el juego se frena.

## 1. Propón la ficha y espera

Antes de escribir código, enseña una ficha con: nombre, unidad, cuándo sale, qué se ve, cantidad de partículas, duración, técnica, coste estimado, qué pasa en una oleada masiva y alternativa más económica. Pregunta «¿Quieres que implemente este efecto?» con estas opciones: **A** sí · **B** más económico · **C** más espectacular · **D** no · **E** modificarlo.

**El silencio no es un sí.** Haz solo lo aprobado: si se aprueban chispas, no añadas también una estela.

## 2. Dibújalo

- Los dibujos están en `disenos/efectos/efectos.png`, en casillas de 48x48 y 8 por fila. Al principio de `disenos/efectos/generar_efectos.js` pone qué hay en cada número; del 48 en adelante, en los `trozos_*.js`, uno por tema. Reutiliza los que ya hay si sirven; `colores` los tiñe.
- **Píxel art:** pocos fotogramas y pocos colores (hueso, fuego, piedra, madera, sangre, polvo). Nada de morado, neón ni círculos difuminados. `"tamano"` solo puede ser 24, 12, 8 o 4, y el mismo al nacer que al morir: así el píxel mide lo mismo que el de las tropas. Lo que crece se dibuja en varios fotogramas.
- Para uno nuevo, cambia el programa, sube `FILAS` si hace falta y ejecuta `node disenos/efectos/generar_efectos.js`. Los números llegan como mucho al 127.
- Una animación ocupa casillas seguidas, 7 como mucho. Lo que vuela se dibuja mirando a la derecha y lleva `"apunta": true`.
- Después, `godot --headless --path . --import`, para que Godot vea el dibujo nuevo.

## 3. Conéctalo

En `juego/efectos_fichas.gd`, que tiene cuatro partes (golpes, poderes y héroes, edificios, momentos y ambiente), cada una con su lista:

1. **`FICHAS`:** cómo es el efecto. Encima están explicados todos los campos.
2. **`AVISOS`:** cuándo sale y para quién. Los de la pelea son `golpe` (quien lo da), `herida` (quien lo recibe, si no es un edificio), `muerte` (quien cae), `disparo` (quien lo suelta), `llegada` (cuando llega el proyectil), `desplome` (el cuerpo toca el suelo) y `restos` (el cuerpo se deshace). Los demás: `poder`, `habilidad`, `mella`, `levantar`, `mejorar`, `vender`, `derrumbe`, `paso` y `momento`.

```gdscript
"polvo_muerte": {"prioridad": BAJA, "grupo": "muerte", "agrupa": 16.0, "cantidad": 5, "dibujos": [20, 21],
	"dura": [0.3, 0.6], "tamano": [4, 4], "velocidad": [20, 60]},
```

Es solo un ejemplo: no está aprobado ni puesto en el juego. Ten en cuenta:

- `"todos"` vale para quien no tiene línea propia. **Si una unidad tiene la suya, no recibe también lo de `"todos"`:** repítelo en su lista.
- Los héroes van por su nombre (`"gorak"`), los lobos de Ruk son `"lobo"` y cada dinosaurio va por su aspecto (`"anquilosaurio"`), aunque por dentro sea otro.
- El impacto de quien lanza algo va en `llegada`, no en `golpe`.
- Pon `prioridad`, `grupo` (`impacto`, `herida`, `muerte` o `estela`) y, si pueden salir muchos juntos, `agrupa`. La sangre lleva siempre `"sangre": true`, para que se pueda quitar en Ajustes.
- La capa del suelo (`"suelo": true`) tiene sangre, grietas, quemaduras y escombros. Al quitar la sangre solo se va lo que lleva `"sangre": true`.
- Lo que sigue a un proyectil va en `disparo` con `"recorre": true`: se reparte solo por el camino, sin código en cada fotograma.
- Un jefe tiene su propia ficha, dibujada a su tamaño (`impacto_sarka`): no estires la de otro.
- **El golpe en el cuerpo** (destello, retroceso, pausa, caída y cuerpo que se deshace) lo hacen `juego/figura.gd` y `figura.gdshader`. Sus tiempos están en `GOLPE`, `FUERZA` y `CUERPOS`. El daño es inmediato: `pendiente` solo hace que la barra de vida baje cuando llega el proyectil.
- **Proyectiles:** los pinta todos `juego/proyectiles.gd` de una vez y se reutilizan. Uno nuevo es una fila en `disenos/efectos/generar_proyectiles.js` y una línea en `VUELO`.
- **Vibración:** `Efectos.temblar(cual, donde)`, con su línea en `TEMBLOR`. Solo para explosiones y jefes. Todo lo que vibre o destelle tiene que respetar `Efectos.sacudidas`, que se elige en Ajustes.
- Si hace falta un aviso nuevo, añade una llamada a `Efectos.avisar(que, quien, donde, hacia)` donde ocurra. **La pelea no puede depender del efecto:** ni el daño, ni los tiempos, ni el azar.
- No subas los topes (1.000 partículas en el aire, 150 manchas...) para que quepa un efecto: hazlo más barato.

## 4. Pruébalo y mídelo

1. Añade el efecto a `APROBADOS`, en `herramientas/prueba_efectos.gd`, y pásala. Tiene que acabar en `FALLOS: 0`:
   `godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_efectos.gd`
2. Míralo en el juego, en la selva y en el valle nevado, con el zoom normal. Tiene que entenderse la pelea.
3. Mide con `herramientas/prueba_rendimiento.gd`, con y sin efectos (`efectos=no` quita todos; `quita=golpe`, `herida`, `disparo`, `llegada`, `muerte`..., solo los de ese aviso; `quita=golpe/lancero_1`, solo los de esa unidad). Si la unidad no sale en esos casos, ponla con `tropas=`. Prueba 100 unidades (`casos=basica`), 500 (`grande`), 500 muertes a la vez (`muertes`) y la oleada real (`real`). Repite 3 veces, alternando, y compara solo medidas con un `ritmo` parecido.
4. **No hay un máximo de coste:** la persona lo quitó. Pero mide siempre y cuéntale lo que cuesta. Si el juego se nota peor, dilo y ofrece una versión más barata.

## 5. Cuéntalo

Apunta el efecto y sus medidas en `docs/efectos-visuales.md`, y en `Spec.md` que está hecho. Enseña a la persona el antes y el después con números medidos, **nunca inventados**, y pídele que lo pruebe. Solo entonces propón el siguiente.
