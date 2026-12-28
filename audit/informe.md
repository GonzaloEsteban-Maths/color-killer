# Auditoría del juego

28 de diciembre de 2026, sobre la versión `adc521e` (la de los Arqueros). No se ha tocado nada del juego: todo lo creado está en `audit/`.

**Cómo leerlo.** *Confirmado* = visto en una captura, medido o leído en el código. *Sospecha* = falta comprobarlo. Las partidas las ha jugado un robot que compra y coloca con las reglas del juego: sirve para comparar estrategias, no para saber si divierte. Esfuerzo: **S** un cambio pequeño, **M** varios cambios enlazados, **L** un bloque de trabajo grande.

**Dos aclaraciones sobre tu encargo.** El juego no es medieval, es del Paleolítico, y `Spec.md` pide evitar lo medieval. Y no usa 3D mientras se juega: los modelos se hacen en Blender y se fotografían en 8 direcciones. Tu camino «b» ya es el que sigue el proyecto.

## 1. Veredicto

1. El dibujo del mundo es bueno y tiene personalidad; lo que parece genérico es lo que lo rodea: paneles, letras, pergaminos y un claro marrón vacío.
2. Como juego, hoy es flojo: se decide todo antes de pulsar «Iniciar oleada» y luego se mira.
3. Entre el 70 % y el 80 % de cada batalla es esperar, casi un minuto por oleada, a que los dinosaurios lleguen andando.
4. Casi cualquier mezcla de tropas bien colocada gana, y seis arqueros mejorados aguantan siete oleadas sin que toquen la hoguera: elegir importa poco.
5. El rendimiento aguanta las oleadas actuales con tirones en un portátil lento; con 250 enemigos se hunde. La culpa es del cálculo de la pelea, no de los gráficos.

## 2. Los 3 problemas que más daño hacen

1. **No hay nada que hacer durante la oleada.** Unos 57 segundos de caminata, de 3 a 31 de pelea y ninguna orden posible salvo acelerar o gastar un poder.
2. **Las decisiones tienen una sola respuesta buena.** Colocar delante gana y colocar detrás pierde. Las oleadas son siempre las mismas y los enemigos, solo dos.
3. **La interfaz rompe la identidad.** El menú de pintura rupestre promete un juego único; al empezar aparecen paneles redondeados con la letra de serie de Godot.

El rendimiento va cuarto: pasa a ser el primero si queréis oleadas de 100 o más.

## 3. Hallazgos

### Fase 0. Cómo está hecho

1. Godot 4.8, GDScript, 2D, modo gráfico «Compatibility».
2. `menu.tscn` abre la selva (`nivel_oblicuo.tscn`) o el valle nevado (`nivel_nevado.tscn`).
3. El volcán aún abre el modo antiguo, `prueba.tscn`.
4. `nivel_oblicuo.gd` está construido encima de `prueba.gd`.
5. Los modelos de Blender se convierten en hojas de dibujos, con las sombras aparte.
6. Bucle: preparar, iniciar oleada, pelea, premio; 10 oleadas y una jefa.
7. Cada unidad piensa 60 veces por segundo en `unidad.gd` y se mueve con `movimiento.gd`.
8. `figura.gd` dibuja una copia de cada unidad en la vista diagonal.
9. `efectos.gd` pinta todos los efectos juntos y baja la calidad solo si va lento.
10. `interfaz.gd` hace los paneles y `bendiciones.gd`, las cartas.

Capturas en `audit/capturas/`: `01_menu`, `03_inicio`, `04_menu_construir`, `05_panel_campamento`, `07_oleada5_manada`, `09_oleada10_zoom1`, `10_bendicion`, `11_jefa`, `12_derrota`, `13_victoria`. Las de la nieve empiezan por `nieve_`.

### Fase 1. Identidad visual

> **Los nueve problemas de esta tabla se arreglaron el 29 de diciembre de 2026**, con la dirección de arte 1. La tabla y las capturas son de antes. Lo decidido está en `Spec.md`, «Identidad visual».

| Problema | Evidencia | Efecto en el jugador | Solución | Esfuerzo |
|---|---|---|---|---|
| **La interfaz parece una aplicación.** Cajas redondeadas iguales y la letra de serie de Godot | Confirmado. `05_panel_campamento`; `interfaz.gd:315` (esquinas de radio 7); no hay letra puesta | Es lo que más «hecho con IA» parece, y ocupa un cuarto de la pantalla | Paneles de piedra, cuero y hueso dibujados en píxel, sin cajas repetidas, y una letra propia | M |
| **Tres estilos de letra y objetos de otra época** | Confirmado. `01_menu` (FingerPaint, `menu.gd:5`), `05_panel_campamento` (la de Godot), `10_bendicion` (Alegreya, `bendiciones.gd:106`). Las cartas son pergaminos | Parecen tres juegos. El pergamino es de fantasía medieval | Las bendiciones, pintadas en la pared de la cueva como el menú. Una letra para títulos y otra para números | M |
| **El centro del mapa está vacío.** Octógono marrón con 5 tonos y caminos de esquinas rectas | Confirmado. `03_inicio`; medido con `pixeles.gd` | Lo que más se mira es lo menos interesante | Huellas, ceniza, huesos, pieles a secar y bordes irregulares. Que el suelo cambie con los campamentos | M |
| **El mapa no se mueve.** Agua, hierba y árboles son una sola imagen fija | Confirmado. Nodo `$Mapa` de `nivel_oblicuo.tscn` | Durante el minuto de espera parece una foto | Agua en 3 o 4 pasos, humo y algún animal lejano. Cada efecto, con su ficha y tu aprobación | S-M |
| **Los píxeles bailan con el zoom de serie.** El juego arranca a 0,75 y suaviza | Confirmado. `camara_oblicua.gd:6` y `:70`. Al mover un dibujo un píxel cambia de color el 6,7 % de sus puntos a 0,75, el 8 % a 0,5 y **0 % a 1 y a 2** | Unidades algo borrosas y con temblor | Usar solo aumentos exactos: 1, 2 y 3 | S |
| **Se mezclan tamaños de píxel** | Confirmado. En pantalla, un píxel de unidad mide 0,75; el de un icono, unos 1,7; el de un retrato, unos 2,3. Sarka es un dibujo agrandado | Las piezas no parecen del mismo dibujo; la jefa se ve más basta | Dos tamaños como mucho: mundo e interfaz. Volver a sacar a Sarka de Blender a su tamaño | M |
| **En la nieve, tropas y claro tienen la misma claridad** | Confirmado. Guerrero 0,221 y suelo 0,221; en la selva, 0,221 y 0,139. `nieve_09_oleada10_zoom1` | Solo el azul separa a las tropas del suelo | Oscurecer el claro nevado o aclarar el borde de las tropas | S |
| **Una cuarta parte de la pantalla es negra** | Confirmado. `project.godot`: base 960x720. A 1920x1094 la imagen mide 1458 de ancho | El mapa grande se ve por una ventana pequeña | Base panorámica con los paneles recolocados | M |
| **El final no se celebra ni se explica** | Confirmado. `12_derrota`: una línea arriba (`prueba.gd:129`), y el retrato sigue con el fuego encendido a 0 / 1000 | Se pierde sin saber por qué | Pantalla de final: por qué camino entraron, qué tropa hizo más daño, qué faltó | S-M |

**Lo que no es un problema.** Las figuras no son formas básicas: cada una usa entre 9 y 21 colores. Las siluetas se distinguen, no hay emojis y la cámara es siempre la misma, cercana a tus referencias.

#### Los tres caminos técnicos

| Camino | Resultado visual | Rendimiento | Trabajo |
|---|---|---|---|
| a) 3D en directo, pixelado después | Giros suaves, pero más temblor y peor control de cada píxel | La tarjeta gráfica tiene margen (menos de 8 ms en todas las pruebas), pero no arregla la pelea, que es lo que frena. *Coste no medido* | L: rehacer cámara, luces, mapas y unidades |
| **b) Modelos fotografiados en 8 direcciones (el actual)** | El más cercano a StarCraft y AoE. Píxel controlado | Barato de dibujar: unos 2-3 ms de gráfica con 250 enemigos. Gasta memoria: 689 MB de vídeo en la oleada 10 | S-M: ya está montado; falta pulir |
| c) Terreno 3D con unidades dibujadas | Relieve real, pero hay que casar dos luces y dos píxeles | Parecido a b. *Coste no medido* | L: rehacer los mapas |

**Recomiendo seguir con b.** El aspecto genérico no viene de los modelos, así que cambiar de técnica costaría mucho y no lo arreglaría.

#### Tres direcciones de arte

| | 1. La cueva cuenta la partida | 2. La última hoguera | 3. Tribu de hueso y piel |
|---|---|---|---|
| **Idea** | La batalla es el relato que alguien pinta en la pared | Fuera del fuego hay noche | Todo está hecho con lo cazado |
| **Paleta** | Ocre, rojo óxido, carbón y blanco hueso; el azul, solo para la tribu | Azules noche y naranja de brasa | Marfil, cuero, turquesa y rojo sangre |
| **Silueta** | Las actuales, con borde de carbón | Contornos con luz de fuego y ojos en la oscuridad | Cascos, colmillos y estandartes exagerados |
| **Interfaz** | Pared pintada; las bendiciones son dibujos rupestres | Piedras alrededor del fuego; la vida es la llama | Colmillos, pieles cosidas y cuentas |
| **Rasgo reconocible** | **Cada oleada superada se pinta en un mural que ves al ganar o perder** | La luz se encoge al perder vida | El poblado crece con los huesos de los vencidos |
| **Coste** | M: aprovecha el menú | L: exige luces y vigilar que se vea bien | M-L: rehacer unidades y edificios |

**Recomiendo la 1.** Ya tienes lo más difícil, que es una idea propia, en el menú. Solo falta que siga dentro del juego, y no obliga a rehacer ninguna unidad.

### Fase 2. Diversión

**Decisiones reales**

| Decisión | Cuándo | ¿Más de una respuesta buena? |
|---|---|---|
| Qué campamentos construir | Antes de la oleada | Sí, pero casi todas ganan |
| Dónde colocar | Antes de la oleada | No: delante gana, detrás pierde |
| Qué mejorar | Antes de la oleada | Sí en teoría; el efecto no lo he aislado |
| Bendición | 2 veces por partida | Sí, pero apenas cambia el resultado: hoguera a 980, 980 y 990 |
| Poder de un solo uso | En combate, si lo elegiste | Sí |
| Acelerar | En combate | No es una decisión, es saltarse la espera |

En unos 14 minutos de batalla, el jugador decide **como mucho una o dos veces**. Todo lo demás ocurre en las pausas.

**Tropas** (por escuadrón de nivel 1; vida y daño salen de `unidad.gd`)

| Tropa | Precio | Daño/s | Vida | Daño/s por 100 monedas | Con una sola clase de tropa |
|---|---|---|---|---|---|
| Guerreros (5) | 100 | 75 | 600 | 75 | Pierde en la 10 |
| Lanceros (3) | 120 | 40 | 180 | 33 | Pierde en la 10 |
| **Arqueros (2)** | 150 | 33 | 140 | 22 | **Gana**, con la hoguera a 45 |
| Hechiceros (2) | 180 | 15, en área | 100 | 8 | Pierde en la 9 |
| Mamut (1) | 250 | 20 | 600 | 8 | Pierde en la 7 |

**Enemigos.** Raptor: 70 de vida, 10 de daño, velocidad 2,5. Triceratops: 400, 25 y 1,2, con el primer golpe doble. Sarka, la jefa: 8.000 y 60. En las oleadas mezcladas todos van a 2,2 (`nivel_oblicuo.gd:48`), así que se pierde incluso la diferencia de velocidad.

**Oleadas** (raptores + triceratops): 4 · 7 · 10 · 10+1 · 15+1 · 18+2 · 24+2 · 26+4 · 34+5 · 45+8 · jefa. Son iguales en todas las partidas.

**Economía.** 800 monedas al empezar, 150 por oleada y 6 o 20 por enemigo. La partida equilibrada gasta unas 3.860. Con solo arqueros **sobran 2.808**: no hay en qué gastarlas.

| Problema | Evidencia | Efecto en el jugador | Solución | Esfuerzo |
|---|---|---|---|---|
| **Se espera mucho más de lo que se pelea** | Confirmado. En la partida equilibrada, el primer contacto llega a los 52-59 s y la pelea dura 7-23 s; con la jefa, 109 s y 31 s. El 80 % es espera | Aburre desde la oleada 1. Acelerar lo tapa, no lo arregla | Cambio 1 y cambio 2 | S-M |
| **No se puede mandar en combate** | Confirmado. Construir y mover se cierran al empezar la oleada | Lo de «RTS» se queda en la vista, el minimapa y la selección | Cambio 1 | M |
| **Los Arqueros dominan** | Confirmado con el robot. **6 arqueros mejorados superan la oleada 7 con la hoguera intacta.** Es la única tropa que gana sola. Las mezclas con ellos acaban en 940-1000; sin ellos, en 630 | Quien lo descubra repetirá siempre lo mismo | Que necesiten a alguien delante: menos alcance, o un enemigo que vaya a por ellos | S |
| **El Mamut es la peor compra** | Confirmado. La vida de 5 guerreros con un cuarto del daño, por 2,5 veces el precio. Sin mamuts se acaba igual de bien (1000 frente a 980) | La tropa más vistosa decepciona | Darle un oficio propio: empujar, o frenar a los triceratops | S-M |
| **Las mesetas nuevas aún no son una buena opción** | Confirmado con un solo sitio. Equilibrado con tiradores arriba: 690; delante: 980. Los arqueros arriba y solos pierden en la 5. A cambio, ahí nada puede tocarlos, porque todos los enemigos pelean cuerpo a cuerpo | Es la mejor idea táctica del juego y no compensa | Enemigos que se paren a atacar bajo la meseta, o ventaja de daño desde arriba | S-M |
| **«Difícil» no se nota con un ejército equilibrado** | Confirmado con el robot. En la nieve los enemigos tienen 1,4 veces más vida, pero la hoguera acaba intacta (1000), como en la selva (980). Antes de los Arqueros era incluso más fácil: 1000 frente a 700-820. Solo castiga a los ejércitos de una clase: los arqueros solos pierden contra la jefa. *Sospecha:* ayuda que los caminos se junten antes de llegar | La etiqueta engaña | Atacar por dos sitios separados | S |
| **El juego promete algo que no hace.** «Cada guerrero bloquea a un enemigo» | Confirmado. `interfaz.gd:11`; solo Gorak bloquea (`heroe.gd:126`) | Se planifica con una regla falsa | Hacerlo de verdad (mejor) o cambiar el texto | S |
| **No se avisa bien de por dónde vienen** | Confirmado. El aviso se pinta a unas 1.500 unidades de la hoguera, fuera de la vista inicial en los dos mapas, y no sale en el minimapa (`nivel_oblicuo.gd`, `_dibujar_vidas`). Tras esta auditoría, la versión `a7afc21` cambió la flecha por una huella que late: se ve mejor, pero sigue en el mismo sitio (leído en el código, sin captura nueva) | La información para decidir existe, pero no se ve | La huella en el borde del claro y en el minimapa, con el tipo y número de enemigos | S |

**De la primera a la quinta partida** solo cambian las bendiciones que te ofrecen. No hay oleadas distintas, ni nada que se conserve, ni un motivo para probar otra cosa.

**Tensión.** Solo se ve daño serio jugando mal o en las últimas oleadas. La partida equilibrada pierde 20 puntos de 1.000 en total.

#### Los 5 cambios, por diversión ganada frente a esfuerzo

| N.º | Cambio | Decisión que crea | Esfuerzo |
|---|---|---|---|
| 1 | **Una orden en combate:** mover un escuadrón, con unos segundos de espera entre órdenes | ¿A qué camino acudo y cuál dejo flojo? | M |
| 2 | **Acortar la espera y pagar por arriesgar:** los enemigos salen más cerca y puedes llamar antes a la siguiente oleada a cambio de monedas | ¿Cobro más o me preparo mejor? | S |
| 3 | **Anunciar la oleada y variarla:** dos o tres versiones de cada una, con sus caminos a la vista | ¿Qué preparo para esto en concreto? | S-M |
| 4 | **Que cada enemigo pida una respuesta:** el raptor salta a por los tiradores, el triceratops rompe la primera línea y el guerrero sí bloquea | ¿A quién pongo delante y a quién protejo? | M |
| 5 | **Mejoras que se excluyen:** en el nivel 3, elegir una de dos ramas | ¿Qué clase de ejército quiero? | M |

**Hipótesis que solo se confirman jugando**

| Hipótesis | Cómo probarla |
|---|---|
| La espera aburre | 5 personas, sin explicarles nada. Apuntar cuándo aceleran, miran a otro lado o preguntan «¿ya?» |
| Mandar en combate divierte y no agobia | Las mismas personas con y sin el cambio 1. ¿Con cuál piden otra partida? |
| No se entiende por qué se pierde | Al perder, preguntar «¿qué ha pasado?» antes de que toquen nada |
| Las elecciones parecen iguales | Tres partidas seguidas por persona. ¿Cambian de estrategia sin que se lo pidas? |

El sonido no lo puedo juzgar: he comprobado que hay uno por arma, no cómo suena.

### Fase 3. Rendimiento

**Los tests que ya había**

| Test | Qué mide | Fiabilidad |
|---|---|---|
| `prueba_rendimiento.gd` | De 0 a 2.000 unidades, mitad y mitad, inmortales y peleando todas a la vez. Da media, peor 1 % y tiempos de procesador y gráfica | Incluye interfaz, sombras y efectos, y mira los peores fotogramas. **Pero calcula un solo paso de pelea por fotograma y eso oculta el hundimiento real** |
| `prueba_multitudes.gd` | Que no se atasquen al andar | Bien. Repetí 4 de los 10 casos: todos correctos |
| `prueba_efectos.gd` y `prueba_arqueros.gd` | Que hagan lo que deben | Bien. 0 fallos los dos |

| Unidades | Documentado, enchufado (FPS / peor 1 %) | Repetido ahora, con batería |
|---|---|---|
| 0 | 369 | 326 / 121 |
| 100 | 165 / 58 | 117 / 59 |
| 250 | 85 / 30 | 97 / 59 |
| 500 | 42 / 13 | 31 / 16 |
| 1000 | 18 / 5 | 9,6 / 7,4 |

Cuadran a grandes rasgos. Las mías son una sola pasada corta, hecha antes de bajar los Arqueros. El caso `real` no lo terminé: en casi 6 minutos aún no había dado resultado, así que hice una prueba corta propia.

**La prueba nueva** (`audit/rendimiento.gd`) va a tiempo real: 39 tropas contra enemigos que se reponen, con interfaz, sombras y efectos. Portátil con Intel Core Ultra 7 255H, gráfica integrada Arc 140T y 16 GB, **con batería**. El portátil cambia solo de velocidad, así que doy los dos casos.

| Enemigos | Portátil rápido (versión anterior): FPS / peor 1 % | Portátil lento (versión actual): FPS / peor 1 % | Pelea, ms por fotograma (lento) | Resto del código | Dibujo | Gráfica | Velocidad del juego (lento) |
|---|---|---|---|---|---|---|---|
| 50 | 140 / 32 | 52 / 15 | 6,2 | 2,5 | 4,4 | 2,4 | 100 % |
| 100 | 99 / 31 | 37 / 13 | 13,1 | 3,2 | 4,4 | 2,2 | 100 % |
| 250 | 11-33 / 8-11 | 6,5 / 5,0 | 124,9 | 10,6 | 5,2 | 2,8 | 86 % |
| 500 | 5,6 / 3,5 | 3,4 / 3,0 | 247,7 | 17,9 | 7,2 | 4,8 | 46 % |
| 1000 | 2,3 / 1,9 | 1,6 / 1,4 | 566,4 | 20,0 | 12,2 | 5,4 | 21 % |
| **Oleada 10 real (53)** | sin medir | **66-92 / 12-14** | 2,4-3,9 | 1,7-2,5 | 3,2-4,3 | 2,4-2,6 | 100 % |

**Limita el procesador, no la gráfica.** Desde 250 enemigos se entra en un círculo: calcular un paso tarda más de lo que dura, Godot intenta recuperar hasta 8 pasos seguidos y se atrasa más. Bajar los gráficos no lo arregla.

| Problema | Evidencia | Efecto en el jugador | Solución y mejora estimada | Esfuerzo |
|---|---|---|---|---|
| **El círculo de los 8 pasos** | Confirmado, tabla anterior. Prototipo con la pelea a 30 cálculos por segundo y 2 pasos como máximo, 3 veces alternadas con 250 enemigos: **de 6,4-6,7 a 19-39 FPS**; el peor 1 %, de 5 a 10-11 | De ir justo a una presentación de diapositivas | Aplicar las dos cosas, suavizando el movimiento entre pasos. Hay que repasar el equilibrio de la pelea | M |
| **Buscar a los vecinos para no chocar es lo más caro** | Confirmado. `movimiento.gd:266`: **el 55 %** del código con 250 enemigos y el 48 % con 100. Buscar rival (`unidad.gd:422`) es el 10 % y el 7 % | Es lo que llena el fotograma | Calcular choques 1 de cada 3 pasos lejos de la pelea. *Estimación sin probar:* si se ahorra la mitad de la búsqueda, una cuarta parte del tiempo de pelea | M |
| **Se calcula igual lo lejano que lo cercano** | Confirmado. `movimiento.gd:94` se ejecuta para todos, se vean o no, durante el minuto de caminata | Se gasta en lo que nadie mira | En camino y sin rivales cerca, seguir la ruta sin más. *Mejora no medida* | S-M |
| **Tirones en la oleada 10** | Confirmado. Tres medidas: el peor 1 % a 74-82 ms y el máximo a 157-219 ms. *La causa concreta no la he aislado* | Se nota un salto justo en el momento más emocionante | Buscar primero el fotograma culpable | S |
| **Colocar tropas llena el registro de errores** | Confirmado. `prueba.gd:442`: 44.850 avisos en 460 fotogramas. Con un escuadrón cogido, el fotograma pasa de 3 a 11-24 ms, y llegó a 73 ms | Va a tirones justo al colocar, y el registro crece sin parar | Preguntar si existe el dato antes de leerlo. Una línea | S |
| **Cada unidad lleva cuatro dibujos animados, dos invisibles** | Confirmado. `unidad.gd:143` y `figura.gd:38`. Quitar las figuras con 100 enemigos sube de unos 100 a 198 FPS; quitar solo los invisibles, de 33 a 36 con 250, dentro del ruido | Poco hoy; importará al arreglar la pelea | Dejarlo para el final | M |

**El resto de lo que pediste revisar**

- **Caminos:** en la selva todos comparten rutas ya hechas. En la nieve cada unidad busca el suyo. Desde la versión de los Arqueros, la selva también comprueba paredes por unidad. *Sospecha:* cada paso cuesta entre un 18 % y un 25 % más en dos comparaciones; la tercera no vale, porque el portátil cambió de velocidad.
- **Todos contra todos:** solo al buscar rival. Pesa más en batallas de mitad y mitad que en las reales.
- **Objetos nuevos:** uno por proyectil (`unidad.gd`) y uno por sonido, con máximo de 8. No aparecen entre lo más caro con 250 enemigos.
- **Dibujar en grupo:** los efectos sí; las unidades no. Aun así, la gráfica va sobrada.
- **Esqueletos, luces y triángulos:** no hay esqueletos ni 3D.
- **Efectos:** el sistema baja la calidad solo. En modo lento llegó a apagarlos casi todos, y eso empeora justo lo visual.

## 4. Lo que funciona y hay que conservar

- **El menú de pintura rupestre** (`01_menu`). Es la mejor idea visual del juego.
- **El proceso de Blender a dibujos en 8 direcciones**, con su paleta, sombras y siluetas.
- **Tribu azul contra dinosaurios rojos.** Se entiende de un vistazo, incluso con 53 enemigos.
- **Campamentos distintos** y paredes de roca al estilo StarCraft.
- **El gestor de efectos** y las pruebas de rendimiento, multitudes y efectos.
- **Las mesetas.** Son la base de una buena decisión; les falta un motivo.
- **Escuadrones, héroes y bendiciones.** Las piezas están; falta que obliguen a elegir.

## 5. Plan en 3 etapas

Seguir con los dibujos prerenderizados (camino b) deja la gráfica descargada, así que todo el esfuerzo de rendimiento va a la pelea.

| Etapa | Qué incluye | Cómo sabes que está hecha |
|---|---|---|
| **1. Que haya algo que hacer** | Cambios 1, 2 y 3. Huellas visibles. Arreglar el error al colocar y el texto de los guerreros. Bajar a los Arqueros | Una partida en la que el primer contacto llega antes de 25 s, das al menos una orden por oleada y 6 arqueros solos ya no llegan intactos a la 7 |
| **2. Que se reconozca en una captura** | Dirección «La cueva cuenta la partida»: paneles, letra y bendiciones; mural al final; zoom exacto; claro con vida; contraste en la nieve | Enseñas una captura sin título a 5 personas y ninguna dice «parece de móvil» o «parece una web» |
| **3. Que aguante oleadas grandes** | Pelea a 30 cálculos, máximo 2 pasos, choques más baratos y lejanos simplificados. Después, cambios 4 y 5 | 100 enemigos a 60 FPS y peor 1 % por encima de 30, con el portátil enchufado. 250 enemigos sin perder velocidad de juego |

Si vais a hacer pronto oleadas de más de 100, adelantad la 3 a la 2. El cambio a 30 cálculos modifica la pelea: conviene hacerlo antes de ajustar daños con mucho detalle.

## 6. Lo que no he podido verificar

- **Con el cargador puesto.** Todas mis medidas son con batería, y el proyecto pide medir enchufado. Vale el orden de magnitud y qué limita, no la cifra exacta.
- **Rápido y lento son de versiones distintas.** La columna rápida es de justo antes de los Arqueros. En la comparación alternada con 100 enemigos, la nueva dio 158 y 123 FPS, y la anterior, 167 y 143.
- **Si divierte.** No ha jugado ninguna persona. El robot no usa los poderes con intención ni busca el mejor sitio.
- **El azar.** La mayoría de las estrategias se han jugado una sola vez en esta versión: 24 partidas en total. Las diferencias pequeñas, como 980 frente a 1000, no significan nada.
- **La velocidad ×3.** Calcula la pelea con pasos más grandes. No he comprobado si cambia el resultado.
- **Las mesetas**, salvo un sitio. Puede haber uno mucho mejor.
- **El sonido, otros ordenadores y el volcán**, que sigue en el modo antiguo. De este solo hay una captura.
- **El reparto por función** sale de pocos fotogramas (7 y 5). Fíate de los porcentajes grandes, no de los pequeños.
