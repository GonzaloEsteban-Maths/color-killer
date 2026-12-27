# Spec: tower defense del Paleolítico

Qué juego queremos hacer. Es un borrador vivo: lo de "Decidido" lo ha elegido el equipo. Lo de "Pendiente" no se debe dar por hecho: hay que preguntarlo.

## La idea en una frase

Construyes y defiendes un poblado del Paleolítico, en un mapa abierto, contra animales prehistóricos que se comportan cada uno a su manera.

## Decidido

### General

- Juego de ordenador en 2D, hecho con Godot.
- Píxel art, visto completamente desde arriba.
- Sin fecha límite: se avanza por versiones pequeñas que se puedan jugar.

### Cómo es una partida

1. El jugador construye y se prepara sin prisa.
2. Pulsa un botón y empieza el ataque.
3. Los animales atacan, y las defensas y los héroes luchan solos.
4. Al cazar animales se consiguen recursos para construir más.
5. Cada varias rondas, las estrellas ofrecen bendiciones y el jugador elige una.

- **Derrota:** se pierde si cae el edificio central. Los demás edificios se pueden perder y reconstruir.
- **Niveles:** el juego completo tiene varios niveles, con mapas distintos que se van desbloqueando.

### Mapa y poblado

- Campo abierto, sin camino fijo: lo que se construye influye en el recorrido de los animales.
- El poblado crece colocando edificios en el mapa.
- Cada edificio tiene su propia mecánica y da alguna ventaja. También hay que protegerlo.

### Enemigos

- Son animales prehistóricos, cada uno con una mecánica diferente.
- Lo que hacen al encontrarse con una defensa depende del animal: rodearla, romperla, pasar por encima...

### Héroes

- Se colocan en el mapa y luchan solos, como una defensa única y potente.
- Ganan experiencia y suben de nivel.

### Bendiciones de las estrellas

- Aparecen cada varias rondas: se ofrecen tres mejoras y se elige una.
- Duran solo esa partida.

### Rondas de noche

- Algunas rondas especiales ocurren de noche, con ventajas e inconvenientes propios.

## Primera versión

Sirve para comprobar si el juego divierte. Incluye:

- 1 mapa y 10 rondas, que empiezan con un botón
- El edificio central
- 3 defensas
- 3 animales
- 1 héroe que sube de nivel
- Algunas bendiciones

Se deja para después: varios niveles.

**Estará lista cuando** se pueda jugar una partida entera, de la ronda 1 a la 10, y ganar o perder sin errores.

## Pendiente

### Hace falta para la primera versión

- [ ] Versión de Godot. Propuesta: 4.8. Todos deben usar la misma.
- [ ] Qué 3 animales salen y qué hace cada uno.
- [ ] Qué 3 defensas hay y en qué se diferencian.
- [ ] Cuál es el edificio central.
- [ ] Quién es el primer héroe y qué mejora al subir de nivel.
- [ ] Qué recursos hay: uno solo o varios, como carne, pieles y huesos.
- [ ] Qué bendiciones hay y cada cuántas rondas aparecen.
- [ ] Si se puede construir durante el ataque.
- [ ] Si se puede encerrar del todo el poblado con defensas.
- [ ] Si la primera versión incluye otros edificios además del central.
- [ ] Si la primera versión incluye alguna ronda de noche.

### Puede esperar

- [ ] Nombre del juego.
- [ ] Ventajas e inconvenientes de la noche.
- [ ] Cuántos niveles hay y en qué se diferencian.
- [ ] Si hay jefes.
- [ ] Si algo se conserva de una partida a otra.
- [ ] Música y sonidos.
- [ ] Quién hace qué en el equipo.
