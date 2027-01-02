---
name: animar-esqueletos
description: Anima en Blender, por Python y sin abrir la ventana, modelos de Meshy con esqueleto (Idle, Run, Attack y Death) y los lleva a Unity como FBX con un clip por animación, con el mismo método que el raptor y el gallimimus. Úsala siempre que se pida animar, poner huesos, esqueleto o mandíbula, retocar cómo corre, ataca, respira o muere una unidad, arreglar pies que atraviesan el suelo, patas que doblan al revés o piel que se estira, o traer un modelo animado de Meshy a Unity, aunque solo se diga «haz que se mueva» o «dale vida al triceratops».
---

# Animar esqueletos

Los movimientos se escriben en Python y el programa mide cada fotograma. Así el resultado se repite, se corrige cambiando un número y sirve para varios animales. A la persona le gustaron el raptor y el gallimimus: son la referencia.

## Qué camino seguir

| Modelo | Qué hacer |
|---|---|
| Dinosaurio de dos patas con esqueleto de Meshy | Escribir su ficha en `scripts/animar_dinosaurios.py`. Las animaciones ya valen: se adaptan al largo de sus patas y a sus huesos |
| Retocar una animación que ya existe | Cambiar los números de `idle`, `run`, `attack` o `death`. Afecta a **todos** los animales: regenéralos y míralos todos |
| Animal de cuatro patas | `scripts/animar_cuadrupedos.py`, hecho con el triceratops. Lee antes `references/otros-cuerpos.md` |
| Persona con arma a dos manos | `scripts/animar_personas.py`, hecho con el guerrero de maza. Lee antes `references/otros-cuerpos.md` |
| Modelo sin esqueleto | Ponérselo en Meshy, que dobla la piel algo mejor que uno hecho de cero. Gasta créditos: di cuántos y pide permiso |

Lee antes las normas de `unity/Assets/Modelos/LEEME.md`. Si algo sale mal, `references/problemas.md` dice la causa y el arreglo de cada fallo que ya apareció.

## 1. Conseguir el modelo

Hace falta el `.glb` **con esqueleto**, que en la web de Meshy lleva el icono de animación. La conexión de Meshy con la IA no siempre enseña los que se hicieron en la web. Si no aparece, pide el enlace, y pide permiso antes de descargar.

Guarda el `.glb` fuera del proyecto. El programa toma la textura de `unity/Assets/Modelos/ANIMAL/ANIMAL.png`, que tiene que existir ya.

## 2. Inspeccionar

Los comandos van desde la raíz del proyecto, en Git Bash. Usa rutas `C:/...`, no `/tmp`.

```bash
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
K=.claude/skills/animar-esqueletos/scripts
"$B" -b --factory-startup -P $K/inspeccionar_modelo.py -- modelo.glb LARGO carpeta
```

`LARGO` son los metros de la nariz a la cola. Sale de `Spec.md` o de la lista `Figuras` de `EscenaPrueba.cs`; si no está, pregúntalo.

Da el árbol de huesos con su sitio y tres imágenes: huesos numerados de perfil y de frente, y la cabeza con una cuadrícula en metros. Míralas: el animal debe mirar a la izquierda en el perfil.

## 3. Escribir la ficha

Añade el animal a `FICHAS`. El comentario de encima explica cada dato y el gallimimus es el mejor ejemplo.

- **Huesos:** Meshy numera distinto en cada modelo, así que no copies los números de otro. Lado L es x positiva. Hay que nombrarlos todos; el programa se para y dice cuáles faltan.
- **Nombres:** `cadera`, `columna_N`, `pecho`, `cuello_N`, `cabeza`, `cola_N`, y por lado `clavicula`, `brazo`, `antebrazo`, `mano`, `dedo_a1`…, `muslo`, `espinilla`, `metatarso`, `dedos`. Los números crecen desde el cuerpo hacia la punta. `dedos` es el que empieza donde el pie apoya en el suelo.
- **Boca:** Meshy no pone mandíbula; la añade el programa. Lee en `cabeza.png` de cuatro a seis puntos de la línea de los labios. `piso` va entre la barbilla y las manos.
- **Boca cerrada y maciza** (`cerrada=True`): se corta por los labios y se pinta oscura por dentro. Ábrela poco, con `abre` cerca de 0,45, o la piel se estira.

## 4. Generar y medir

```bash
"$B" -b --factory-startup -P $K/animar_dinosaurios.py -- ANIMAL_meshy carpeta modelo.glb fotos
```

Lanza varios animales a la vez con `&` y `wait`. Quita `fotos` mientras ajustes números. Tiene que acabar en `LISTO`.

| Medida | Bien | Referencia |
|---|---|---|
| Rodilla y tobillo | Positivos. Hasta −3° es una pata recta | Siempre positivos en los de Meshy |
| Suelo | Nada por debajo de −1,5 cm. Death acaba en 0 | −1,4 cm |
| Último igual que el primero, en Idle y Run | 0,00000 m, y primer paso parecido al último | 0,171 y 0,175 |
| Piel estirada, el 1 % peor | Idle 4 %, Run 42 %, Attack 28 %, Death 33 % o menos | Raptor y gallimimus |
| Avisos de pata | «Encogida» se admite en Death y en Run; «estirada», solo en Death | De 0,38 a 0,40 al encogerse |

Si la piel estirada pasa de la referencia, deciden las fotos: el triceratops llega al 46 % y el guerrero al 79 %, y no se nota.

## 5. Mirar las fotos

Las medidas no ven si queda feo. Mira todas las hojas, perfil **y** frente, de los cuatro clips:

- **Idle:** respira sin que los pies se muevan; la cola va con retraso de la base a la punta.
- **Run:** patas alternas, cabeza estable, cola compensando a la cadera. No avanza: lo mueve el juego.
- **Attack:** se agacha, salta con la boca abierta, la cierra al morder y vuelve al sitio.
- **Death:** cae de lado de una vez, sin flotar ni rebotar, y se queda quieto. **El cuello y la cola se vencen hacia el lado al que cae** y llegan al suelo un poco después que el cuerpo. Si acaban rectos, parece un muñeco tieso: es lo que la persona corrigió en el triceratops.

Arregla y repite los pasos 4 y 5. Tras el último cambio, vuelve a mirar: un arreglo suele mover otra cosa.

## 6. Llevarlo a Unity

1. Copia el FBX a `unity/Assets/Modelos/ANIMAL/`. Si ya había uno, **conserva su `.meta`**, que guarda la importación y los enlaces de las escenas.
2. Añádelo a `Figuras` en `unity/Assets/Editor/EscenaComparar.cs`, separado unos 5 m de los demás. Lleva una lista de materiales, en el mismo orden que las partes de la malla.
3. Comprueba y rehaz la escena. Con el editor abierto este comando no sirve: no lo cierres sin preguntar; recompila y lanza `EscenaComparar.Montar` con `unity command`. Con el editor cerrado:

```bash
"/c/Program Files/Unity/Hub/Editor/6000.7.1f1/Editor/Unity.exe" -batchmode -quit -projectPath unity \
  -executeMethod EscenaComparar.Comprobar -foto "C:/carpeta" -logFile "C:/carpeta/unity.log"
grep 'CLIP\|error CS\|Exception' "C:/carpeta/unity.log"
```

Deben salir los cuatro clips de cada animal a 30 fps, con bucle solo en Idle y Run. Las fotos de este paso no sirven para juzgar el movimiento: salen todas iguales.

4. Rehacer la escena cambia su archivo aunque no haya animales nuevos; es normal.
5. Ábrelo con el menú **Primal Defense > Comparar esqueletos** y míralo en marcha. Déjalo sin pausa para la persona.

Para ponerlo en el juego, escribe `animado = "ANIMAL_meshy"` en su línea de `Figuras`, en `EscenaPrueba.cs`, y rehaz la escena de prueba: crea el controlador y cambia el prefab, como en el raptor.

## 7. Enseñarlo y apuntarlo

Di en español sencillo qué va a ver y qué teclas usar (1 a 4, E para los huesos, espacio para parar), y cuenta lo que no haya quedado perfecto. Apunta en `unity/Assets/Modelos/LEEME.md` los huesos y la velocidad natural de Run, y en `docs/estado-migracion.md` lo terminado. Se guarda cuando le guste.

## Lo que hay que tener presente

- **El golpe:** la norma del juego es golpe a los 0,30 s y ataque de 0,60 s. El ataque actual muerde a los 0,43 s y dura 0,80 s. Una unidad nueva va siempre con la norma: `Pelea.cs` da el golpe a los 0,30 s a todas. Para pasar a la norma este ataque basta con cambiar en `CLIPS` `attack` por `lambda f, N: attack(c(f, (0, 0), (9, 13), (18, 24)), 24)` y 24 por 18.
  Está probado en el gallimimus. En `fotos`, las del final saldrán repetidas.
- **Los pies patinan** si la velocidad del juego no es la natural de Run. En Unity se ajusta el ritmo del clip: velocidad real entre velocidad natural.
- **Ejes:** en Blender el animal mira hacia −Y, que es +Z en Unity.
