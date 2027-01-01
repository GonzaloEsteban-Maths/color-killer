# Guerrero de maza 1: ficha de rasgos

**Estado: fase 0 aprobada el 1 de enero de 2027. Fase 1 (modelo) hecha; la persona la vio y pidió seguir. Fase 2 (esqueleto) aprobada, con el codo izquierdo nuevo. Fase 3 (cámara): 45°, ya medida en la guía. Fase 4 (animación) hecha, revisada y pendiente de que una persona la apruebe; la postura de los brazos al andar y en reposo ya está aprobada.** El proceso está en `skills/migrar-unidad-3d-unity/SKILL.md`.

## Rasgos intocables

1. **Maza enorme.** Casi tan larga como alto es él. Mango fino que engorda, atadura de hueso y piedras grises encajadas en la cabeza. Siempre en la mano derecha y, en reposo, apoyada en el hombro.
2. **Manto azul.** Cubre los dos hombros y cae por la espalda en flecos desiguales. Visto por detrás es lo que más se ve, y dice que es de la tribu.
3. **Melena con moño.** Moño en punta atravesado por un hueso, melena de mechones y barba oscura.
4. **Cuerpo ancho y encorvado.** Hombros, brazos y manos grandes, cabeza pequeña y hundida entre los hombros, piernas cortas.
5. **Franjas de color en brazos y piernas.** Brazalete azul y muñequera de cuero en cada antebrazo, y espinilleras de hueso claro.

## Se conserva, pero se puede mejorar

Collar de colmillos, pintura azul bajo los ojos, hebilla de hueso y taparrabos de cuero con flecos.

## No puede llevar

Casco, hombreras de hueso, plumas, capa larga ni púas en la maza: son de los niveles 2 y 3.

## Vistas

`vista_reposo.png`, `vista_golpe.png`, `vista_caida.png` y `vista_paso.png` (al caminar). En cada una, el modelo en grande y debajo el sprite del juego. Las dos primeras filas son sur, suroeste, oeste y noroeste; las dos últimas, norte, noreste, este y sureste. El retrato es la primera fila de `disenos/interfaz/retratos_tropas.png`.

## Punto de partida, medido

| Qué | Valor |
|---|---|
| Caras | 10.540 |
| Materiales | 8 |
| Huesos | 16, todos sueltos |
| Poses medidas | 216 (27 en 8 direcciones) |
| Silueta del modelo original frente al juego | 100 % en todas |

**Aviso sobre los límites de silueta.** El guerrero 2, medido contra los sprites del 1 en el ataque, da un 88 % en su peor pose y un 92 % de media, aunque lleva hombreras, plumas y púas. Un parecido así no basta para decir que es el mismo personaje: por debajo del 95 % hay que mirar siempre la lámina y esta ficha.

## Fase 1: modelo

Lo crea `refinar_guerrero.py` en `guerrero_maza_1_3d.blend`. El `.blend` original no cambia. Conserva el esqueleto y las animaciones antiguas.

| Malla | Triángulos | Para qué | Silueta, peor pose | Silueta, media de cada animación |
|---|---|---|---|---|
| `guerrero_alto` | unos 310.000 | Hornear los mapas en la fase 5 | 92,0 % | 93,4 a 94,4 % |
| `guerrero_lod0` | 12.000 | De cerca | 91,7 % | 93,5 a 94,5 % |
| `guerrero_lod1` | 5.300 | Distancia media | 91,4 % | 93,3 a 94,3 % |
| `guerrero_lod2` | 2.600 | Lejos | 90,8 % | 93,1 a 94,1 % |

Están entre el 88 % y el 95 %: pasan solo si una persona aprueba el cambio. Las láminas con la diferencia y las vistas de cerca están en `guerrero_maza_1_3d/`. Las láminas `vista_*` son de `guerrero_lod0`.

Las versiones 1 y 2 no se sacan reduciendo todo a la vez, porque así desaparecían las piedras: cada parte tiene su límite y los adornos finos se cambian por otros simples. La silueta no lo detectaba, así que hay que mirar siempre su `cerca_*.png`.

**Cambios a propósito:** cabeza un 5 % mayor, manos con dedos, cejas, ojos y orejas, moño y su hueso más altos, piedras talladas, ataduras de cuero y espinilleras de láminas.

**Revisión.** Un segundo agente lo devolvió la primera vez (melena como un casco, flecos fundidos y piel bajo el cinturón) y lo aprobó la segunda. Defectos leves que dejó apuntados: mitad alta del manto algo lisa, motas azules en el costado bajo el brazo (lod0 y lod1), un punto de piel en el taparrabos por detrás y codo derecho algo corto.

**Queda para otras fases:** siguen siendo 8 materiales hasta la fase 5.

## Fase 2: esqueleto

Lo crea `esqueleto_humano.py` en `guerrero_maza_1_esq.blend`, con las mismas mallas. Está pensado para todas las tropas humanas, pero solo se ha probado con esta: el arco, el cristal y el escudo tienen huesos propios que aún no están, y el programa se para y lo avisa.

| Qué | Antes | Ahora |
|---|---|---|
| Huesos | 16 sueltos | 25 encadenados, desde `raiz` |
| Separación de las articulaciones entre dos poses | hasta 36,5 cm | ninguna: los huesos solo giran |
| Huesos por punto de la malla | 1 a 4 | 4 como mucho, el límite habitual en Unity |

- Las 27 poses antiguas están pasadas. El tronco, la cabeza, las piernas y la maza caen en el mismo sitio que antes.
- **Cambian a propósito los brazos:** las manos siguen al mango, y en los fotogramas 1 a 4 del ataque el codo izquierdo va hacia delante; antes se metía en la espalda.
- `codo_*` y `rodilla_*` giran la mitad que su articulación, para que no se encoja al doblar.
- `hombro_*`, `columna` y `cuello` dan margen para las poses nuevas de la fase 4.

| Malla | Silueta, peor pose | Silueta, media de cada animación |
|---|---|---|
| `guerrero_lod0` | 90,6 % (atacar, noreste, 1) | 93,7 a 94,6 % |
| `guerrero_lod1` | 90,2 % (atacar, noreste, 1) | 93,5 a 94,5 % |
| `guerrero_lod2` | 89,8 % (atacar, noreste, 1) | 93,3 a 94,5 % |

`guerrero_alto` da 90,8 % en su peor pose y 93,5 a 94,4 % de media. Un segundo agente aprobó la fase.

La peor pose del ataque baja un poco respecto a la fase 1 por el cambio del codo izquierdo.

Entre poses, la mano izquierda se soltaba del mango y se metía en la cara. Está arreglado en la fase 4.

## Fase 4: animación

La crea `animar_humano.py` en `guerrero_maza_1_anim.blend`. El vídeo está en `guerrero_maza_1_anim/animaciones.mp4`: andar, atacar y morir, a su velocidad y luego cuatro veces más lento.

| Animación | Dura | Poses antes | Poses ahora |
|---|---|---|---|
| reposo | 1,00 s | 4 | 13 |
| caminar | 0,80 s | 8 | 49 |
| atacar (pega a los 0,30 s) | 0,60 s | 6 | 37 |
| dano | 0,30 s | 3 | 19 |
| morir | 1,20 s | 6 | 73 |

Duran lo mismo que en el juego y el golpe llega en el mismo instante. Cada animación lleva apuntado su `paso`; el ataque, su `impacto`; y andar, sus `metros_por_ciclo` (1,52).

- La maza y los pies siguen su recorrido, y los brazos y las piernas se calculan en cada paso. La palma no se separa del mango mientras agarra y los pies apoyados no resbalan (menos de 1 mm por paso).
- **Brazos nuevos al andar y en reposo, aprobados por la persona.** En el sprite, el codo izquierdo se doblaba hacia atrás y el derecho se plegaba 156° y en horizontal. Ahora el izquierdo se balancea desde el hombro y dobla solo hacia delante, y el derecho lleva la maza apoyada en el hombro con el codo hacia abajo. Por eso se parecen menos al sprite: es la excepción de la fase 6 de la guía. Después de aprobarla, la maza se movió unos 5 cm y se empinó 8°, porque se hundía 11 cm en el manto.
- Los codos no pasan de 142° (al recibir daño; antes, 147°). La muñeca dobla 53° como mucho y se tuerce 83°.
- **Cambios a propósito:** al andar, el pie pisa de talón y despega de punta, porque antes la punta se hundía 6 cm en el suelo; en el ataque los pies están clavados, la maza rebota un poco tras el golpe y acaba volviendo hacia el hombro. Al levantarla, la cabeza se echa atrás 30° mirando la maza, para dejar sitio al antebrazo, que antes cruzaba la cara. El codo izquierdo busca solo el recorrido que menos fuerza la muñeca y menos entra en la cara y la barriga. La mano izquierda da la vuelta al mango poco a poco; antes lo hacía de golpe, justo antes del impacto.
- **Lo que aún se toca**, medido en `guerrero_lod0` con la malla de verdad (`cortes.py`): el brazo izquierdo entra 1,3 cm en la cara en dos momentos del ataque y 3,6 cm en la barriga tras el golpe (antes, 2,5 y 9,9), y la maza descansa hasta 2,1 cm dentro del manto y unos 3,4 cm dentro del hombro derecho. En el pelo, el brazo izquierdo entra hasta 3,3 cm; `cortes.py` no lo mide. `guerrero_alto`, que solo sirve para hornear, se pasa un poco de los topes: 1,9 cm en la cara y 3,3 cm en el manto.
- **Al morir queda hundido hasta 8,6 cm en el suelo** (antes, 11,8), y el pie derecho empieza ya 6 cm por debajo. Sacarlo del todo bajaba la silueta al 74 %.
- El ataque no empieza ni acaba en la postura de reposo: Unity tendrá que mezclar una con otra.
- **Revisión.** Un segundo agente lo devolvió la primera vez: la mano izquierda se separaba 7,5 cm del mango al bajar, la muñeca derecha se plegaba 136° al final y el antebrazo cruzaba la cara. El programa no lo veía; ahora lo mide y se para si pasa. La segunda vez lo devolvió por el antebrazo en la cara, el tirón del puño izquierdo, la maza dentro del cuerpo y esta ficha sin actualizar. La tercera la aprobó en lo técnico.

Silueta, peor pose de cada animación:

| Malla | Andar (excepción) | Reposo (excepción) | Atacar | Daño | Morir |
|---|---|---|---|---|---|
| `guerrero_alto` | 62,4 % | 66,5 % | 88,7 % | 88,1 % | 88,8 % |
| `guerrero_lod0` | 62,7 % | 66,3 % | 89,0 % | 88,5 % | 89,3 % |
| `guerrero_lod1` | 62,8 % | 65,7 % | 88,9 % | 88,4 % | 89,3 % |
| `guerrero_lod2` | 62,4 % | 65,9 % | 88,2 % | 88,4 % | 89,2 % |

De media: andar 74 %, reposo 78 %, atacar 92 %, daño 91 % y morir 93 %. Atacar, daño y morir están entre el 88 % y el 95 %: pasan solo si una persona los aprueba.

## Cómo repetirlo

Desde `disenos/migracion/`. Las dos primeras se pueden lanzar a la vez y tardan alrededor de un minuto. No lances más de tres a la vez, porque con cinco falló la tarjeta gráfica:

```
blender --background --factory-startup --python vistas.py -- guerrero_maza_1 --solo-control
blender --background --factory-startup --python vistas.py -- guerrero_maza_1 --solo-vistas
blender --background --factory-startup --python vistas.py -- guerrero_maza_1 --modelo guerrero_maza_1/guerrero_maza_1_3d.blend --malla guerrero_lod0 --solo atacar
blender --background --factory-startup --python refinar_guerrero.py
blender --background --factory-startup --python esqueleto_humano.py -- guerrero_maza_1
blender --background --factory-startup --python animar_humano.py -- guerrero_maza_1
blender --background --factory-startup --python vistas.py -- guerrero_maza_1 --modelo guerrero_maza_1/guerrero_maza_1_anim.blend --malla guerrero_lod0 --video
blender --background --factory-startup --python cortes.py -- guerrero_maza_1/guerrero_maza_1_anim.blend
```
