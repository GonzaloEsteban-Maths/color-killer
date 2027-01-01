# Tower defense del Paleolítico: instrucciones para la IA

Juego de ordenador en 2D, de tipo tower defense, ambientado en el Paleolítico y creado con **Godot**, hecho en una jam familiar. Lo decidido y lo pendiente está en `Spec.md`: no des por hecho lo pendiente; pregúntalo.

**El modo de juego actual es el RTS:** vista en diagonal y mapa grande, en `juego/nivel_oblicuo.tscn` (la selva), `juego/nivel_selva2.tscn` (selva 2) y `juego/nivel_nevado.tscn` (el valle nevado). Todo lo nuevo se hace, se prueba y se mide ahí. El modo antiguo, visto desde arriba (`juego/prueba.tscn`), está **abandonado**: no lo mejores ni lo uses de referencia. Pero no borres `juego/prueba.gd`: el RTS está construido encima de él. El **volcán** es del modo antiguo y está abandonado con él: sigue en el menú, pero no lo mejores, no lo pruebes ni lo midas.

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
- **Interfaz:** los paneles, botones y textos se hacen con `juego/piezas.gd` (`losa` para las ventanas, `fila` para las filas de un menú, `piedra` y `ocre` para los botones...). Detrás de un texto, nada de dibujo: ni costuras ni manchas. No uses `StyleBoxFlat` con esquinas redondeadas ni la letra de Godot. Solo hay dos letras: `Piezas.TITULOS` y `Piezas.LETRA`. El azul es solo de la tribu.
- **Tamaño de los píxeles:** no estires un dibujo ni pongas un zoom que no sea entero. Lee «Escala, píxeles e interfaz».
- Guarda también los archivos `.import` y `.uid` que crea Godot.
- **Efectos visuales** (sangre, polvo, chispas, estelas, destellos...): sigue los pasos de «Cómo añadir un efecto visual». No se hace ninguno nuevo sin que la persona lo apruebe.
- Si cambias la partida, pasa las pruebas de `herramientas/`: `prueba_ordenes.gd`, `prueba_oleadas.gd`, `prueba_recursos.gd`, `prueba_arqueros.gd`, `prueba_madera.gd`, `prueba_selva2.gd` y `prueba_formaciones.gd`. Se lanzan igual que `prueba_efectos.gd` y tienen que acabar en `FALLOS: 0`.
- Para medir si el juego va fluido con muchas unidades: `herramientas/prueba_rendimiento.gd`. Hazlo con el cargador puesto y de una en una.
- Imágenes y sonidos solo propios o con licencia libre: el proyecto es público.
- Nombres en español, sin tildes ni eñes en el código. Los textos que ve el jugador sí las llevan.

## Escala, píxeles e interfaz

La dirección de arte es **«la cueva cuenta la partida»**: está en `Spec.md`, en «Identidad visual».

**Pantalla.** La base es de 1280 × 720 puntos y se ensancha con la ventana. `juego/pantalla.gd` elige el aumento para que cada píxel salga entero. Coloca los paneles desde los bordes o el centro (`Pantalla.centrar`), nunca en un sitio fijo. Un píxel de la interfaz mide 2 puntos.

**Agrandar una unidad o un edificio:**

1. Cambia `"escala"` en su ficha de `disenos/modelos/` y vuelve a sacarla de Blender con `renderizar.py` (Sarka, con `sarka_sprites.py`). No la estires en Godot. Si se sale, amplía `"celda"` y `"apoyo"`.
2. Ajusta en `juego/nivel_oblicuo.gd` su `RADIOS` (lo que ocupa al chocar) y su `ALTOS` (dónde va la barra de vida y dónde se pulsa).
3. Vuelve a sacar los retratos con `iconos_fieras.py` si cambia su aspecto.
4. Si es un jefe, ajusta en `juego/efectos_fichas.gd` sus efectos (los de Sarka acaban en `_sarka`) y su `ALTO_JEFE`, que es a qué altura le dan los proyectiles.

**Sitios de los campamentos.** Están en `SITIOS_GRANDES` de `nivel_oblicuo.gd` y en `SITIOS` de `disenos/modelos/modelar_mapa.py`. **Tienen que ser iguales:** si cambias uno, cambia el otro y vuelve a sacar los mapas.

**Rampas de la selva.** Están en `SUBIDAS` de `modelar_mapa.py`, una por meseta despejada. `alturas.png` lleva su cuesta y de ahí sale por dónde se anda: la tribu, por `_tribu` (suelo, rampas y mesetas), y los dinosaurios, por `_terreno`, que no sube. Si las mueves, vuelve a sacar el mapa y cambia los sitios de `_rampas` en `prueba_arqueros.gd`.

**Madera (solo la selva).** Todo está en `juego/obras.gd`: precios, madera por ronda, dónde se puede construir, el plano de la muralla (`esquinas`, `puertas` y `plano`), los cuatro sitios que ocupa cada trozo (`TROZO`, `POR_SITIO` y `sitios_de`) y cuándo se abren las puertas. El panel del plano es `_para_plano`, en `menu_mapa.gd`. La vida y el ataque de la choza (`lena`), la muralla, la puerta y la torreta están en `EDIFICIOS` de `edificio.gd`. Las obras tapan el paso en `terreno.gd` (`tapar` y `destapar`; la puerta, solo a los dinosaurios), que también dice qué muralla hay que romper cuando no queda ningún hueco. La casilla de un hueco vale aunque sea estrecha (`_cabe`): si tocas eso, comprueba que una muralla cerrada siga cerrada y que al caer un trozo pasen todos (`_manada`, en `prueba_madera.gd`). La choza va en cualquier «+»; el sexto, que solo tiene la selva, es `SITIO_MADERA`, igual en `nivel_oblicuo.gd` y en `modelar_mapa.py`. Los niveles de la torreta están en `NIVELES` de `obras.gd`. Los modelos salen de `modelar_madera.py`, y sus iconos y retratos, de `iconos_madera.py`.

**Selva 2.** Usa el código y las reglas de la selva (`"selva": true` en `niveles.gd`; en `nivel_oblicuo.gd`, `_es_selva`). Su trazado está en el bloque `if SELVA2` de `modelar_mapa.py` y se saca con `-- selva2 mapa`: tarda unos 5 minutos y llena la memoria, así que cierra Godot antes. Usa los árboles de `selva_oblicua`. `agua.png` dice por dónde no se puede pasar, y `DESPEJADA`, a qué mesetas se sube. Si cambias algo, pasa `herramientas/prueba_selva2.gd`. Los niveles nuevos se apuntan al final de `LISTA`, y su sitio en el menú, en `ORDEN`.

**Tamaño de la selva.** Lo manda `AMPLIA` en `modelar_mapa.py`. Si lo cambias, cambia también `_despejada` en `nivel_oblicuo.gd` y los sitios fijos de las pruebas.

**A quién atacan los dinosaurios.** Lo decide `_rival_mas_cercano` en `unidad.gd`. `AGRESION` es desde dónde dejan su camino por una tropa y `VISTA_TORRETA`, desde dónde ve el anquilosaurio una torreta. Su daño a lo construido es `derribo`, en `manadas_selva.gd`.

**Dificultad.** Las chozas también paran a las manadas: moverlas o cambiar su tamaño cambia la dificultad. Compruébalo antes y después con `audit/simular.gd`, que juega partidas enteras solo.

**Agua.** `modelar_mapa.py` marca el agua en `suelo.png` con una transparencia casi invisible: 250 el río y 245 el vado. `juego/agua.gdshader` la busca para poner los destellos. No la quites.

**Quién hace cada dibujo:**

| Dibujo | Programa |
|---|---|
| Paneles y botones | `disenos/interfaz/generar_piezas.js` |
| Iconos de tropas, chozas, obras, mejoras y recursos | `disenos/pinturas/generar_iconos.js` |
| Pared y mural del final, y plaquetas de piedra y pinturas de las bendiciones | `disenos/pinturas/generar_pinturas.js` |
| Menú de inicio y de niveles | `disenos/menu/generar_menu.js` |
| Humo, suelo de los campamentos, hojas y copos, luz del fuego y brochazos de los anuncios | `disenos/mapas/generar_vida.js` |
| Efectos de la pelea | `disenos/efectos/generar_efectos.js` |
| Lanzas, flechas, orbes y tizones | `disenos/efectos/generar_proyectiles.js` |

Las pinturas rupestres comparten el lápiz de `disenos/pinturas/lapiz.js`: úsalo para las nuevas.

**Iconos.** Son pinturas rupestres, nunca pixel art: la persona lo pidió así. Están en `iconos_rupestres.png`, y su número, en `ICONOS` de `interfaz.gd`. Se ponen con `ui._pintar_icono`, que usa `juego/capa_pinturas.gd` para que salgan lisos: no los dibujes a mano en un `_draw`. Uno nuevo se añade al final de `generar_iconos.js`.

**Huesos y carne.** Todo precio lleva al lado su dibujo: `ui._recurso(donde, esquina, true)` pinta el hueso; `false`, la carne, y `false, true`, la madera. Lo que explica un botón sale en el panel de información, abajo a la derecha, al señalarlo (`_que_ensenar` en `interfaz.gd`), no en un globo de Godot.

**Interfaz de abajo.** Es solo para mandar a la tribu, salvo el botón «Construir», al lado del minimapa, que la persona pidió poner ahí. No pongas ahí compras, pestañas ni una banda que tape el mapa: la persona lo pidió así. Todo lo del poblado sale en el menú del mapa (`juego/menu_mapa.gd`), al pulsar «Construir» o una choza. Lo que flote sobre el mapa se apunta en `ui.islas`, para que los clics no lo atraviesen.

**Zona para construir.** Es `zona_obra`, y la mide `_medir_obra` en `nivel_oblicuo.gd` al abrir el mapa: suelo llano hasta los árboles, los barrancos o las rampas, como mucho a `OBRA_LEJOS` de la hoguera. `zonas` es el claro antiguo y solo dice dónde no van murallas ni torretas. La tribu puede andar y quedarse por todo el poblado, menos encima de una choza (`_en_choza`); si se construye donde hay tropas, `_hacer_sitio`, en `construccion.gd`, las aparta. Los reclutas esperan delante del poblado (`_frente`). Si cambias algo, pasa `herramientas/prueba_construccion.gd`.

**Arqueros.** El arco tiene sus huesos en `modelar_guerrero.py` (`pala_d`, `pala_i`, `cuerda_d`, `cuerda_i`): se dobla en `atacar` y en `tensar`, que `juego/figura.gd` pone entre disparo y disparo. Solo es dibujo: no cambia el ritmo de ataque.

**Órdenes.** `juego/ordenes.gd` vale igual para la preparación y para el combate. Se elige y se manda a escuadrones enteros. No hagas controles distintos para cada fase ni plantillas para colocar: las tropas van andando a donde se pulsa. Los números de cómo obedece la tribu están en `juego/mando.gd`. Si las cambias, pasa `herramientas/prueba_mando.gd`.

**Formaciones.** La forma de cada una y quién va en cada fila (`FILAS`) están en `juego/formaciones.gd`; cuándo se usan, en `ordenes.gd`. Una tropa o un héroe nuevos necesitan su línea en `FILAS`. Si las cambias, pasa `herramientas/prueba_formaciones.gd`.

**Teclas.** Están en `juego/controles.gd`, y las de construir, en `CONSTRUIR`. Las de construir se atienden en `_atajo` de `prueba.gd` y en `atajo` de `obras.gd`. Si una fila de `menu_mapa.gd` tiene tecla propia, ponle `"atajo"` para que se vea.

**Bendiciones.** Qué se ofrece y cuándo está en `RONDAS`, en `bendiciones.gd`: tropa en la 3, héroe en la 6 y poder en la 9. Las de tribu están deshabilitadas. Las tropas bloqueadas las dice `bloqueada`; en las pruebas, `desbloquear(i)`. Los héroes solo llegan por su carta: no los pongas a la venta. Salen tres (`CUANTAS`), sorteadas entre las de su clase, en tablillas grandes de piedra (`_tablilla`), sobre el mapa. No abras otra escena ni tapes el poblado: la persona lo pidió así. Las conseguidas están en la bolita de encima del minimapa, que abre un desplegable.

**Tirones.** Las hojas de los dinosaurios grandes tardan en cargar. `nivel_oblicuo.gd` las carga al abrir el mapa, y las de cada jefe, en segundo plano al acabar la oleada anterior (`Figura.adelantar`). Si añades un animal, haz lo mismo.

**Final de la partida.** `juego/relato.gd` apunta lo que pasa, también las oleadas adelantadas, y `juego/mural.gd` lo pinta. Si añades una tropa, un enemigo o un héroe, dale su figura en `mural.png`. El relato solo apunta: no puede cambiar la pelea.

## Cómo añadir un efecto visual (VFX)

Antes de crear o cambiar un efecto, lee entera la guía [`docs/como-anadir-efectos.md`](docs/como-anadir-efectos.md) y sigue sus pasos. Siempre:

- **Propón la ficha y espera.** Sin un sí de la persona no se escribe código: el silencio no es un sí. Haz solo lo aprobado.
- No crees nodos, partículas de Godot, luces ni `Tween` en cada unidad: todo pasa por `juego/efectos.gd` y `juego/efectos_fichas.gd`.
- La pelea no puede depender del efecto, y no se suben los topes para que quepa.
- Pruébalo, mídelo y apúntalo en `docs/efectos-visuales.md`.
