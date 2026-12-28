# Notas sobre los ejemplos

Imágenes de referencia para decidir el aspecto del juego. Escribe debajo de cada carpeta el nombre de la imagen y qué te gusta (o no) de ella.

**Ojo:** el proyecto es público. Guarda aquí solo imágenes propias o con licencia libre; de las demás, pon el enlace en estas notas.

## 01_objetivo (2-3 imágenes): "queremos que se vea así"

Las imágenes son de otros juegos y no se suben: están solo en el ordenador de quien las puso. Son de *Warcraft III: Reforged* (dos distintas y una repetida), del *Warcraft III* original y de *StarCraft: Remastered*. Lo que tienen en común:

- Se ven **en diagonal**, no desde arriba: se distinguen paredes, tejados, troncos y cuerpos enteros.
- El suelo es tranquilo y lo importante destaca encima. Cada bando tiene un color fuerte (azul o rojo) en capas y tejados.
- Los edificios son mucho más grandes que las tropas, y cada uno tiene una silueta distinta.
- Hay sombras largas, todas hacia el mismo lado, y desniveles: laderas, rocas y barrancos.
- El poblado orco de *Reforged* es lo más cercano a nuestro tema: pieles, colmillos, troncos atados y estandartes.

## 02_terreno (3-4): suelo, caminos, desniveles, vegetación

Referencia: los mapas del primer *StarCraft* (las capturas no se guardan aquí porque tienen derechos). Nos gusta la tierra oscura, las mesetas con paredes de roca, el musgo a manchas, los árboles retorcidos y los huesos. El mapa de la selva ya sigue ese estilo, dibujado desde cero.

## 03_unidades (3-4): a distancia de juego y de cerca

[Ptero-Bot de MEKAI GAMES](03_unidades/PteroBot_FREE/README.md) — Vuelo isométrico en ocho direcciones y sombra sobre el terreno. La ficha incluye el enlace a la muestra gratuita.

## 04_edificios (2-3): torres y base

- `factory v.2/`: edificios industriales en píxel art, vistos en diagonal. Sirven por el volumen, la luz y los hornos que se encienden y se apagan. El tema industrial no nos vale. **Falta saber de qué página salió y qué licencia tiene.**

## 05_actual (2-3): capturas de nuestro juego ahora

- `1_vista_general_oleada.png`: la selva en la oleada 7, tal como se ve al jugar.
- `2_combate_de_cerca.png`: guerreros contra raptores, con zoom.
- `3_poblado_de_cerca.png`: la gran hoguera y los cinco campamentos, con zoom.

## 06_evitar (1-2): lo que NO queremos

Tampoco se suben. Nadie ha escrito qué es lo que no gusta de ellas, así que esto es una suposición que hay que confirmar:

- Suelo verde liso y vacío, sin relieve ni detalles.
- Caminos rectos, como hechos con baldosas.
- Muchas copias idénticas colocadas en filas.
- Muñecos cabezones y colores planos, con aire de broma.

---

# Cómo mejorar el aspecto del juego

Propuestas sacadas de comparar `05_actual` con `01_objetivo` y `06_evitar`. La vista en diagonal ya está decidida; lo demás son propuestas.

## Lo que ya funciona y conviene conservar

- Los senderos y el río curvos, y los bosques con manchas de distintos verdes. Ya estamos lejos de `06_evitar`.
- El panel de abajo, con madera, retrato e iconos. Se parece al de *StarCraft* y tiene personalidad propia.
- La gran hoguera: es lo que más llama la atención del poblado, como debe ser.

## Decidido: vista en diagonal

El equipo ha elegido pasar a la vista en diagonal. La nueva identidad visual está en `Spec.md`.

Hay que redibujar mapas, edificios, tropas, héroes y dinosaurios. Ahora un solo dibujo gira hacia cualquier lado; en diagonal, cada animación se dibuja en varias direcciones. El orden propuesto es:

1. **Imagen de prueba**, fuera del juego: un campamento, un guerrero, un raptor y unos árboles. Sirve para elegir ángulo, tamaños y colores.
2. **Un nivel de prueba** con la selva, la hoguera, un campamento, guerreros y raptores, ya jugable.
3. **El resto de la selva:** los demás campamentos, tropas, héroes y el triceratops.
4. **La nieve y el volcán.**

Hasta que la selva esté completa, el juego de todos sigue con los dibujos actuales, para no mezclar los dos ángulos. Las mejoras de abajo se aplican al hacer los dibujos nuevos.

## Mejoras, por orden

### 1. Que las tropas se distingan del suelo (pequeña)

- **Problema:** los guerreros visten cuero casi del mismo marrón que los senderos y el claro. De lejos se pierden.
- **Propuesta:** un color de bando, como el azul de *Warcraft*. Puede ser pintura de guerra o pieles teñidas de azul o blanco hueso, igual en todas las tropas. El rojo se reserva para los dinosaurios. También se puede aclarar y apagar un poco la tierra.
- **Dónde:** `disenos/unidades/generar_unidades.js` y `disenos/mapas/generar_mapa.js`.

### 2. Que los raptores parezcan una manada (pequeña)

- **Problema:** van en fila y pegados, y de lejos parecen un ciempiés rojo.
- **Propuesta:** que ocupen el ancho del sendero, con más separación, y que varíen un poco en tamaño y tono.
- **Dónde:** `juego/prueba.gd` y `juego/unidad.gd`. Cambia cómo llegan al combate, así que hay que probar si la dificultad sigue igual.

### 3. Sombras más largas (pequeña)

- **Problema:** la sombra de las tropas se separa solo 2 o 3 píxeles, y todo parece pegado al suelo.
- **Propuesta:** sombras más largas hacia abajo a la derecha, iguales en tropas, árboles, rocas y edificios. Cuanto más alto es algo, más larga. Para el futuro pterosaurio, la sombra separada del cuerpo, como en el Ptero-Bot.
- **Dónde:** `juego/unidad.gd` y los tres programas `generar_*.js` de mapas, edificios y unidades.

### 4. Golpes que se noten (mediana)

- **Problema:** en la pelea todo se amontona y cuesta ver quién pega a quién. Los caídos desaparecen sin dejar rastro.
- **Propuesta:** polvo al correr y al chocar, un destello en cada golpe, y huellas o huesos que se borren poco a poco. Con 50 o 60 dinosaurios tienen que ser efectos cortos y pequeños.
- **Dónde:** `juego/unidad.gd`.

### 5. Un poblado con más presencia (mediana)

- **Problema:** los campamentos son pequeños al lado de la hoguera y el claro se ve vacío. Además, la barra de vida de la hoguera tapa el campamento de lanceros.
- **Propuesta:** campamentos algo más grandes, con colmillos, estandartes y un color propio, el mismo de su icono. Que cambien al subir de nivel. En el claro: pieles secándose, leña, huesos y caminos pisados. Mover la barra de la hoguera.
- **Dónde:** `disenos/edificios/generar_edificios.js`, `juego/edificio.gd` y `juego/prueba.gd`. Si crecen, hay que revisar los sitios reservados.

### 6. Terreno con relieve (mediana)

- **Problema:** el mapa parece un tapiz plano y los árboles, todos parecidos, compiten con las tropas.
- **Propuesta:** barrancos y rocas grandes con su sombra, algunos árboles gigantes y helechos, orillas con piedras y juncos. A cambio, menos arbustos sueltos en las praderas y hierba más tranquila cerca de los senderos.
- **Dónde:** `disenos/mapas/generar_mapa.js`. Los barrancos serían solo decoración, salvo que se decida otra cosa.

### 7. Ambiente y movimiento (mediana)

- **Problema:** el mapa es una imagen quieta.
- **Propuesta:** brillo en el agua y la lava, sombras de nubes, humo en los campamentos y luz cálida alrededor de la hoguera. En la nieve, copos; en el volcán, ceniza. La luz de la hoguera serviría luego para las rondas de noche.
- **Dónde:** `juego/prueba.gd` y un archivo nuevo de efectos.

### 8. Píxeles más limpios (mediana)

- **Problema:** las tropas se dibujan a un tamaño y el juego las encoge al 70 o 75 %. Además, al girar gira también su luz. Por eso los píxeles salen desiguales y la luz no siempre viene del mismo lado.
- **Propuesta:** dibujarlas ya a su tamaño final y preparar 8 o 16 direcciones con la luz fija. Va incluido en el paso a la vista en diagonal.
- **Dónde:** `disenos/unidades/generar_unidades.js` y `juego/unidad.gd`.

## Preguntas para el equipo

1. ¿Qué color identifica a la tribu?
2. ¿Qué es exactamente lo que no os gusta de cada imagen de `06_evitar`? Dos son píxel art: ¿el problema es ese estilo o cómo está hecho?
