# Efectos visuales: funcionamiento y medidas

Describe el gestor de efectos, los efectos aprobados, el decorado animado y su coste medido. Las medidas son de diciembre de 2026 y cada tabla indica sus condiciones.

## Resumen

- La oleada 10 que se midió juntaba unas **100 unidades** e iba fluida. Es anterior a las avalanchas, que en la selva llegan a 216 enemigos: **pendiente de medir**.
- Con 500 unidades no se llega a 60 imágenes por segundo, ni siquiera sin efectos: limita el cálculo de la pelea, no la tarjeta gráfica.
- Los efectos se dibujan todos juntos, por lo que su coste es bajo.

## Normas

Los pasos para añadir un efecto están en [`como-anadir-efectos.md`](como-anadir-efectos.md).

1. Cada tipo de efecto se propone con una ficha. No se hace hasta que se aprueba de forma explícita.
2. Los efectos no cambian la pelea: el daño, los disparos, las muertes y los tiempos son los mismos con ellos y sin ellos.
3. Después de cada efecto se mide contra una oleada grande, antes de proponer el siguiente.
4. **No hay un máximo de coste,** pero se mide y se documenta lo que cuesta cada efecto, y no puede haber fugas de memoria. Los topes de partículas y la calidad automática siguen puestos.

## Cómo está hecho el juego

- Godot 4.8, GDScript, 2D, con el modo de dibujo «Compatibility». El modo actual es el RTS: la selva, selva 2 y el valle nevado.
- Cada unidad busca rival, anda y pega con su propio código (`unidad.gd` y `movimiento.gd`). Su dibujo y su sombra van aparte (`figura.gd`).
- **El daño no depende del dibujo.** Jabalinas, flechas y orbes de las tropas son solo un dibujo que vuela: el daño se hace al soltarlos. La excepción es la flecha de la hoguera, que hace daño al llegar.
- Al morir, la unidad se cae, se queda un momento en el suelo y se deshace. El dibujo del cuerpo sigue aunque la unidad ya no exista.
- Los proyectiles los pinta todos un solo nodo (`juego/proyectiles.gd`) y se reutilizan.
- Las sombras se pintan en una sola capa y los sonidos tienen un máximo a la vez.

## Medidas de partida

Anteriores al arreglo de los tirones y al gestor de efectos.

Todo **medido**, en la selva RTS, sin efectos nuevos y con la versión `8d6d596` del juego. Equipo: Intel Core Ultra 7 255H, gráfica integrada Intel Arc 140T, 16 GB, ventana de 1920 × 1094, cámara fija con la vista más alejada, con cargador y sin sonido. Media de 3 repeticiones con la misma semilla.

| Prueba | Unidades | FPS medios | 1 % más lento (FPS) | Fotograma | Peor fotograma | Pelea | Animación y resto | Dibujo (CPU) | Gráfica | Llamadas de dibujo | RAM / VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Mapa vacío | 0 | 369 | 115 | 2,7 ms | 8,8 ms | 0,1 | 0,1 | 1,5 | 1,6 | 565 | 82 / 200 MB |
| **Oleada 10 real** | 98 | **182** | **60** | 5,5 ms | 48,6 ms | 1,7 | 0,6 | 1,8 | 1,5 | 616 | 89 / 626 MB |
| Básica | 100 | 165 | 58 | 6,1 ms | 17,4 ms | 1,7 | 0,8 | 2,1 | 2,1 | 859 | 85 / 518 MB |
| Media | 250 | 85 | 30 | 11,8 ms | 33,5 ms | 4,8 | 1,8 | 2,9 | 2,3 | 1.271 | 88 / 518 MB |
| Grande | 500 | 42 | 13 | 23,8 ms | 80 ms | 11,9 | 3,9 | 4,2 | 2,8 | 2.005 | 93 / 498 MB |
| Mágica | 500 | 43 | 13 | 23,5 ms | 80 ms | 11,9 | 3,9 | 3,9 | 2,5 | 1.656 | 93 / 498 MB |
| Proyectiles | 1.000 | 18 | 5 | 55 ms | 207 ms | 32,7 | 8,1 | 7,1 | 2,9 | 3.419 | 102 / 337 MB |
| Masiva | 1.000 | 18 | 5 | 56 ms | 207 ms | 33,6 | 8,3 | 7,1 | 3,5 | 3.384 | 103 / 498 MB |
| Extrema | 2.000 | 7 | 1 | 147 ms | 763 ms | 101,5 | 18,4 | 11,6 | 4,3 | 6.030 | 123 / 498 MB |

- **500 muertes a la vez:** el fotograma pasa de unos 25 ms a 33 y luego baja. Hoy no dan un tirón grande.
- **Combate seguido** (150 unidades, con relevos, 10 minutos de juego): la RAM se queda en 86 MB y los objetos no aumentan. No se ve ninguna fuga.
- **Valle nevado:** cuesta lo mismo que la selva, dentro de lo que varían las medidas (una sola repetición).
- **Con sonido**, 100 unidades: el fotograma medio sube menos de 1 ms, pero el 1 % más lento baja de unos 56 a 43 FPS (medido en la velocidad lenta).

### Condiciones y límites

- **El equipo de medida alterna entre dos velocidades.** En la lenta todo tarda casi el doble: 100 unidades, 88 FPS; 250, 45; 500, 22; 1.000, 10; 2.000, 4; la oleada real, unos 100. La causa se desconoce. Por eso la herramienta apunta el «ritmo» del ordenador (6 es rápido, 12-16 es lento). El antes y el después se miden seguidos, alternando y con el mismo ritmo.
- **Cada fotograma calcula un solo paso de pelea.** En una partida, cuando el juego no llega a 60, tiene que calcular varios y va aún peor. A tiempo real y en la velocidad lenta, 500 unidades se quedaron en **5,6 FPS**.
- Las batallas de prueba son peores que las reales: todas pelean desde el principio y nadie muere. Salvo la oleada real, cada caso son 90 o 180 fotogramas, así que el 0,1 % más lento no dice nada.
- **No se ha podido medir:** cuánta memoria se pide en cada momento. GDScript no tiene recolector de basura, así que no hay pausas por ese motivo.

### Qué limita el rendimiento

1. **Buscar rival.** Cada unidad mira a todas las del otro bando: con el doble de unidades cuesta casi cuatro veces más. Con 2.000 es cerca de la mitad del fotograma.
2. **Tirones (arreglado, ver más abajo).** Todas buscaban rival en el mismo fotograma, uno de cada nueve. El código intentaba repartirlas al azar, pero el reparto se perdía en la primera búsqueda. Con 500 unidades, ese fotograma dedicaba 84 ms a la pelea y los demás, unos 15 (en la velocidad lenta). Repartiéndolas, sin cambiar nada más, el 1 % más lento pasó de unos 12 a unos 23 FPS (en la rápida). La media no cambia.
3. **Moverse entre las demás.** Es el resto del coste de la pelea.
4. **Dibujos y sombras.** Con 500 unidades son unos 6 ms del fotograma. La gráfica va sobrada.

## El gestor de efectos

Está en `juego/efectos.gd` y funciona en los dos mapas RTS. Las unidades solo avisan de lo que pasa: golpe, muerte, disparo y llegada del proyectil. Las listas `FICHAS` y `AVISOS`, en `juego/efectos_fichas.gd`, dicen qué efectos hay y cuándo salen: **ahí solo entra lo aprobado**. En ese archivo están también los tiempos del golpe, de las caídas, de los edificios y de la vibración.

- **Un solo dibujo por capa.** Hay dos: el suelo, bajo las sombras, y el aire, sobre las tropas. Las partículas no son nodos: las mueve la gráfica con `efectos.gdshader`.
- **Sitio fijo que se reutiliza:** 1.000 partículas en el aire y 150 manchas en el suelo. Además, como mucho 100 impactos, 75 muertes y 100 estelas a la vez, y 200 partículas y 50 manchas nuevas por fotograma. No hay luces.
- **Prioridades:** cuando falta sitio, se quita primero lo menos importante. Las manchas nuevas sustituyen a las viejas.
- **Matanzas:** las muertes cercanas y simultáneas se juntan, y lo que cabe se reparte por toda la batalla.
- **Fuera de la cámara** no se crea nada.
- **Calidad automática:** de Ultra a Emergencia. Baja tras medio segundo lento y sube tras tres segundos fluidos. Si al subir vuelve a ir lento, espera cada vez más.
- **Sangre activada.** En Emergencia se conserva un 12,5 % de la cantidad habitual, con un mínimo de una partícula por efecto mientras quede cupo. En ambos mapas se comprobaron cinco heridas y cinco muertes simuladas en Emergencia (15 partículas en total) y cinco muertes de raptores en Ultra (45). Las manchas se vieron en las capturas de ambos mapas.
- **Su propio azar:** la pelea sale idéntica con efectos y sin ellos.
- **Panel de desarrollo (F1):** debajo se ve la calidad, las partículas y los efectos descartados. También salen en los monitores de Godot.

La calidad máxima, la sangre y la vibración con los destellos se eligen en Ajustes, pestaña Efectos. Al quitar la sangre, las manchas que ya hay desaparecen al momento; las grietas y los escombros se quedan.

**Para comprobarlo:** `godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_efectos.gd`. Usa cuadrados blancos inventados que el juego no tiene.

### Coste del gestor

Medido alternando, con el equipo en la velocidad lenta. Media de 3 repeticiones, salvo donde se indica. «Carga máxima» son cuadrados de prueba en cada golpe, disparo y muerte, con la calidad fija al máximo.

| Fotograma medio | Sin gestor | Gestor vacío | Carga máxima |
|---|---:|---:|---:|
| 100 unidades | 11,4 ms | 11,1 ms | 12,0 ms (+5 %, 2 repeticiones) |
| 500 unidades | 44,6 ms | 43,4 ms | 44,8 ms (+0,5 %) |
| 500 muertes a la vez | 33,9 ms | — | 34,5 ms (+2 %, 2 repeticiones) |
| Oleada 10 real, 1 repetición | 10,5 ms | 10,4 ms | — |

El gestor vacío no tiene un coste apreciable: las diferencias están dentro de la variación de la medida. La carga máxima suma una sola llamada de dibujo.

**Batallas muy grandes.** Si la propia pelea va lenta, la calidad automática baja hasta Emergencia y casi no se ven efectos, aunque cuesten poco. En esta velocidad pasa con 500 unidades.

## Efectos aprobados

### Las diez mejoras del combate (30 de diciembre de 2026)

Diez mejoras aprobadas en conjunto, solo para los mapas RTS. **Sustituyen el aspecto de los impactos, la sangre y las estelas que se describen más abajo**, que se conservan como referencia de medida.

| | Qué se ve | Partículas |
|---|---|---:|
| 1. Proyectiles | Salen de la mano y vuelan en curva. Al llegar, el enemigo reacciona y entonces baja su barra. El daño sigue siendo inmediato | 3 a 5 de estela |
| 2. Golpes con peso | Destello de hueso de 0,05 a 0,09 s, retroceso de 2 a 8 píxeles, postura de dolor y pausa de 0,05 a 0,09 s en los fuertes | — |
| 3. Muertes | Caída, polvo al tocar el suelo, el cuerpo se queda 1,6 s (los jefes, 5) y se deshace en 0,7 s | 13; los grandes, 26; los jefes, 69 (hoy, más: ver «Los jefes, a su tamaño») |
| 4. Golpes normales | Cada arma tiene su dibujo, pequeño | 4 a 6; los grandes, 13 o 14 |
| 5. Torreta, hoguera y Arqueros | La torreta da un tirón y deja polvo ocre; la hoguera lanza tizones que prenden; la flecha se clava | 4 a 6 |
| 6. Edificios | Caen a su sitio y levantan polvo; brillan al mejorar; se desmontan al vender; se hunden entre maderos y humo. La muralla, de punta a punta | 6 a 55; la hoguera al caer, 150 |
| 7. Poderes y héroes | Meteoritos con cráter, rayo que salta, mamuts de pintura rupestre, manos y copos | 3 a 102 |
| 8. Jefes | Golpe, pisadas, llegada y caída propios, con vibración | 22 el golpe |
| 9. Momentos | Brochazo de ocre con el nombre de la oleada (rojo el de los jefes) y ascuas de la hoguera | 14 a 132 |
| 10. Ambiente | Hojas o copos, luz del fuego a escalones, polvo en las pisadas grandes | 2 a 5 por pisada |

- **Topes:** los de siempre (1.000 en el aire y 150 en el suelo). Además, 40 cuerpos como mucho en Ultra y ninguno en Emergencia, y 600 proyectiles dibujados.
- **Con muchos enemigos** se quitan primero las estelas, el polvo de las pisadas y los cuerpos.
- **Ajustes:** «Vibración de la cámara y destellos» tiene normales, reducidos y no.
- **La pelea es la misma.** Con la versión `66aac23` y con esta se jugó la misma batalla, con los cuatro héroes y los cinco poderes, en la selva y en el valle: vida y sitio de todas las unidades y edificios, apuntados cada medio segundo durante 40, salen iguales.
- **Mapa antiguo (volcán):** sin probar. Comparte código, así que también cambian allí los dibujos de los proyectiles.

#### Coste

Medidas del 30 de diciembre contra la versión `66aac23`, alternadas, en la selva, con la calidad al máximo y **con batería, sin cargador**. La velocidad del equipo variaba hasta cinco veces, así que solo se incluyen las medidas con el `ritmo` entre 9 y 12:

| | Antes | Ahora | | Repeticiones válidas |
|---|---:|---:|---:|---:|
| 100 unidades, fotograma medio | 8,96 ms | 8,68 ms | −3 % | 2 y 2 |
| 500 unidades, fotograma medio | 44,5 ms | 47,6 ms | +7 % | 1 y 1 |
| 500 muertes a la vez, fotograma medio | 33,7 ms | 35,5 ms | +5 % | 2 y 1 |
| 500 muertes a la vez, peor fotograma | 103 ms | 120 ms | +17 % | 2 y 1 |

Salen menos partículas que antes (con 100 unidades, 757 a la vez en vez de 897) y unos 5 MB más de RAM.

**Pendiente de medir:** la oleada 10 real, el valle nevado y las tres repeticiones de 500 unidades. Con una sola repetición, el 7 % puede deberse a la variación del equipo. Limitación conocida: `con_cargador` aparece como `true` aunque el equipo no esté enchufado.

### Cura del hechicero y galope del jinete de raptor (30 de diciembre de 2026, calidad espectacular)

La cura sustituye al antiguo impacto del orbe (`impacto_orbe`). Sin dibujos nuevos.

| | Qué se ve | Partículas | Duración |
|---|---|---:|---:|
| Cura (`cura_hechicero` y `cura_hechicero_suelo`) | Al llegar el orbe, la luz se recoge en el herido, sube una cruz con motas verdes y queda un círculo pintado a sus pies | 15 y 5 en el suelo | hasta 1,3 s |
| Galope (`paso_galope`) | Una nube grande y dos pequeñas que se quedan atrás, y dos terrones que saltan hacia atrás. Dos veces en cada vuelta del paso | 5 | hasta 0,55 s |

Las curas muy juntas se unen en una. El galope es de lo primero que se quita. La cruz de la lluvia que cura sale a la altura del pecho, para que no la tape la barra de vida. **Pendiente de medir.**

### Los jefes, a su tamaño (30 de diciembre de 2026)

Cada jefe tiene efectos propios, medidos sobre su dibujo: los de Sarka acaban en `_sarka` y los de Cuerno Rojo son los `_jefe` e `impacto_cuerno_rojo`. No se estira nada: salen más y más separados. Lo único dibujado de nuevo son sus huesos (`trozos_jefes.js`, casillas 112 a 117). Partículas, antes y ahora:

| | Qué cambia | Antes, los dos | Cuerno Rojo | Sarka |
|---|---|---:|---:|---:|
| Golpe | La polvareda se abre alrededor de a quien pega. Sarka da tres zarpazos de ida y tres de vuelta | 22 | 24 | 39 |
| Pisada | El polvo sale alrededor de las patas | 5 | 6 | 11 |
| Llegada | La nube nace en el borde de su cuerpo | 21 | 24 | 39 |
| Muerte, caída y huesos | El anillo rodea el cuerpo entero; el de Sarka sale en dos olas. La sangre se reparte por lo que ocupa y queda un esqueleto grande, con el cráneo de cada uno, montado con varias casillas (`"sitio"`) | 69 | 79 | 125 |

Las flechas, lanzas, orbes y tizones les dan en el cuerpo y no en los tobillos (`ALTO_JEFE`, en `efectos_fichas.gd`). A quien vuela, también se le ve el golpe a su altura.

El esqueleto mira siempre a la derecha, aunque el jefe caiga hacia el otro lado.

**La pelea es la misma:** la batalla de prueba, con los dos jefes, los cuatro héroes y los cinco poderes, sale igual antes y después en la selva y en el valle. **Pendiente de medir** su coste.

### Impactos (28 de diciembre de 2026, calidad espectacular)

Salen cuando el golpe alcanza. Los de quien lanza algo salen cuando llega el proyectil, aunque el daño se haga al soltarlo, como ya pasaba. Duran como mucho 0,6 segundos y no llevan sangre.

| Quién | Qué se ve | Partículas |
|---|---|---:|
| Guerrero, Ruk | Destello, chispas y esquirlas de hueso | 13 |
| Lancero | Pinchazo, chispas y astillas | 10 |
| Hechicero | Estallido de magia, chispas y motas que suben | 13 |
| Jinete de mamut, Gorak | Onda grande, destello, polvo y piedras | 16 |
| Velocirraptor, lobos de Ruk | Zarpazo y chispas | 7 |
| Triceratops, Bruk | Cornada, onda, chispas y polvo | 15 |
| Zara | Llamarada y ascuas | 10 |
| Uma | Estallido verde y motas | 9 |

Sarka usa el zarpazo y la sangre de los velocirraptores, 2,5 veces más grandes, como ella (`tamano_efectos`). La flecha de la hoguera y los poderes de las bendiciones no tienen impacto nuevo: no son unidades. Los dibujos salen de `disenos/efectos/generar_efectos.js`.

**Coste.** Medidas alternadas con y sin efectos, con la calidad fija al máximo y el equipo en la velocidad rápida. 3 repeticiones; 2 en las muertes. La oleada real, 1 repetición y con calidad automática, que se quedó en Ultra.

| | Fotograma medio | 1 % más lento | Más partículas a la vez |
|---|---:|---:|---:|
| 100 unidades | 6,26 → 6,35 ms (+1,5 %) | 63,9 → 60,8 FPS (−5 %) | 751 |
| 500 unidades | 24,66 → 25,01 ms (+1,4 %) | 19,9 → 20,8 FPS | 390 |
| 500 muertes a la vez | 20,78 → 21,12 ms (+1,6 %) | 22,9 → 22,0 FPS (−4 %) | 364 |
| Oleada 10 real | 5,73 → 5,84 ms (+1,9 %) | 45,7 → 46,1 FPS | 179 |

Una sola llamada de dibujo más y 0,25 MB más de RAM. La memoria de vídeo no sube de forma apreciable. 

Con 500 unidades el juego ya iba por debajo de 60 FPS sin efectos: eso no lo arregla ni lo empeora este cambio.

### Salpicadura al morir (28 de diciembre de 2026, calidad propuesta)

Todas las unidades que mueren, menos los edificios: 8 gotas que saltan (0,3 a 0,6 segundos) y 1 mancha en el suelo que se borra (3 a 10 segundos). Las de mamut, triceratops y Bruk son mayores. Como mucho hay 75 muertes y 150 manchas a la vez, y las muy juntas se unen en una.

Medidas alternadas con y sin sangre (`sangre=no`), con los impactos puestos y en la velocidad rápida:

| | Sin sangre | Con sangre |
|---|---:|---:|
| 500 muertes a la vez, fotograma medio (3 repeticiones) | 20,9 ms | 19,7 ms |
| 500 muertes a la vez, 1 % más lento | 23,9 FPS | 24,9 FPS |
| Oleada 10 real, fotograma medio (1 repetición) | 5,82 ms | 5,80 ms |

La diferencia está dentro de la variación de la medida: su coste no es apreciable.

### Estela de proyectiles (28 de diciembre de 2026, calidad propuesta)

Jabalina: raya de aire claro. Orbe: brillos verde azulados. Son 5 partículas por disparo, de 0,15 a 0,3 segundos, repartidas por el camino: se apuntan todas al disparar y cada una aparece cuando pasa el proyectil, así que no hay trabajo en cada fotograma. Como mucho hay 100 estelas a la vez y son lo primero que se quita.

Medidas alternadas con y sin estelas (`quita=disparo`), con los demás efectos puestos:

| | Sin estelas | Con estelas |
|---|---:|---:|
| 100 unidades (3 repeticiones, velocidad rápida) | 6,18 ms | 6,30 ms (+1,9 %) |
| 500 unidades (3 repeticiones, velocidad rápida) | 24,8 ms | 25,4 ms (+2,4 %) |
| Oleada 10 real (2 repeticiones, velocidad lenta) | 10,7 ms | 10,4 ms (no se nota) |

En el 1 % más lento, un 7 % peor con 100 unidades y un 6,5 % peor con 500.

### Todos los efectos juntos

Contra ninguno (`efectos=no`), con la calidad fija al máximo, 4 repeticiones alternadas en la velocidad lenta:

| | Sin efectos | Con todos | |
|---|---:|---:|---:|
| 100 unidades, fotograma medio | 11,66 ms | 12,20 ms | +4,6 % |
| 100 unidades, 1 % más lento | 41,5 FPS | 39,0 FPS | −6 % |
| 500 unidades, fotograma medio | 45,2 ms | 45,0 ms | no se nota |

Estas medidas son de antes de la sangre al recibir golpes.

### Sangre al recibir golpes (28 de diciembre de 2026)

Un chorro corto y 5 gotas (6 en mamut, triceratops y Bruk) hacia donde empuja el golpe, de 0,24 a 0,45 segundos. Después se redujo su tamaño sin cambiar el número de partículas; las medidas de abajo son anteriores a ese ajuste. Con un proyectil, sale cuando llega. Los edificios no sangran. Como mucho hay 100 a la vez, y se quita con la opción Sangre de Ajustes.

Medidas alternadas, en la velocidad lenta y con la calidad al máximo. 3 repeticiones; 1 en la oleada real:

| Fotograma medio | Sin efectos | Todos menos esta sangre | Todos |
|---|---:|---:|---:|
| 100 unidades | 11,73 ms | 11,97 ms | 11,99 ms |
| 500 unidades | 45,1 ms | 45,7 ms | 45,7 ms |
| Oleada 10 real | 10,63 ms | 10,77 ms | 10,94 ms |

Con 100 unidades, el 1 % más lento pasa de 56,7 a 54,5 FPS con esta sangre; sin ningún efecto es 58,0. Todos los efectos juntos salen aquí un 2,2 % más caros que ninguno; en la tanda anterior, un 4,6 %. La diferencia se debe a la variación del equipo: el coste real está en ese margen.

### Golpe del jinete de raptor (30 de diciembre de 2026)

Al clavar la lanza sale el mismo impacto que con la jabalina del lancero (`impacto_jabalina`): pinchazo, chispas y astillas, 10 partículas. No hay dibujos nuevos ni estela.

Medidas alternadas con y sin este efecto (`quita=golpe/jinete_raptor_1`), con todas las tropas cambiadas por jinetes (`tropas=jinete_raptor_1`), la calidad al máximo y el cargador puesto. Media de 3 repeticiones, con el `ritmo` entre 16 y 26:

| | Fotograma medio sin él | Con él | 1 % más lento |
|---|---:|---:|---:|
| 100 unidades | 14,4 ms | 14,4 ms | 46,1 → 43,5 FPS |
| 500 unidades | 84,6 ms | 71,8 ms | 8,0 → 8,9 FPS |
| 500 muertes a la vez | 35,8 ms | 33,0 ms | 9,7 → 8,8 FPS |
| Oleada 10 real, con 6 jinetes | 15,0 ms | 13,7 ms | 27,1 → 29,7 FPS |

Las diferencias están dentro de la variación de la medida: su coste no es apreciable. En la oleada real suma un 2 % de partículas (5.095 → 5.214). Con 100 unidades o más que golpean a la vez ya se llega al tope de 200 partículas nuevas por fotograma, así que ocupa el sitio de otras. Estos números no se pueden comparar con los de las tablas anteriores: son otras tropas.

## El decorado que se mueve (29 de diciembre de 2026)

No son efectos de combate: no pasan por el gestor, no los pone ninguna unidad y no cambian la pelea. Las hojas, los copos y la luz del fuego (30 de diciembre) van igual; están en «Las diez mejoras del combate».

| | Agua | Humo |
|---|---|---|
| **Qué se ve** | Destellos de 3 a 7 píxeles que bajan con la corriente. En la nieve, brillos quietos sobre el hielo | Bocanadas que suben de la gran hoguera y del fuego de los campamentos. Si la hoguera se apaga, el humo es negro |
| **Cuándo** | Siempre | Siempre |
| **Cantidad** | Uno como mucho por cada trozo de 26 × 11 píxeles (15 × 7 en el vado) | 7 bocanadas en la hoguera y 3 por campamento: 19 como mucho |
| **Técnica** | `juego/agua.gdshader`, sobre el dibujo del suelo | `juego/vida_mapa.gd`, un solo nodo a 12 dibujos por segundo |
| **En una oleada masiva** | Igual | Igual |
| **Más barato** | Menos pasos por segundo | Solo la gran hoguera |

**Coste.** El agua, el humo y un pterosaurio decorativo ya retirado, contra apagarlos (`sin=agua,humo`), en la selva, con el cargador puesto y en la velocidad lenta. Mediana de 3 repeticiones alternadas:

| Fotograma medio | Sin ellos | Con ellos |
|---|---:|---:|
| Mapa vacío | 3,61 ms | 3,73 ms |
| 100 unidades | 10,86 ms | 10,83 ms |
| 500 unidades | 47,1 ms | 47,5 ms |

En la de 100 unidades se compara una sola repetición, porque en las otras dos el equipo cambió de velocidad.

### Coste de la identidad visual completa

Medido antes de juntarla con la economía de huesos y carne, las órdenes y la carrera de los dinosaurios.

Incluye los dinosaurios y edificios grandes, la interfaz, la pantalla panorámica y el decorado. Se compara la versión `a68a064` con la nueva, cada una con su vista más alejada:

| Fotograma medio | Antes | Después |
|---|---:|---:|
| Mapa vacío | 4,84 ms | 3,72 ms |
| 100 unidades | 11,8 ms | 10,8 ms |
| 500 unidades | 44,9 ms | 47,5 ms |
| Oleada 10 real | 11,2 ms | 9,8 ms |
| Oleada 10 real, 1 % más lento | 28,1 FPS | 25,6 FPS |
| Memoria de vídeo con 100 unidades | 518 MB | 637 MB |
| Memoria de vídeo en la oleada 10 | 737 MB | 1.038 MB |

Con 500 unidades cuesta más la pelea, no el dibujo: cada dinosaurio ocupa más sitio y tiene más vecinos que mirar. La memoria sube porque sus dibujos son mayores.

Mediana de 3 repeticiones en la velocidad lenta; con 100 unidades, solo una del «después», porque en las otras el equipo cambió de velocidad. La vista más alejada ya no es la misma: antes cabía más mapa, y eso explica parte de la mejora.

**Tirón al acabar la oleada 10.** Los dibujos nuevos de Sarka se cargaban de golpe y el juego se paraba entre 0,40 y 0,54 segundos. Ahora se cargan en segundo plano (`Figura.adelantar`) y el peor fotograma de ese momento se queda en unos 90 ms (2 repeticiones). Los raptores y los triceratops se cargan al abrir el mapa.

## El arreglo de los tirones

En `unidad.gd`, cada unidad espera un rato distinto tras quedarse sin rival, así que ya no buscan todas a la vez. Con 500 unidades, 3 repeticiones alternadas y en la velocidad lenta:

| | Antes | Después |
|---|---:|---:|
| FPS medios | 22,3 | 22,5 |
| 1 % más lento | 8,6 FPS | 14,1 FPS |

La prueba de multitudes sigue bien en sus diez casos.

**Pendiente de decidir:** buscar rival solo entre las cercanas. Es lo que más ayudaría con 500 unidades o más (estimación, sin medir), pero hay que comprobar que eligen al mismo rival.

## Cómo repetir las medidas

Con el cargador puesto, sin usar el ordenador y de una en una:

```
godot --path . --windowed --resolution 1440x810 --disable-vsync --fixed-fps 60 --audio-driver Dummy -s res://herramientas/prueba_rendimiento.gd -- casos=grande veces=3 fotogramas=180 salida=C:/ruta/medida.json
```

Los casos y las opciones están explicados al principio de `herramientas/prueba_rendimiento.gd`.

## Veneno del dilofosaurio (31 de diciembre de 2026)

Al atacar, el dilofosaurio despliega la gola y escupe veneno morado. La fila 7 de `proyectiles.png` tiene cuatro dibujos del chorro. Durante los 0,45 s de vuelo, `hilos_veneno` sigue la curva del proyectil y desprende seis hilos y cuatro gotas. Al llegar, `salpica_veneno` abre una salpicadura de cinco fotogramas, con seis hilos y ocho gotas que caen en 0,35 s como máximo. Los dibujos ocupan las casillas 118 a 126. Los impactos se agrupan a 16 unidades y mantienen los topes de la partida. Se prueba con «Dilo» en el panel de desarrollo. **Pendiente de medir.**
