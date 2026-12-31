# Spec: tower defense del Paleolítico

Qué juego queremos hacer. Es un borrador vivo: lo de "Decidido" lo ha elegido el equipo. Lo de "Pendiente" no se debe dar por hecho: hay que preguntarlo.

## La idea en una frase

Construyes y defiendes un poblado del Paleolítico, en un mapa abierto, contra animales prehistóricos que se comportan cada uno a su manera.

## Decidido

### General

- El juego se llama **Primal Defense**.
- Al abrirlo sale un menú de inicio de estilo rupestre: Jugar, Música y Salir. El ratón ilumina la pared como una antorcha y una mano pintada señala la opción elegida.
- **Ajustes:** se abren con Esc o con el botón Menú y dejan la partida en pausa. Si se está colocando una tropa, un héroe o un poder, Esc primero lo cancela. En **Controles** se cambian las teclas, con dos por acción. En **Sonido** hay volumen general, música, ambiente, combate, animales y avisos. Todo se guarda en el ordenador del jugador.
- Cada mapa tiene su sonido ambiente: la selva, el viento de la nieve o el volcán.
- Al pulsar Jugar se camina por la cueva hasta otra pared, donde se elige el nivel. Hay cuatro, cada uno con su mapa: **la selva**, **selva 2** (cuadrada, con el poblado rodeado de paredones), **el valle nevado** (río helado, los dinosaurios tienen 1,4 veces su vida) y **el volcán** (río de lava, 1,9 veces). Por ahora están todos abiertos; el desbloqueo se añadirá más adelante. **El mapa del volcán es del modo antiguo y está abandonado:** se abre, pero no se mejora ni se prueba.
- Juego de ordenador en 2D, hecho con Godot 4.8 (versión normal, sin C#).
- Píxel art con **vista oblicua**, en diagonal. Los detalles están en "Identidad visual".
- Sin fecha límite: se avanza por versiones pequeñas que se puedan jugar.

### Identidad visual

Este apartado manda sobre el aspecto del juego. El análisis, el proceso y las tareas están en [`docs/migracion-visual.md`](docs/migracion-visual.md), y las referencias, en `ejemplos/NOTAS.md`.

**Estilo objetivo:** píxel art marcado en vista oblicua, como *StarCraft*. Los dibujos se sacan de modelos 3D, pero el juego sigue siendo 2D y nunca carga esos modelos.

**El modo actual es el RTS:** vista en diagonal y mapa grande. Ya lo tienen la selva y el valle nevado. El modo antiguo, visto completamente desde arriba, está abandonado: solo lo usa el volcán, que está abandonado con él. En este documento, «juego principal» y «partida clásica» se refieren a ese modo antiguo. No se mezclan los dos ángulos en una misma partida.

#### Dirección de arte: la cueva cuenta la partida

La batalla es el relato que alguien pinta en la pared de una cueva. Se decidió el 29 de diciembre de 2026, a partir de la auditoría (`audit/informe.md`).

- **Paleta de la interfaz:** ocre, rojo óxido, carbón y blanco hueso. **El azul es solo de la tribu.**
- **Interfaz:** losas de piedra oscura y lisa, con el borde mellado, y franjas de roca, dibujadas en píxel. Las ventanas ya no son de cuero cosido (31 de diciembre de 2026): las costuras chocaban con las letras. **Detrás de un texto no hay dibujo**, y los apartados se separan con un brochazo de ocre. Sin cajas redondeadas, madera ni pergaminos. Las barras de vida, los precios y los números siguen siendo claros y rápidos de leer.
- **Letras, solo dos:** *Finger Paint* para los títulos y los nombres, y *Averia Sans Libre* en negrita para todo lo demás.
- **Bendiciones:** tres tablillas grandes de piedra paleolíticas, con su pintura y su texto, que aparecen encima del mapa. **No se cambia de escena:** el poblado se sigue viendo detrás.
- **Final de la partida:** al ganar o perder se ve un mural con una escena por oleada: quién luchó, qué dinosaurios vinieron y las bajas, en rayas rojas. Debajo, tres fichas dicen por dónde entraron, quién peleó más y qué faltó o qué costó.
- **Poblado vivo:** el claro tiene ceniza, huellas, pieles a secar y huesos. Cada campamento cambia el suelo de alrededor y abre una senda hasta la hoguera.
- **Mapa vivo:** el agua brilla y las hogueras echan humo. Es solo decorado.

#### Cámara y escala

- **Vista:** ortográfica, sin perspectiva, inclinada **45°** y siempre desde el mismo lado. No gira. Las casillas siguen siendo cuadradas: no es una vista isométrica de rombos.
- **Escala:** una casilla mide 1 metro y ocupa **24 píxeles** de dibujo. Son 2 píxeles de dibujo por cada unidad del juego.
- **Tamaño del mapa:** la selva mide 2400 × 1350 unidades, es decir, 200 × 112 casillas y 4800 × 2700 píxeles: un 25 % más por cada lado desde el 30 de diciembre de 2026, para tener sitio donde construir con madera. El valle nevado sigue en 1920 × 1080 y se agrandará si gusta la selva. En pantalla se ve solo una parte.
- **Zoom:** se empieza en 1×. La rueda permite alejar hasta 0,5× sin salir del mapa o acercar a 2×, 3×, 4×, 5× y 6×. La cámara se mueve por píxeles enteros.
- **Pantalla:** panorámica, de 1280 × 720 puntos como base. Si la ventana es más ancha o más alta, se ve más mapa: no hay franjas negras.
- **Tamaños de píxel:** dos como mucho, el del mundo y el de la interfaz. Un dibujo nunca se estira para hacer otro más grande: se vuelve a sacar de Blender.
- **Movimiento:** como en un juego de estrategia, llevando el ratón al borde de la pantalla. También con WASD, las flechas (se pueden cambiar en Ajustes) o arrastrando.
- **Minimapa:** en la esquina de abajo a la izquierda, con la bolita de las bendiciones encima. Muestra las tropas y los edificios en azul, los enemigos en rojo y un recuadro con lo que se ve. Al pulsar en él, la cámara va a ese sitio.
- **Profundidad:** lo que está más abajo en la pantalla queda delante y tapa lo que tiene detrás.
- **Direcciones:** las tropas y los animales tienen dibujos propios para **8 direcciones**, sin espejos. Los edificios tienen una sola.

| Elemento | Tamaño real | Celda del dibujo, en píxeles |
|---|---|---|
| Persona | 1,8 m de alto, unos 44 píxeles | 128 × 128 |
| Velocirraptor | Unos 4 m de largo | 160 × 144 |
| Mamut con jinete | Unos 5 m de largo | 208 × 192 |
| Sarka, la Matriarca | Unos 12,4 m de largo | 480 × 400 |
| Triceratops | Unos 8 m de largo | 296 × 256 |
| Cuerno Rojo | Unos 10 m de largo | 360 × 320 |
| Campamento | Ocupa 6,5 × 5 m | De 168 × 168 a 232 × 168 |
| Gran hoguera | 8 m de ancho | 280 × 200 |
| Árbol | 4-6 m de alto | 176 × 176 |

**Los dinosaurios y los edificios son mucho mayores que las personas.** La gente cabe por la puerta de las tiendas y un triceratops ocupa medio sendero. En la selva y el valle nevado, el sitio que ocupa cada uno al chocar es el que se ve. Los alcances, la vida y el daño no cambian, salvo la vida y el alcance de la gran hoguera.

#### Colores

La paleta es común a unidades, edificios y terreno. Cada material tiene tres tonos, sin degradados. Los valores están también en `disenos/modelos/paleta.json`.

| Uso | Sombra | Medio | Luz |
|---|---|---|---|
| Tierra | `#3D3022` | `#5C4A33` | `#7A6446` |
| Musgo | `#454D20` | `#6B7333` | `#979A4C` |
| Senderos | `#6B5236` | `#937551` | `#B5946C` |
| Roca | `#4B4036` | `#7D6E5E` | `#A89783` |
| Follaje | `#26371F` | `#4A6130` | `#7A8F46` |
| Agua | `#1D3F48` | `#33707A` | `#7FB5AE` |
| Madera y cuero | `#3E2820` | `#74492F` | `#A87648` |
| Hueso y colmillo | `#8F7F62` | `#CDBD98` | `#F0E6C8` |
| Piel humana | `#7E4838` | `#B97850` | `#E0A878` |
| Pelo | `#2A1A18` | `#3E2820` | `#74492F` |
| **Tribu: azul claro** | `#2F6FC4` | `#4F92DC` | `#8CC8F5` |
| **Raptores: rojo** | `#6E2028` | `#C2402E` | `#F08A3C` |
| Triceratops: malva | `#3F3C60` | `#6E6A94` | `#A29CC0` |
| Fuego | `#D9481F` | `#FF942E` | `#FFE27A` |
| Magia | `#2C8C7C` | `#49C9AE` | `#A6FFDC` |

- **Contorno:** 1 píxel alrededor de cada figura, oscuro y teñido: `#2A1A18` para colores cálidos, `#1C2413` para vegetación y `#16233F` para azul, malva y agua. Nunca negro puro. El suelo no lleva contorno.
- **Límite:** 24 colores por unidad y 32 por edificio o terreno.
- **Bandos:** el azul claro es solo de la tribu, en mantos, telas y pintura de guerra. Los raptores de la tribu son azules. Los enemigos llevan el lomo naranja y el triceratops tiene la cresta roja.
- **Contraste:** el terreno tiene su propia paleta, más oscura y apagada que la de las tropas: seis tonos por suelo, en el apartado `suelo` de `paleta.json`. Las tropas y los animales se aclaran un 20 % en el juego.

#### Formas y superficies

- **Siluetas gruesas:** se exageran armas, hombros, cuernos, garras y colmillos, pero no la cabeza de las personas. Cada figura se reconoce por su forma a la distancia normal de juego. Un detalle menor de 4 cm no se ve.
- **Superficies:** cada zona es de un solo material de la paleta. El volumen lo dan los tres tonos y un relieve suave, sin texturas dibujadas aparte.
- **Edificios:** son claramente más grandes que las personas, con paredes y tejado. Se hacen con pieles, troncos atados, piedra, hueso y colmillos. La gran hoguera es lo que más destaca del poblado.
- **Terreno con textura, pero despejado:** hierba, tierra, senderos, agua y roca llevan matas, piedras, grietas, huellas y manchas de poco contraste. Los árboles y las plantas nunca tapan un sendero ni el claro.
- **Elevaciones, como en *StarCraft*:** mesetas planas de altura fija, 3 metros por nivel, con pared vertical de bloques de roca, borde claro y hierba que cuelga. En la selva se pueden desplegar escuadrones enteros sobre las cuatro mesetas despejadas entre caminos. Cada una tiene **una rampa** de tierra pisada que mira al poblado (30 de diciembre de 2026): la tribu sube y baja andando, también en combate. Los dinosaurios que van a pie no suben, y quien está en la rampa queda fuera de su alcance (provisional). Las tropas a distancia disparan desde arriba y no bajan si no se les manda. Las paredes impiden el paso y el combate cuerpo a cuerpo entre alturas. En el valle se mantiene el acceso al poblado por las rampas.
- **Senderos, río y mesetas en 8 direcciones:** sus tramos van en horizontal, en vertical o en diagonal de 45°, como miran las tropas. Los senderos miden unas 11 casillas en la selva y unas 8 en el valle nevado. Las esquinas se redondean un poco y los bordes son irregulares: no se nota la cuadrícula.
- **Panel e iconos:** no hay una banda que tape la parte de abajo del mapa. La interfaz son piezas sueltas de piedra: el minimapa, el botón de construir, los botones de los escuadrones y el panel de información. **Los iconos son pinturas rupestres, no pixel art** (31 de diciembre de 2026): figuras de carbón, óxido y hueso sobre una mancha de ocre, con trazo liso. Los retratos siguen en píxel. Los retratos y los iconos se rehacen a partir de los modelos nuevos, para que coincidan con lo que se ve en el mapa. Ya están los retratos de tropas, campamentos, gran hoguera, velocirraptor, triceratops y Matriarca, y los iconos rupestres de tropas, campamentos, obras y mejoras. Los cinco héroes (Bruk, Gorak, Ruk, Uma y Zara) y los lobos de Ruk ya tienen modelo y retrato nuevos. El menú de inicio rupestre usa el mismo tamaño de píxel que el resto de la interfaz.
- **Qué evitar:** suelos lisos y vacíos, caminos rectos de baldosas, filas de copias idénticas y edificios o tropas de estilo industrial o medieval.

#### Luz

- Un solo sol, siempre **arriba a la izquierda**. Al girar una figura, la luz no gira con ella.
- Las sombras caen hacia abajo a la derecha y son más largas cuanto más alto es el objeto. Son un dibujo aparte, oscuro al 42 %. Las del mapa y las de las tropas se unen: donde se juntan no se oscurece dos veces.
- El fuego brilla por sí mismo: no le afecta el sol.

#### Archivos y animaciones

Cada figura tiene su carpeta en `disenos/`, con un PNG por animación, otro para su sombra y un `datos.json`. Las columnas son fotogramas y las filas, direcciones: sur, suroeste, oeste, noroeste, norte, noreste, este y sureste. Los pies caen siempre en el mismo punto de la celda.

| Animación | Fotogramas | Velocidad |
|---|---:|---:|
| Reposo | 4 | 4 por segundo |
| Caminar | 8 | 10 por segundo |
| Atacar | 6, con el golpe en el cuarto dibujo | 10 por segundo |
| Tensar (solo los arqueros) | 3 | según lo que falte para el siguiente disparo |
| Daño | 3 | 10 por segundo |
| Morir | 6 | 5 por segundo |

- **Polígonos:** no hay límite, porque el juego solo carga imágenes. Como referencia, el guerrero aprobado tiene 10.540 caras.
- **Creación:** el modelo se hace en Blender y un programa lo convierte en imágenes, siempre con la misma cámara, luz y paleta. Los programas están en `disenos/modelos/`. No se retocan los PNG a mano: se cambia el programa.
- **Meshy:** no se usa por ahora. Su plan gratis no permite descargar los modelos.

*Warcraft* y *StarCraft* son solo una referencia. Todos los dibujos del juego son propios o tienen licencia libre.

### Efectos visuales y fluidez

- Los combates tendrán más efectos: impactos, polvo, sangre, estelas, magia y muertes. **Cada tipo de efecto se aprueba por separado antes de hacerlo.** El 30 de diciembre de 2026 se aprobaron juntas diez mejoras, y están hechas:
  1. Los proyectiles salen de la mano o de la boca del arma, y quien los recibe reacciona cuando llegan.
  2. Los golpes pesan: destello, retroceso y una pausa mínima en los fuertes.
  3. Los muertos caen, levantan polvo, se quedan un momento y se deshacen.
  4. Los golpes normales son pequeños y al mismo píxel que las tropas.
  5. La torreta, la hoguera y los Arqueros tienen su propio disparo, estela e impacto.
  6. Los edificios se notan al construirlos, mejorarlos, venderlos, recibir golpes y caer.
  7. Los poderes y las habilidades de los héroes son píxel art, sin morado.
  8. Cuerno Rojo y Sarka tienen golpe, pisada, llegada y caída propios, cada uno a su tamaño, y los proyectiles les dan en el cuerpo.
  9. Se anuncian el inicio de la oleada, la oleada superada, los jefes y la victoria; al perder, la hoguera se apaga.
  10. Ambiente: caen hojas o copos, el fuego da luz y los animales grandes levantan polvo al andar.
- También están hechos, aprobados el mismo día, la **cura del hechicero** (cruz, motas verdes y círculo a los pies) y el **polvo del jinete de raptor al galope**.
- **Estilo de los efectos:** píxel art del mismo tamaño que las tropas, pocos colores y pocos fotogramas. Nada de morado, neón ni círculos difuminados. Lo normal es discreto; lo especial, llamativo; los jefes y las explosiones, espectaculares. Unidades, barras de vida y proyectiles se distinguen siempre.
- La fluidez y que se entienda la pelea van antes que lo espectacular. El objetivo son 60 imágenes por segundo.
- Los efectos solo son dibujo: si se quitan o se reducen, el daño, los disparos y las muertes son los mismos.
- La cantidad de efectos tiene un tope, haya las unidades que haya. Si el juego va lento, se reducen solos, primero los menos importantes.
- La calidad máxima de los efectos se elige en Ajustes. También la vibración de la cámara y los destellos: normales, reducidos o no.
- No hay un máximo de coste para los efectos, pero cada uno se mide y se cuenta lo que cuesta.
- La sangre se puede quitar del todo en Ajustes. Si está activada se mantiene incluso en Emergencia, con menos gotas y respetando los topes de la batalla.
- El decorado que se mueve (agua y humo) no es un efecto de combate: no pasa por el gestor de efectos y no cambia la pelea.
- Hoy la oleada normal más grande junta unas 100 unidades. Cuántas debe aguantar el juego está por decidir.

Las medidas y la propuesta técnica están en [`docs/efectos-visuales.md`](docs/efectos-visuales.md).

### Cómo es una partida

1. El jugador construye y se prepara sin prisa.
2. Pulsa un botón y empieza el ataque.
3. Las defensas, tropas y héroes luchan automáticamente. El jugador puede cambiar la velocidad entre 1×, 2× y 3× en cualquier momento. Durante una oleada no puede construir, comprar mejoras ni reclutar.

**Los controles son los mismos en la preparación y en el combate** (30 de diciembre de 2026). Siempre se manda a escuadrones enteros, nunca a una tropa suelta. Los lobos van con Ruk.

- **Elegir:** clic izquierdo en una tropa o en el botón de su escuadrón, o arrastrar un recuadro para elegir varios. Con Mayúsculas se suman o se quitan. Nadie se elige solo al reclutarlo. Pulsar otra vez el botón del que ya está elegido lleva la cámara hasta él. Esc suelta la selección, que se conserva al empezar y al acabar la oleada.
- **Mover:** clic derecho, y van andando. No hay plantilla que enseñe antes dónde quedarán: la persona lo pidió así. En la preparación van al triple de velocidad, al hueco libre más cercano al clic, y al llegar miran hacia fuera del poblado. En combate van sin atacar y al llegar defienden su posición. Obedecen al momento, también a mitad de un golpe, y si a una tropa le toca una roca se le busca otro sitio al lado. Unas esquinas ocres confirman la orden. Los combatientes cuerpo a cuerpo se acercan a los enemigos que estén a menos de 12 casillas del destino (16 para los Guardianes de Hueso) y vuelven al puesto cuando ya no hay enemigos cerca. Los tiradores disparan desde su sitio. A las mesetas despejadas de la selva se sube por su rampa, y en ella no se puede dejar plantado a un escuadrón entre oleadas. En combate la tribu, con los héroes y los lobos, anda un 35 % más deprisa que antes (30 de diciembre de 2026), para que los refuerzos lleguen a tiempo. El ritmo de ataque no cambia.
- **Atacar a un enemigo** (31 de diciembre de 2026): clic derecho en él o muy cerca. Lo persiguen, se ponen a su alcance y le pegan hasta que cae o llega otra orden; después siguen con los que haya cerca. Si vuela, los que no disparan acompañan y pelean con lo que haya cerca. Los hechiceros siguen al grupo y curan. El cursor cambia a la lanza sobre un enemigo y un aspa roja confirma la orden.
- **Avanzar atacando:** Ctrl + clic derecho, en combate. Al mantener Ctrl con tropas elegidas aparece una lanza prehistórica sobre el mapa.
- **Girar:** la tecla R, un octavo de vuelta (Mayúsculas + R, al revés). Varios escuadrones en formación giran todos a una. En combate, quien pelea acaba primero.
- **Formaciones** (aprobado el 30 de diciembre de 2026): la tecla F pasa a la siguiente y Mayúsculas + F, a la anterior. El nombre sale arriba y se recuerda al moverse, en la preparación y en el combate. No dan puntos de daño ni de vida: la ventaja es solo la posición.
  - **Un escuadrón:** Línea, Columna, Cuña y Dispersa. Los de cinco tienen además Grupo, que es como salen de la choza. Los de dos no hacen cuña, y los mamuts y los héroes, que van solos, no tienen.
  - **Varios a la vez:** Muro (la que sale si no se elige otra), Cuña, Círculo y Columna. Si en el sitio no cabe entera, cada escuadrón busca su hueco.
  - **Quién va delante:** guardianes, mamuts, Gorak y Bruk; luego guerreros; lanceros y Zara; hechiceros y Uma; y arqueros. Los jinetes de raptor y Ruk van a los lados. Los hechiceros van delante de los arqueros porque curan de cerca.
  - En combate, al moverse, la formación se pone de cara al enemigo más cercano.
  - La F también mejora la torreta señalada, si no hay tropas elegidas.
  - **Para más adelante:** Media luna, y Dispersa para varios escuadrones.

Las tropas respetan paredes y rampas. Al terminar la oleada vuelven a los puestos de preparación.

En la selva y el valle nevado, una huella de dinosaurio rojiza flota sobre cada camino por el que entrará la próxima oleada. Apunta hacia el poblado, pulsa cada 1,2 segundos y desaparece al comenzar el combate.

En la selva los dinosaurios corren a 134 unidades de mapa por segundo y en el valle a triple velocidad. Solo dejan de correr al entrar en combate. Recibir disparos no los frena.

«Adelantar +15 %» llama a la siguiente manada durante el combate. Las tropas mantienen su vida y sus órdenes hasta que se despeja el mapa. Cada oleada adelantada suma 6 huesos y 18 de carne al premio conjunto. No se pueden saltar las pausas de bendiciones tras las oleadas 3, 6 y 9. La jefa final llega sola.

4. Se empieza con 0 huesos y 200 de carne. Cada oleada superada da 100 huesos y 160 de carne (desde el 30 de diciembre de 2026; antes, 40 y 120). Se cobra al vencer, sin pagos por bajas ni por derrotas. En la selva, la choza de madera da además madera (ver «Madera, murallas y torretas»). Las cantidades son provisionales.
5. Tras las oleadas 3, 6 y 9 se elige una bendición. Durante el combate se puede ajustar la velocidad, dar órdenes y usar poderes sobrenaturales.

- **Derrota:** se pierde si cae el edificio central, la gran hoguera. Los demás edificios se pueden perder y reconstruir.
- **Niveles:** el juego completo tiene varios niveles, con mapas distintos que se van desbloqueando.

### Mapa y poblado

- En el valle nevado, el poblado está en alto y solo se puede subir por **dos rampas anchas**, una al oeste y otra al sur. Nadie puede cruzar las paredes. Las tropas se pueden desplegar arriba, en las rampas y abajo.
- En la selva, los enemigos llegan desde la esquina superior derecha por tres senderos curvos. Cada sendero cruza el río por un vado distinto y conduce a la hoguera de la esquina inferior izquierda.
- **Selva 2** (30 de diciembre de 2026) mide 2400 × 2400 y no tiene senderos pintados. Sale de la propuesta «Las cinco puertas», quedándose solo con lo que hay del río a la derecha:
  - El río cierra el oeste y nadie lo cruza. Un anillo de paredones rodea el poblado y deja **tres pasos: norte, este y sur**, de unas 220 unidades de ancho. Cada uno se cierra con 10 sitios de muralla.
  - El centro es grande, gris y sin árboles, para mover bien el ejército. La tribu sube a los cuatro paredones por sus rampas; los dinosaurios, no.
  - Tiene las mismas reglas, oleadas, madera y dificultad que la selva. La entrada de Sarka se sortea.
  - Los dinosaurios corren a 100 unidades por segundo (134 en la selva) porque el camino es más corto: así tardan lo mismo en llegar, de 16 a 18 segundos.
- Con los dibujos nuevos, el mapa es mucho más grande que la pantalla: el jugador lo recorre con la cámara y puede acercarla más. Los enemigos llegan en manada, repartidos a lo ancho del sendero, y no en fila. En el juego principal, hasta que acabe el cambio, el mapa se sigue viendo entero. Puede haber ataques de 50 o 60 dinosaurios a la vez.
- El edificio central es una gran hoguera. Tiene 1.800 de vida en la selva y el valle nevado. Se va apagando según la pierde: fuerte, débil y apagada. El retrato del panel también cambia. Los dibujos están en `disenos/edificios/hoguera/`.
- Una tropa sale a por los enemigos que se acercan a menos de 12 casillas y los persigue hasta que mueren, aunque se alejen. Solo cambia de objetivo si se le acerca otro. Cuando no queda ninguno cerca, vuelve a su puesto.
- Durante las oleadas, la hoguera dispara flechas de asta fina, punta de sílex y plumas de ocre al enemigo más cercano como última defensa. Dispara una vez por segundo y causa 20 de daño por impacto. En la selva y el valle nevado alcanza 17 casillas para cubrir incluso a los jefes que atacan los campamentos desde el lado exterior.
- Alrededor de la hoguera se puede colocar libremente una choza de cada tipo. Desde el 31 de diciembre de 2026, la zona es unas tres veces mayor: llega hasta donde empiezan los árboles, los barrancos o las rampas, y se ve entera al ir a construir. Hay que dejar espacio entre edificios. Las murallas, puertas y torretas se pueden repetir.
- **La tribu anda por el poblado** y se puede quedar en él (31 de diciembre de 2026), pero no encima de una choza ni de la hoguera. Las tropas no estorban para construir una choza: si se les pone encima, se apartan solas.
- Cada edificio tiene su propia mecánica y da alguna ventaja. También hay que protegerlo.

### Poblado y escuadrones

- La interfaz de abajo es solo para mandar a la tribu, al estilo de *StarCraft*. En el centro hay un botón por escuadrón y por héroe, con su vida. Sale en blanco y negro, sin texto, si el escuadrón ha caído o no está en el mapa. A la derecha salen el retrato animado y la información de lo elegido o señalado; si no hay nada, no se ve. Ese panel mide 396 × 200 puntos (31 de diciembre de 2026; con 484 × 252 era demasiado grande): cada cifra va en su columna, con su nombre debajo.
- Cada tropa, héroe, edificio y enemigo tiene su propio retrato, y cada tropa, campamento, héroe, poder y bendición, su icono. No son los dibujos del mapa, aunque los nuevos salen de los mismos modelos, vistos de cerca. Están en `disenos/interfaz/`.
- Durante la oleada se puede pulsar cualquier tropa, edificio o enemigo para ver su información.

**El poblado se maneja entero pulsando en el mapa,** con un menú que sale al lado de lo que se pulsa. No hay otro sitio donde comprar:

- **El botón «Construir» (B)**, abajo, al lado del minimapa, abre las categorías militar y civil. Es lo único del poblado que está abajo, y se esconde en combate. Elige la choza y pulsa en la zona marcada para colocarla. El borde verde indica que cabe y el rojo que hay un obstáculo. El clic derecho cancela. Reconstruir una choza destruida es gratis.
- **Una choza:** reclutar, reponer un escuadrón caído, las tres mejoras y, en la selva, la especialidad.
- **La choza de madera (selva):** elegir muralla o torreta para colocarla en el mapa, y mejorar la choza.
- **Una muralla, una puerta o una torreta:** quitarla y recuperar la mitad de la madera, también la de las mejoras. La torreta se puede mejorar. La muralla se puede quitar entera de una vez, y en un trozo se puede poner una puerta.

Reglas:

1. Las chozas se construyen vacías. «Reclutar» compra un escuadrón con carne hasta un máximo de tres grupos por choza. Cada grupo adicional del mismo tipo suma un 25 % del precio base, redondeando al entero más cercano. Los guerreros cuestan 100, 125 y 150 de carne.
2. Cada escuadrón es de un solo tipo de tropa. Al reclutarlo sale de su choza y va andando a un punto de reunión delante del poblado. Desde ahí se elige y se mueve. Solo se queda en la choza, sin luchar, si no cabe fuera.
3. Las bajas no vuelven durante la oleada.
4. Si al acabar la oleada sobrevive al menos una tropa, el escuadrón se repone entero y gratis. Si cae entero, reponerlo cuesta la mitad de la carne de un grupo nuevo.

#### Teclas para construir

Desde el 30 de diciembre de 2026, en la selva y en el valle nevado. Se cambian en Ajustes, en la pestaña «Construir». Los números son fijos.

| Tecla | Qué hace |
|---|---|
| B | Abre el menú de construcción |
| 1 a 8 | Elige esa fila en el menú que esté abierto |
| Q | Dibuja una muralla (selva) |
| E | Pone puertas (selva) |
| T | Coloca torretas (selva) |
| Espacio o Intro | Construye el plano |
| Z | Deshace el último tramo o la última puerta |
| F | Mejora la torreta elegida o la que señala el ratón (selva) |
| X | Quita la muralla, puerta o torreta que señala el ratón. Con Mayúsculas, la muralla entera |

### Intercambios y trampería (selva)

Dos chozas independientes de 300 de vida. Cada una cuesta 40 huesos, se coloca en la zona del poblado y se puede reconstruir gratis. Se usan entre oleadas.

- **Intercambios.** Por 100 huesos se reciben 50 de carne o 60 de madera. Por 100 de madera se reciben 40 de carne.
- **Trampería.** Las trampas se pagan al colocarlas. Dejan pasar a la tribu y se conservan hasta que un enemigo terrestre las activa una vez. Las estacas cuestan 10 huesos y 30 de madera e infligen 60 de daño en un radio de 3 casillas. El foso cuesta 30 huesos y 40 de madera e inmoviliza a un enemigo durante 4 segundos.

### Madera, murallas y torretas

Solo en la selva, desde el 30 de diciembre de 2026. Todas las cantidades son provisionales.

- **La choza de madera** se construye con 40 huesos en la zona del poblado, como las demás. No recluta tropas. Al levantarla por primera vez da 40 de madera. Si cae, reconstruirla es gratis, pero pierde sus mejoras y no vuelve a dar esos 40.
- **La madera se cobra al superar cada ronda,** en una cantidad fija que depende de las mejoras de la choza. Si la choza ha caído en esa oleada, no hay madera. Si se adelantan oleadas, se cobra por cada una.

| Mejora | Cuesta | Madera por ronda | Da para |
|---|---|---|---|
| Sin mejorar | — | 40 | 2 trozos de muralla |
| Primera | 60 huesos | 60 | 3 trozos |
| Segunda | 120 huesos | 80 | 1 torreta |
| Tercera | 180 huesos | 100 | 1 torreta y 1 trozo |

- **Muralla:** 20 de madera cada trozo, que mide 8 × 2 casillas (cuatro sitios), aguanta 800 de vida y cae entero (30 de diciembre de 2026; antes, un sitio, 5 de madera y 200 de vida). Si topa con la roca, con otra obra o con una puerta, se recorta: cada sitio cuesta 5 y da 200 de vida. Primero se dibuja **el plano entero**: cada clic marca una esquina y se ve transparente, con su precio total. Lo que sale en rojo no cabe y no se cobra. Con el clic derecho se deshace el último tramo, y «Construir» lo levanta todo de golpe. Los trozos se unen solos. Cerrar un sendero junto al poblado son entre 2 y 3 trozos, de 40 a 60 de madera.
- **Puerta:** 15 de madera, y ocupa dos sitios seguidos de un tramo recto: medio trozo. Lo que sobra a los lados se queda. Se pone en el plano o en una muralla ya construida, pagando solo los 5 de diferencia. Tiene 200 de vida. Se abre sola cuando se acerca la tribu. Los dinosaurios no pasan nunca por ella: para ellos es muralla.
- **Torreta:** dispara cada 1,5 segundos en los tres niveles. También corta el paso. Se mejora una a una, con madera, y cada nivel tiene su dibujo.

| Nivel | Cuesta | Daño | Vida | Alcance |
|---|---|---|---|---|
| 1 | 80 (construirla) | 18 | 300 | 14 casillas |
| 2 | 35 | 28 | 450 | 15 casillas |
| 3 | 50 | 44 | 650 | 16 casillas |

- **Se construye donde se quiera** entre oleadas, también sobre las mesetas. No se puede en el agua, en el poblado, en las rampas, junto a las entradas ni encima de una tropa o de otra construcción.
- **Los anquilosaurios van a por las torretas** y pegan el triple a lo construido.
- **Los dinosaurios rodean las murallas** si queda algún hueco, aunque sea por otro sendero. Si está todo cerrado, rompen la que les corta el paso. **En cuanto cae un trozo, todos pasan por ese hueco** y dejan de romper los demás; para caber, se aprietan al cruzarlo. Un hueco de un trozo que deje el jugador también vale. Las torretas sí las atacan cuando pasan cerca. Los que vuelan pasan por encima.
- **Las murallas también paran a la tribu,** así que hay que ponerles una puerta o dejarse una salida.
- Lo que sobrevive a la oleada se arregla gratis. Lo que cae, se pierde.

Comprobado con el robot que juega solo en la selva (8 partidas de cada, 30 de diciembre de 2026; es orientativo, porque las bendiciones cambian): con el mapa anterior no ganaba ninguna; con el mapa grande y sin madera gana 2, y con la choza de madera y solo torretas, 4. Si en vez de poner más torretas mejora las tres primeras antes de seguir, gana 3, pero llega a la última oleada en 7 de 8, frente a 5 de 8: las dos formas de gastar valen parecido. No se ha probado con murallas.

Fluidez: con 100 y 500 unidades y sin murallas, cada fotograma tarda lo mismo que antes (12 y 60 ms). Con 300 dinosaurios contra un poblado cerrado del todo, unos 43 ms de media, frente a 34 sin murallas (`casos=abierto,muros` en `prueba_rendimiento.gd`).

### Experiencia de las tropas

- La experiencia se comparte entre los miembros de cada escuadrón. Si sobrevive al menos uno, en la siguiente oleada vuelve el grupo completo con su experiencia. Si caen todos, el escuadrón pierde la experiencia y al reponerlo vuelve al rango básico.
- Los tres rangos son básico, intermedio y avanzado. Al ascender, las tropas cambian de aspecto y mejoran su vida y daño. Un destello dorado, con un rombo por rango, marca el momento.
- Valores de prueba. Cada punto de vida que se quita a un enemigo da un punto de experiencia. En la selva, los escuadrones y héroes necesitan 600 y 1.800 puntos para llegar a intermedio y avanzado. En el resto se mantienen 200 y 600. Los rangos mejoran la vida y el daño un 20 % y un 40 % en total, respectivamente.
- Es independiente de las mejoras que se compran para el campamento.

Los bocetos del guerrero con maza y del jinete de mamut están en `disenos/unidades/lamina_experiencia.png`.

### Enemigos

- Son animales prehistóricos, cada uno con una mecánica diferente.
- Lo que hacen al encontrarse con una defensa depende del animal: rodearla, romperla, pasar por encima...

### Héroes

- Se colocan en el mapa y luchan solos, como una defensa única y potente.
- Ganan experiencia y suben de nivel.

### Bendiciones de las estrellas

Desde el 30 de diciembre de 2026 hay tres elecciones por partida, obligatorias. En cada una salen **tres cartas**, sorteadas entre las de su clase, y se elige una:

| Al superar la oleada | Se elige | Salen tres de estas |
|---|---|---|
| 3 | Una tropa | Hechiceros, mamuts, Guardianes de Hueso o jinetes de raptor |
| 6 | Un héroe | Ruk, Gorak, Zara, Uma o Bruk |
| 9 | Un poder | Lluvia de meteoritos, Ira del cielo, Lluvia de vida, Invierno eterno o Estampida espiritual |

No hay elección inicial. Lo elegido se pierde al reiniciar. Las tropas y los poderes conseguidos se guardan en una bolita de piedra con una estrella, encima del minimapa. Al pulsarla abre un desplegable con todos. Los poderes se usan desde ahí.

- **Tropas.** Esas cuatro empiezan bloqueadas: salen apagadas al final del menú militar. La carta permite construir la choza de la elegida, que se sigue pagando con huesos. Las demás no se pueden conseguir en esa partida y dejan de salir en el menú.
- **Héroes.** Ruk invoca lobos, Gorak aturde, Zara incendia, Uma cura y recupera tropas, y Bruk embiste. **Ya no se compran en la hoguera:** el elegido sale gratis de ella y va al punto de reunión. Entre oleadas se mueve y se gira igual que los escuadrones. Conserva su puesto y experiencia y recupera su vida entre rondas. Si muere no puede volver ni ser resucitado.
- **Poderes.** Se usan **una vez por oleada** y se recargan al acabarla. Si se adelanta una oleada, no se recargan hasta despejar el mapa. Cada meteorito causa 70 de daño, el rayo causa 300 y salta dos veces por 125, la estampida causa 225, la lluvia cura un 30 % y el invierno congela durante 2,5 segundos. Lluvia de meteoritos se dirige a una zona, Ira del cielo a un enemigo y Estampida espiritual a un camino. Esc o clic derecho cancelan la selección sin gastar el poder. Lluvia de vida e Invierno eterno se activan al pulsar y afectan a todas las tropas o a todos los enemigos, respectivamente.
- **Mejoras de tribu: deshabilitadas.** Sangre de mamut, Furia primitiva, Sabiduría de los ancianos, Cazadores expertos y Espíritu indomable ya no se ofrecen.

La partida de prueba dura 15 rondas. La Matriarca raptor llega con la última oleada. Las cantidades de enemigos, el daño y la duración de los poderes son provisionales.

### Rondas de noche

- Algunas rondas especiales ocurren de noche, con ventajas e inconvenientes propios.

## Propuesta de tropas, enemigos y niveles

Queda por decidir si la primera versión pasa de tres defensas y tres animales a los cinco tipos de cada grupo que se describen aquí.

### Campamentos y tropas

Solo la choza de guerreros está desbloqueada al inicio. Se coloca gratis. Lanceros, arqueros, hechiceros, mamuts, guardianes y jinetes de raptor cuestan respectivamente 40, 80, 120, 160, 120 y 60 huesos al construirlos por primera vez. Se puede ahorrar para cualquier choza sin desbloquear las anteriores, pero las de hechiceros, mamuts, guardianes y raptores necesitan antes su carta de la oleada 3.

| Tropa | Carne por grupo | Unidades | Vida por unidad | Ataque | Papel |
|---|---:|---:|---:|---|---|
| Guerreros con maza | 100 | 5 | 110 | 15 por segundo, cuerpo a cuerpo | Cada guerrero bloquea a 1 enemigo |
| Lanceros | 120 | 3 | 60 | 20 cada 1,5 s, alcance 8 | Lanzan jabalinas a media distancia, la mitad que los arqueros (30 de diciembre de 2026; antes, alcance 5) y alcanzan a los voladores |
| Arqueros | 150 | 2 | 70 | 22 cada 1,7 s, alcance 16 | Flechas contra un solo enemigo. Entre disparo y disparo sacan otra flecha y tensan el arco: se doblan las palas y la cuerda va con la mano (31 de diciembre de 2026) |
| Hechiceros | 180 | 2 | 50 | Curan 15 cada 2 s, alcance 5 | Curan a una sola unidad aliada herida, la de menos puntos de vida restantes. No atacan, no se curan a sí mismos ni reparan edificios. Ganan experiencia por la vida recuperada. Las mejoras de fuerza aumentan la cura. |
| Jinetes de mamut | 250 | 1 | 600 | 40 cada 2 s, cuerpo a cuerpo | Cada jinete bloquea hasta 3 enemigos |
| Jinetes de raptor | 120 | 2 | 150 | 20 cada 1 s, cuerpo a cuerpo | Raptores azules con lanza. Velocidad 5. Campamento propio de 60 huesos. Valores provisionales |
| Guardianes de Hueso | 180 | 3 | 240 | 10 cada 1,5 s, cuerpo a cuerpo | Bloquean a dos enemigos terrestres por guardián tras un segundo quietos |

**Muro de costillas.** En la selva y en el valle, el guardián sale a interceptar enemigos a menos de 16 casillas de su puesto, tanto al empezar como al llegar a un destino. Cuando se despeja la zona vuelve a su puesto. La orden de mantener posición impide la persecución. Tras un segundo quieto reduce a la mitad el daño recibido dentro de un arco frontal de 120°. Los flancos y la espalda reciben el daño completo. Al moverse suelta a los enemigos y baja el escudo. Avanza al 70 % de la velocidad de un guerrero. El panel del grupo muestra cuántos están en guardia.

### Mejoras

En la selva, al tener tres escuadrones en una choza, se puede escoger gratis una especialidad para sus tropas. Fuerza añade un 20 % de daño y Fortaleza un 25 % de vida, tras aplicar las mejoras. La elección se conserva mientras exista esa choza. Son valores de prueba.

En la selva los guerreros bloquean a un enemigo y los mamuts a tres. El bloqueo se rompe al separarse o morir el defensor. Los mamuts tienen 800 de vida base, golpean en un radio de 2,5 casillas y anulan el daño adicional de las embestidas que reciben. Los lanceros causan un 75 % más de daño a triceratops y los arqueros disparan con un 15 % más de daño desde las mesetas.

Se compran con carne por campamento y valen para todos sus escuadrones. Cada mejora tiene 3 niveles. El primero cuesta 60, el segundo 120 y el tercero 180.

| Mejora | Efecto por nivel |
|---|---|
| Armas | +25 % de daño |
| Resistencia | +30 % de vida |
| Instinto | Ataca un 15 % más a menudo |

### Dinosaurios

| Enemigo | Vida | Casillas por segundo | Daño a tropas por segundo | Recompensa | Rasgo |
|---|---:|---:|---:|---:|---|
| Compsognathus | 30 | 2,5 | 4 | 3 | Llega en manada |
| Velocirraptor | 70 | 2,5 | 10 | 6 | Rápido |
| Pterosaurio (reptil volador) | 60 | 2 | 0 | 8 | Vuela y no se puede bloquear |
| Anquilosaurio | 250 | 1 | 12 | 14 | Plan inicial. El de la selva es distinto: está en sus reglas de oleadas |
| Triceratops | 400 | 1,2 | 25 | 20 | Embiste y hace el doble de daño en el primer golpe |

### Oleadas

#### Selva RTS

**Dilofosaurio en pruebas (31 de diciembre de 2026).** En los mapas RTS, el botón «Dilo» del panel de desarrollo suelta tres ejemplares. Tiene el cuello alto, dos crestas rojas, una vela dorsal y una aleta en la cola. La gola se mantiene entreabierta y se despliega al escupir. Escupe un chorro morado que se estira y se rompe en hilos durante los 0,45 s de vuelo. Al impactar salpica durante 0,35 s. Para probar el modelo tiene 55 de vida base, 25 de daño directo, alcance de 16 casillas y una pausa de 2,5 s. Su incorporación a las oleadas y el daño prolongado quedan pendientes.

Fuera de las avalanchas, los raptores salen de uno en uno cada 0,24 s y los triceratops cada 0,52 s. Los raptores se reparten en cinco columnas y los triceratops en dos, y se juntan al acercarse a la hoguera. Los pterodáctilos vuelan sobre el mismo sendero que la manada. **Ningún dinosaurio abandona una pelea:** si tiene una tropa a menos de 20 casillas y puede llegar a ella, deja el camino y va a por ella; cuando no queda ninguna cerca, sigue hacia la hoguera (30 de diciembre de 2026). Hacen otra cosa los gallimimus, que corren a la hoguera; los pterodáctilos, que buscan tiradores; los anquilosaurios y paquicefalosaurios, que prefieren lo construido, y Sarka cuando se enfurece.

Los cinco héroes conservan el 60 % de la vida y el daño de su ficha en la selva y el 80 % en el valle. Las recargas avanzan al 64 % y al 80 % del ritmo base, respectivamente. Uma cura dos puntos por pulso y los lobos de Ruk tienen 90 de vida y 11 de daño.

Cada partida sortea las entradas de cada oleada. La choza del explorador cuesta 80 huesos y revela automáticamente los caminos de la próxima oleada durante la preparación. Por 150 huesos se mejora para identificar las manadas de cada camino. Los informes son gratuitos.

| Oleada | Raptores | Triceratops | Caminos |
|---|---:|---:|---:|
| 1. Primeras huellas | 8 | 0 | 1 |
| 2. La manada | 14 | 0 | 1 |
| 3. Ataque dividido | 20 | 0 | 2 |
| 4. La embestida | 18 | 3 | 1 |
| 5. Cuerno Rojo | 28 | 4, incluido el jefe | 2 |
| 6. La contraofensiva | 80 | 0 | 2 |
| 7. La estampida | 120 | 0 | 2 |
| 8. La emboscada | 60 | 5 | 2, separados por 12 s |
| 9. El asedio | 60 | 13 | 3 |
| 10. La gran horda | 216 | 0 | 3 |

**Avalanchas.** Las rondas 6, 7 y 10 empiezan por todos sus caminos a la vez. En cada entrada sale un animal cada 0,10 segundos. Estas rondas no llevan dinosaurios pesados. La séptima es enteramente terrestre.

| Ronda | Selva y Selva 2 (raptores / Gallimimus / pterodáctilos) | Valle nevado (mismo orden) |
|---|---|---|
| 6 | 40 / 30 / 10 | 24 / 18 / 6 |
| 7 | 60 / 60 / 0 | 36 / 36 / 0 |
| 10 | 108 / 81 / 27 | 60 / 45 / 15 |

Desde la cuarta oleada hasta la décima, salvo la séptima, aparecen **pterodáctilos** en la selva y en el valle, que sustituyen a los raptores cazadores rojos (29 de diciembre de 2026). Siguen su sendero hasta encontrar tropas a 20 casillas o menos. Entonces dan la misma prioridad a arqueros, hechiceros y lanceros, eligiendo por cercanía. Si no hay tiradores, atacan a las demás tropas cercanas. Al despejarse la zona retoman el sendero. Pueden sobrevolar paredes y tropas, llegar a las mesetas y nadie los bloquea. Atacan en vuelo. Solo les dan los que disparan y la hoguera. Tienen 100 de vida, 15 de daño y velocidad 2,8. Cuentan dentro de los raptores de la tabla. Fuera de las avalanchas, en la selva sale uno de cada tres por cada camino, redondeando hacia arriba. En el valle se reparten por columnas y tienen 140 de vida. Desde la sexta pueden aparecer **gallimimus**, que sustituyen a los raptores veloces amarillos (29 de diciembre de 2026). Corren a 180 en los tramos sin defensas (los demás, a 134) y a 4,5 cerca de ellas. Siguen el sendero hacia la hoguera. Al encontrar a una tropa cercana intentan rodearla y morderla por la espalda. Si no tienen espacio o tardan demasiado, atacan directamente. Solo los sujetan los guerreros y los mamuts. Nadie los persigue lejos de su puesto. Tienen 45 de vida y 10 de daño, y fuera de las avalanchas son uno de cada cuatro raptores en los caminos donde salen. También puede aparecer un **anquilosaurio** por camino, que sustituye al triceratops acorazado azul (29 de diciembre de 2026). Tiene 400 de vida y las flechas de los arqueros le hacen la mitad de daño; las lanzas, un 75 % más, como a los triceratops. Su **coletazo** hace 20 de daño cada 1,4 segundos a su rival y a todas las tropas que tenga alrededor, menos a las que están en una meseta. No embiste y es algo más lento que un triceratops (1,0). **Va a por las torretas** desde 40 casillas, aunque tenga tropas más cerca; si no hay ninguna a su alcance, a por las chozas que tenga al lado. Hace el triple de daño (60) a torretas, murallas, puertas y chozas, pero no a la hoguera (30 de diciembre de 2026). Desde la novena sale un **paquicefalosaurio** por el segundo camino, que sustituye al demoledor violeta (29 de diciembre de 2026). Va a por los edificios cercanos y sus cabezazos hacen el doble de daño a las chozas (50), pero no a la hoguera ni a las tropas (25). Tiene 400 de vida, embiste como un triceratops y las lanzas también le hacen un 75 % más. Los pterodáctilos, los gallimimus, los anquilosaurios y los paquicefalosaurios tienen modelo propio (`modelar_pterodactilo.py`, `modelar_gallimimus.py`, `modelar_anquilosaurio.py` y `modelar_paquicefalosaurio.py`, en `disenos/modelos/`). Ya no queda ninguna variante hecha solo con un tinte.

#### Propuesta original de oleadas

Esta tabla se conserva como referencia para las especies pendientes. La vida de los dinosaurios se multiplica por 1 en el nivel 1, por 1,4 en el nivel 2 y por 1,9 en el nivel 3.

| Oleada | Composición |
|---:|---|
| 1 | 10 compsognathus |
| 2 | 20 compsognathus |
| 3 | 8 velocirraptores |
| 4 | 20 compsognathus, 6 velocirraptores |
| 5 | 6 pterosaurios, 10 velocirraptores |
| 6 | 4 anquilosaurios, 15 compsognathus |
| 7 | 15 velocirraptores, 8 pterosaurios |
| 8 | 3 triceratops, 20 compsognathus |
| 9 | 6 anquilosaurios, 10 pterosaurios |
| 10 | 5 triceratops, 15 velocirraptores |

### Niveles y jefes

El trazado con caminos fijos que se describe a continuación queda pendiente de adaptar al mapa abierto.

La rejilla mide 40 × 22 casillas. Las coordenadas se cuentan desde la esquina superior izquierda y los intervalos incluyen ambos extremos. Los caminos tienen 4 casillas de ancho.

#### Nivel 1. La selva

El camino tiene forma de U y se compone de tres tramos.

| Tramo | Columnas | Filas |
|---|---|---|
| Superior | 0 a 33 | 3 a 6 |
| Derecho | 30 a 33 | 3 a 18 |
| Inferior | 3 a 33 | 15 a 18 |

La **aldea** ocupa las columnas 3 a 4 y las filas 15 a 18.

En la selva RTS hay 10 oleadas de dificultad creciente. En la quinta aparece **Cuerno Rojo**, un triceratops de 10 metros, con dibujo propio y 800 de vida. Embiste con daño triple en su primer golpe y recarga la embestida cada 8 segundos. Tras superar las oleadas 3, 6 y 9 es obligatorio elegir una bendición.

Después de la décima oleada llega **Sarka, la Matriarca**. Tiene 8.000 de vida, velocidad 1,2 y daño 60. En la selva y en el valle llega sola. A los 6 segundos y después cada 12 segundos mientras esté viva, entran 10 raptores por cada uno de los otros dos senderos, 20 por tanda. En la selva, al 35 % de vida prioriza la hoguera y reduce un 30 % la pausa entre golpes. Hay que derrotarla y eliminar a los refuerzos. Las cifras de ambos jefes son provisionales.

En la partida clásica de 15 rondas, la Matriarca conserva sus 2.000 de vida y llama a 3 velocirraptores cada 10 segundos.

## Primera versión

Sirve para comprobar si el juego divierte. Incluye:

- 1 mapa y 15 rondas, que empiezan con un botón
- El edificio central
- 3 defensas
- 3 animales
- 5 héroes que suben de nivel
- Algunas bendiciones

Se deja para después: varios niveles.

**Estará lista cuando** se pueda jugar una partida entera, de la ronda 1 a la 15, y ganar o perder sin errores.

## Pendiente

### Hace falta para la primera versión

- [ ] Qué 3 animales salen y qué hace cada uno.
- [ ] Qué 3 defensas hay y en qué se diferencian.
- [ ] Cómo ganan experiencia las tropas, cuánta necesitan para subir de rango y qué mejora en cada uno.
- [ ] Si la experiencia es de cada unidad o de todo el grupo, y si se pierde al caer.
- [x] Los huesos desbloquean chozas y la carne permite reclutar, reponer y mejorar tropas.
- [x] Se puede encerrar del todo el poblado con murallas: entonces los dinosaurios las rompen.
- [ ] Si la primera versión incluye otros edificios además del central.
- [ ] Si la primera versión incluye alguna ronda de noche.
- [ ] Ajustar tras las pruebas los costes en huesos, carne y madera y los premios por oleada.
- [ ] Si el valle nevado se agranda y tiene también madera, murallas y torretas.
- [ ] Nivel máximo de un campamento. Provisional: 3, es decir, 3 escuadrones.
- [ ] Qué pasa con los escuadrones si destruyen su campamento. Provisional: se pierden con él al acabar la oleada.

### Hace falta para el equilibrio

- [ ] Si la partida debe ser más fácil o más difícil. Al agrandar las chozas quedaron más separadas y ya no hacen de escudo, así que la hoguera de la selva y del valle nevado pasa de 1.000 a **1.800 de vida**. Con eso, la partida cuesta lo mismo que antes de agrandar. Resultados de un robot que juega solo, sin dar órdenes, sin adelantar oleadas y con la economía de huesos y carne (3 partidas de cada, 29 de diciembre de 2026):

| Estrategia | Dibujos antiguos, hoguera de 1.000 | Dibujos nuevos, hoguera de 1.800 |
|---|---|---|
| Todas las tropas, selva | Gana 1 de 3; las otras caen ante la jefa | Gana 2 de 3; la otra cae ante la jefa |
| Todas las tropas, valle nevado | Gana 3 de 3 | Gana 1 de 3; las otras caen ante la jefa |
| Guerreros y arqueros, selva | Gana 2 de 3; la otra cae ante la jefa | Gana 2 de 3; la otra cae ante la jefa |
| Solo guerreros, selva | Pierde en las oleadas 8 y 9 | Pierde en las oleadas 9 y 10 |

### Hace falta para la vista en diagonal

- [ ] Cómo se ve una tropa que queda detrás de un árbol o de un edificio.

### Hace falta para los efectos visuales

- [ ] Cuántas unidades a la vez tiene que aguantar el juego con fluidez.

### Puede esperar

- [ ] Ventajas e inconvenientes de la noche.
- [ ] Si algo se conserva de una partida a otra.
- [ ] Música y sonidos.
- [ ] Quién hace qué en el equipo.
