# Efectos visuales: medidas y propuesta

Informe del 28 de diciembre de 2026. **Todavía no hay ningún efecto nuevo en el juego**: aquí están el análisis, las medidas de partida y la propuesta.

## En pocas palabras

- La oleada normal más grande del juego junta unas **100 unidades** y va fluida. Hay margen para efectos.
- Con 500 unidades el juego ya no llega a 60 imágenes por segundo, **sin ningún efecto**. Lo que pesa es el cálculo de la pelea, no la tarjeta gráfica.
- Los efectos se pueden hacer casi gratis si se dibujan todos juntos. Pero ningún sistema de efectos hará fluida una batalla de 2.000 unidades mientras la pelea cueste lo que cuesta.

## Normas

1. Cada tipo de efecto se propone con una ficha. No se hace hasta que se aprueba. El silencio no es un sí.
2. Los efectos no cambian la pelea: el daño, los disparos, las muertes y los tiempos son los mismos con ellos y sin ellos.
3. Después de cada efecto se mide contra una oleada grande, antes de proponer el siguiente.
4. Límites: como mucho un 5 % más de tiempo por fotograma y un 10 % peor en los peores momentos (1 % más lento), sin fugas de memoria.

## Cómo está hecho el juego

- Godot 4.8, GDScript, 2D, con el modo de dibujo «Compatibility». El modo actual es el RTS: la selva y el valle nevado.
- Cada unidad busca rival, anda y pega con su propio código (`unidad.gd` y `movimiento.gd`). Su dibujo y su sombra van aparte (`figura.gd`).
- **El daño ya no depende del dibujo.** Jabalinas, piedras y orbes son solo un dibujo que vuela: el daño se hace al soltarlos. La excepción es la flecha de la hoguera, que hace daño al llegar.
- Al morir, la unidad se cae y desaparece. No hay polvo, sangre ni manchas.
- Cada disparo crea un dibujo y lo borra al llegar. No se reutilizan.
- **Se puede aprovechar:** las sombras ya se pintan en una sola capa, y los sonidos ya tienen un máximo a la vez, que es la misma idea que hace falta para los efectos.

## Medidas de partida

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

### Cuidado al leerlas

- **El portátil cambia solo de velocidad.** En la lenta todo tarda casi el doble: 100 unidades, 88 FPS; 250, 45; 500, 22; 1.000, 10; 2.000, 4; la oleada real, unos 100. No se ha averiguado la causa. Por eso la herramienta apunta el «ritmo» del ordenador (6 es rápido, 12-16 es lento). El antes y el después se miden seguidos, alternando y con el mismo ritmo.
- **Cada fotograma calcula un solo paso de pelea.** En una partida, cuando el juego no llega a 60, tiene que calcular varios y va aún peor. A tiempo real y en la velocidad lenta, 500 unidades se quedaron en **5,6 FPS**.
- Las batallas de prueba son peores que las reales: todas pelean desde el principio y nadie muere. Salvo la oleada real, cada caso son 90 o 180 fotogramas, así que el 0,1 % más lento no dice nada.
- **No se ha podido medir:** cuánta memoria se pide en cada momento. Las pausas del recolector de basura no existen aquí, porque GDScript no tiene. Tampoco hay aún partículas, reservas ni efectos descartados que contar.

### Lo que frena el juego hoy

1. **Buscar rival.** Cada unidad mira a todas las del otro bando: con el doble de unidades cuesta casi cuatro veces más. Con 2.000 es cerca de la mitad del fotograma.
2. **Tirones.** Todas buscan rival en el mismo fotograma, uno de cada nueve. El código intenta repartirlas al azar, pero el reparto se pierde en la primera búsqueda. Con 500 unidades, ese fotograma dedica 84 ms a la pelea y los demás, unos 15 (en la velocidad lenta). Repartiéndolas, sin cambiar nada más, el 1 % más lento pasó de unos 12 a unos 23 FPS (en la rápida). La media no cambia.
3. **Moverse entre las demás.** Es el resto del coste de la pelea.
4. **Dibujos y sombras.** Con 500 unidades son unos 6 ms del fotograma. La gráfica va sobrada.

## Propuesta

### Sistema de efectos

Un gestor único, `juego/efectos.gd`. Las unidades solo avisan de lo que pasa («golpe aquí, hacia allá»), y si el gestor no está o no puede, no ocurre nada más.

- **Un solo dibujo para todos.** Todas las partículas van en dos capas, suelo y aire, con una sola imagen compartida: unas 2 llamadas de dibujo en total. Se usa `MultiMeshInstance2D`.
- **La gráfica las mueve.** El código solo apunta dónde y cuándo nace cada una. No se recorren una a una en cada fotograma.
- **Reservas fijas.** El sitio se aparta al cargar el mapa y se reutiliza en círculo. Nunca crece.
- **Topes para empezar:** 1.000 partículas, 100 impactos, 75 muertes, 150 manchas, 100 estelas y 0 luces. También hay un máximo por fotograma.
- **Si no cabe todo,** se descarta lo menos importante: primero estelas y ambiente; luego sangre, polvo y chispas; después muertes. Lo que el jugador necesita ver no se quita.
- **Muertes juntas:** las que caen en la misma zona y el mismo instante comparten un efecto mayor.
- **Fuera de la cámara** no se crea nada.
- **Calidad automática:** Ultra, Alto, Medio, Bajo y Emergencia. Baja rápido si el juego va lento y sube despacio, para no ir y venir. En Ajustes se podrá fijar el máximo y quitar la sangre.
- **Panel de desarrollo:** cuántas partículas hay, cuántas se han descartado y qué calidad está puesta.

No conviene un sistema de partículas de Godot por unidad: serían cientos de nodos y de dibujos aparte.

### Arreglos de la pelea, aparte de los efectos

| Arreglo | Qué se nota | Riesgo |
|---|---|---|
| Repartir la búsqueda de rival | Menos tirones en batallas grandes. **Medido** | Muy bajo |
| Buscar solo entre las cercanas, con la rejilla que ya usa el movimiento | Mucho menos coste con 500 o más. **Estimación, sin medir** | Medio: hay que comprobar que eligen el mismo rival |

### Orden

1. Aprobar esta propuesta.
2. Hacer el gestor sin ningún efecto y medir que no cuesta nada.
3. Primer efecto aprobado, medirlo y enseñarlo. Y así, de uno en uno.

## Cómo repetir las medidas

Con el cargador puesto, sin usar el ordenador y de una en una:

```
godot --path . --windowed --resolution 1440x810 --disable-vsync --fixed-fps 60 --audio-driver Dummy -s res://herramientas/prueba_rendimiento.gd -- casos=grande veces=3 fotogramas=180 salida=C:/ruta/medida.json
```

Los casos y las opciones están explicados al principio de `herramientas/prueba_rendimiento.gd`.
