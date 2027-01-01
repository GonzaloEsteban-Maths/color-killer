---
name: migrar-unidad-3d-unity
description: Método antiguo para pasar unidades de Primal Defense de Blender a Unity a mano. Retirado el 1 de enero de 2027, porque ahora se usa Meshy; pendiente de reescribir. Consúltalo solo para los tiempos de las animaciones, los límites de las articulaciones y los mapas.
---

# Migración a 3D en Unity 6.7: proceso por unidad

**Estado: retirado, pendiente de reescribir para Meshy.** No sigas estas fases. Siguen valiendo los tiempos (el golpe, a los 0,30 s), la cámara a 45°, que los codos y las rodillas doblen bien y que la unidad se siga reconociendo. Los modelos, sprites y programas que menciona están en los zips de `copia_godot/`.

**En una frase:** se parte de los modelos de Blender de `disenos/modelos/`, se mejoran hasta que aguanten verse de cerca y se llevan a Unity, comparándolos en cada paso con el sprite original.

## De dónde sale el proceso

Adapta un método pensado para **rehacer sprites 2D**: modela en 3D, pero el juego sigue enseñando imágenes. Nosotros queremos el modelo 3D dentro del juego, y eso cambia algunos pasos:

| Paso del método original | Aquí |
|---|---|
| Cuatro vistas de referencia | Ocho, sacadas del modelo que ya existe |
| Modelo base y esqueleto | El modelo base ya está; se refina y se rehace el esqueleto |
| Buscar el ángulo de la cámara | Ya se sabe: 45°. Solo se comprueba |
| Animar respetando los tiempos | Igual. El golpe cae a los 0,30 s |
| Renderizar en 8 direcciones | Solo para comparar con el original, no para el juego |
| Hornear normales, oclusión y suavidad | Sí, sobre la textura del modelo y una sola vez |
| Hornear altura | No hace falta: Unity sabe a qué altura está cada punto |
| Máscara metálica | A cero: en el Paleolítico no hay metal |
| Hornear vectores de movimiento | No hace falta: Unity los calcula con el modelo en marcha |
| 45 pasos entre 16 poses | Unity interpola en cada fotograma; hay que darle buenas poses |

## Las fases

Cada unidad pasa por todas, en orden. No se empieza una fase sin aprobar la anterior.

### 0. Vistas de referencia

1. Renderizar el `.blend` original en sus 8 direcciones, a tamaño grande y en tres momentos: reposo, golpe y caída.
2. Poner al lado los sprites del juego y el retrato.
3. Escribir la ficha de **rasgos intocables**: de tres a cinco cosas que hacen reconocible a la unidad. Para el guerrero de maza: maza enorme con piedras, piel azul al hombro, moño con hueso y espalda encorvada.

**Se aprueba** cuando una persona da por buena la ficha.

### 1. Modelo

1. Trabajar sobre una copia. El `.blend` original no se toca: es la referencia y de él salen los sprites de hoy.
2. Unir las piezas encajadas en una superficie continua, suavizar y exagerar manos, arma y cabeza.
3. Hacer primero el nivel 1. Los niveles 2 y 3 salen de él como **variantes**: mismo cuerpo y esqueleto, con piezas añadidas.
4. Sacar versiones ligeras para cuando la unidad se ve lejos.

**Se aprueba** si pasa el control de silueta en las 8 direcciones y conserva los rasgos de la ficha.

### 2. Esqueleto

Ahora los huesos están sueltos y cada pieza va pegada a uno solo. Al interpolar, una mano iría en línea recta de una pose a otra, sin seguir el arco del brazo.

1. Dar jerarquía a los huesos: cadera, columna, hombro, brazo, mano y arma.
2. Repartir el peso en codos, rodillas, cuello y cola para que doblen.
3. Compartir un esqueleto por familia: tropas humanas, dinosaurios de dos patas, cuadrúpedos, voladores y jinetes.

**Se aprueba** si, con las animaciones antiguas pasadas al esqueleto nuevo, las poses siguen coincidiendo con las originales.

### 3. Cámara

Medido con las cuatro poses de reposo en 8 direcciones. Cuánto coincide la silueta con la del juego según la inclinación:

| Ángulo | 39° | 43° | 44° | **45°** | 46° | 47° | 51° |
|---|---|---|---|---|---|---|---|
| Guerrero de maza | 82,5 % | 93,2 % | 96,2 % | **99,2 %** | 96,6 % | 93,1 % | 81,0 % |
| Triceratops | 86,2 % | 94,7 % | 97,2 % | **99,7 %** | 97,1 % | 94,5 % | 85,2 % |

- **Cámara de control:** ortográfica, a 45° y con los pies en el `apoyo` de la ficha. No se cambia nunca, o las medidas dejan de valer.
- **Cámara del juego:** parte de esos 45°. Se puede probar con algo de perspectiva, pero se decide una vez para todo el juego, no por unidad.
- **Ojo con el suelo:** en Godot las unidades se ven inclinadas, pero el suelo se dibuja sin aplastar. En 3D real a 45°, la misma distancia hacia el fondo ocupa en pantalla un 29 % menos. Propuesta: conservar las distancias y alcances, y aceptar que el mapa se vea más achatado.

### 4. Animación con los tiempos originales

El golpe sale de `referencia_godot/juego/unidad.gd`: ataque de 6 fotogramas a 10 por segundo, con el daño en el fotograma 3 (`FOTOGRAMA_GOLPE`).

| Momento | Tiempo | Paso de la pelea (60 por segundo) |
|---|---|---|
| Empieza el ataque | 0 s | 0 |
| **Impacto, o sale el proyectil** | **0,30 s** | **18** |
| Termina | 0,60 s | 36 |

1. Las 6 poses de ahora se conservan en su sitio y se añaden intermedias: preparación, arco del arma, impacto y recuperación. Unas 16 por ataque es un buen punto de partida.
2. En caminar, reposo, daño y caída también se añaden poses, sin cambiar la duración.
3. **El daño lo decide la pelea, no la animación.** En Unity se aplica en el paso 18, aunque el dibujo vaya lento o la unidad esté lejos.
4. Se mantienen los 0,60 s del ataque aparte de la `pausa` entre golpes, que es distinta en cada unidad.
5. **Un cuerpo creíble manda sobre el sprite.** En pequeño no se nota un codo doblado al revés, pero en 3D sí. Si una pose original pide algo que un cuerpo no puede hacer, se corrige aunque la silueta se parezca menos:
   - Codos y rodillas doblan solo hacia su lado y no pasan de unos 140°. Una parte del cuerpo no atraviesa otra, ni el arma el cuerpo: se admiten roces de hasta 4 cm donde algo se apoya o se aprieta y de 1,5 cm en la cara, y se apuntan en la ficha.
   - Se cambia solo lo que falla, y se conservan los tiempos, los pies y los rasgos de la ficha.
   - Se mide en todos los pasos, no solo en las poses clave, y se mira en vídeo a cámara lenta: el control de silueta no ve estos fallos.
6. La hoguera y las torretas tienen sus propios tiempos, en `referencia_godot/juego/edificio.gd`. Hay que mirarlos al llegar a ellas.

**Se aprueba** si el arma toca al rival a los 0,30 s, las poses clave pasan el control de silueta (o su excepción, en la fase 6), los pies no patinan y ninguna articulación se dobla de forma imposible.

### 5. Color y mapas

Se hornea del modelo detallado al ligero, **una vez por unidad**:

| Mapa | Para qué |
|---|---|
| Color | Pintado a mano, con los tonos de `paleta.json` por zonas |
| Normales | Pelo, arrugas, vetas del hueso y costuras |
| Oclusión | Axilas, pliegues, debajo del pelo y entre las placas |
| Suavidad | Mate en piel y cuero; algo de brillo en dientes, cuernos, ojos y piedra tallada |
| Zona de tribu | Dónde va el azul, que es solo de la tribu |

- Oclusión, suavidad y zona de tribu van en los canales de **una sola imagen**, y todo en **un solo material**. Ahora cada unidad usa entre 5 y 13.
- No se pintan luces ni sombras en el color: la luz la pone Unity.
- La niebla que tapa los pies y no la cabeza se hace en Unity con la altura real de cada punto.

**Se aprueba** si cada zona conserva su color y la unidad se reconoce a la distancia normal de juego.

### 6. Render en 8 direcciones: el control

Es lo que impide alejarse del original sin darse cuenta. Después de cada fase:

1. Renderizar la unidad nueva con la cámara de control, en las 8 direcciones y en todas las poses originales.
2. Medir cuánto coincide la silueta con el sprite del juego.
3. Montar una lámina con original, versión nueva y diferencia.
4. Un segundo agente, que no haya hecho el cambio, mira la lámina con la ficha de rasgos y aprueba o devuelve con motivos.

| Silueta (pose peor, no la media) | Qué se hace |
|---|---|
| 95 % o más | Pasa |
| Entre 88 % y 95 % | Pasa solo si una persona aprueba el cambio |
| Menos de 88 % | Se devuelve |

**Excepción: poses corregidas a propósito.** Si la silueta baja del 88 % solo porque se ha corregido una postura imposible (fase 4), no se devuelve. Pasa si:

1. Una persona ve el vídeo y aprueba la postura nueva.
2. La ficha apunta qué animación cambia, por qué y cuánto coincide ahora.
3. Las demás animaciones siguen cumpliendo la tabla.

Desde entonces, esa animación se compara también con la versión aprobada, para notar si vuelve a cambiar sin querer. En el guerrero de maza 1 pasó con los brazos de andar y de reposo: su peor pose se queda en el 62 % y el 66 %.

Estos límites son **provisionales** y se ajustan con el piloto. Como referencia, un solo grado de cámara ya baja la coincidencia al 96-97 %.

### 7. Unity 6.7

1. Importar modelo, esqueleto, animaciones y mapas con un programa, siempre con los mismos ajustes.
2. Montar la unidad con su versión ligera, su sombra y sus tiempos.
3. **Interpolación:** la hace Unity entre las poses de la fase 4, en cada fotograma que se ve.
4. **Desenfoque de movimiento:** probarlo solo en los golpes y comparar con y sin él. Con cientos de tropas puede emborronar la pelea, y tiene que poder quitarse en Ajustes.
5. **Estela del arma:** es un efecto visual nuevo, así que antes se propone su ficha y se aprueba.
6. Medir con 100 y 500 unidades, en el portátil y con el cargador puesto.

**Se aprueba** cuando una persona la prueba en Unity, la pelea se entiende y va fluida.

## Quién hace cada cosa

| Quién | Qué |
|---|---|
| Programas | Vistas, control de silueta, horneado, exportación e importación |
| Claude Code con Blender | Modelo, esqueleto y animación |
| Segundo agente | Revisar las láminas. No corrige: aprueba o devuelve |
| Persona | Rasgos intocables, cambios de silueta, héroes y jefes, y prueba final |

Las IA que crean un modelo desde una imagen quedan para ideas o piezas sueltas. Antes de usar una, hay que comprobar que su licencia permite publicarlo y vale en la Unión Europea.

## Orden de trabajo

1. **Piloto:** guerrero de maza 1 y triceratops, hasta verlos acabados en Unity. Sirve para ajustar los límites y saber cuánto cuesta cada unidad.
2. Guerrero de maza 2 y 3, para probar las variantes.
3. Resto de tropas humanas.
4. Dinosaurios y lobo.
5. Jinetes.
6. Héroes y jefes, con más trabajo a mano.
7. Edificios.

## Qué está comprobado y qué no

- **Comprobado:** los 50 `.blend` abren en Blender 5.3.1 y tienen esqueleto y animaciones. El guerrero de maza 1 y el triceratops pasan a GLB y dan los mismos sprites de reposo que el `.blend`.
- **Sin comprobar:** las demás unidades y animaciones en GLB, la importación en Unity 6.7, el rendimiento y cuánto se tarda por unidad.
- **Fuera de este documento:** pasar a Unity el código, los mapas, la interfaz y los efectos.
