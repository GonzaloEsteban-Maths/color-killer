# Spec: tower defense del Paleolítico

Qué juego queremos hacer. Es un borrador vivo: lo de "Decidido" lo ha elegido el equipo. Lo de "Pendiente" no se debe dar por hecho: hay que preguntarlo.

## La idea en una frase

Construyes y defiendes un poblado del Paleolítico, en un mapa abierto, contra animales prehistóricos que se comportan cada uno a su manera.

## Decidido

### General

- Juego de ordenador en 2D, hecho con Godot 4.8 (versión normal, sin C#).
- Píxel art, visto completamente desde arriba.
- Sin fecha límite: se avanza por versiones pequeñas que se puedan jugar.

### Cómo es una partida

1. El jugador construye y se prepara sin prisa.
2. Pulsa un botón y empieza el ataque.
3. Mientras la oleada está activa, el jugador solo puede observar cómo sus defensas, tropas y héroes luchan automáticamente contra los enemigos. Hasta que termine la oleada, no puede construir, comprar mejoras, desplegar o mover tropas ni intervenir de ninguna otra forma.
4. Al cazar animales se consiguen recursos para construir más.
5. Cada varias rondas, las estrellas ofrecen bendiciones y el jugador elige una.

- **Derrota:** se pierde si cae el edificio central, la gran hoguera. Los demás edificios se pueden perder y reconstruir.
- **Niveles:** el juego completo tiene varios niveles, con mapas distintos que se van desbloqueando.

### Mapa y poblado

- Los enemigos llegan desde la esquina superior derecha por tres senderos curvos. Cada sendero cruza el río por un vado distinto y conduce a la hoguera de la esquina inferior izquierda.
- El mapa se ve entero en la pantalla, porque puede haber ataques de 50 o 60 dinosaurios a la vez. El jugador puede acercar la cámara para ver los detalles.
- El edificio central es una gran hoguera. Se va apagando según pierde vida: fuerte, débil y apagada. La animación está en `disenos/edificios/central_hoguera_fuego.png`.
- El poblado tiene una única zona de construcción en el claro de la hoguera. Cada tipo de campamento tiene un sitio marcado y reservado. Si cae, se puede reconstruir en ese mismo sitio.
- Cada edificio tiene su propia mecánica y da alguna ventaja. También hay que protegerlo.

### Construcción y despliegue de tropas

1. El jugador selecciona un campamento disponible y pulsa su sitio marcado en el claro de la hoguera.
2. El campamento se paga y se construye en ese momento. Puede quedarse vacío, incluso al iniciar una oleada.
3. Durante la preparación, al pulsar el edificio se abre un menú con su nivel, los escuadrones desplegados, la capacidad y el coste de la siguiente mejora. Cada escuadrón se despliega o mueve por separado.

Un campamento de nivel 1 admite un escuadrón. Cada escuadrón de guerreros con maza tiene cinco integrantes.

En la prueba, el nivel 2 cuesta 120 monedas y permite dos escuadrones. El nivel 3 cuesta 180 monedas y permite tres. El despliegue está incluido. Estos precios y capacidades superiores son provisionales.

### Experiencia de las tropas

- Las tropas ganan experiencia luchando.
- Hay tres rangos: novato, veterano y leyenda. Cada rango cambia el aspecto de la tropa.
- Es independiente de las mejoras que se compran para el campamento.

Los bocetos del guerrero con maza y del jinete de mamut están en `disenos/unidades/lamina_experiencia.png`.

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

## Propuesta de tropas, enemigos y niveles

Queda por decidir si la primera versión pasa de tres defensas y tres animales a los cinco tipos de cada grupo que se describen aquí.

### Campamentos y tropas

Cada campamento ocupa 3 × 3 casillas y permite desplegar escuadrones de un solo tipo de tropa. Los cinco tipos de campamento están disponibles para comprar desde el principio. Cada unidad caída reaparece a los 10 segundos. La tabla indica las unidades por escuadrón.

| Tropa | Coste | Unidades | Vida por unidad | Ataque | Papel |
|---|---:|---:|---:|---|---|
| Guerreros con maza | 100 | 5 | 120 | 15 por segundo, cuerpo a cuerpo | Cada guerrero bloquea a 1 enemigo |
| Lanceros | 120 | 3 | 60 | 20 cada 1,5 s, alcance 5 | Atacan a distancia y alcanzan a los voladores |
| Lanzapiedras | 150 | 2 | 70 | 35 cada 3 s, alcance 8, área de radio 1 | Atacan a grupos |
| Hechiceros | 180 | 2 | 50 | 15 cada 2 s, alcance 5, área de radio 1,5 | Ralentizan un 30 % y alcanzan a los voladores |
| Jinetes de mamut | 250 | 1 | 600 | 40 cada 2 s, cuerpo a cuerpo | Cada jinete bloquea hasta 3 enemigos |

### Mejoras

Se compran por campamento. Cada mejora tiene 3 niveles. El primero cuesta 60, el segundo 120 y el tercero 180.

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
| Anquilosaurio | 250 | 1 | 12 | 14 | Las lanzas le hacen la mitad de daño |
| Triceratops | 400 | 1,2 | 25 | 20 | Embiste y hace el doble de daño en el primer golpe |

### Oleadas

Las composiciones se repiten en los tres niveles. La vida de los dinosaurios se multiplica por 1 en el nivel 1, por 1,4 en el nivel 2 y por 1,9 en el nivel 3.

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

La **Matriarca raptor** es la jefa del nivel. Tiene 2.000 de vida y llama a 3 velocirraptores cada 10 segundos.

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

- [ ] Qué 3 animales salen y qué hace cada uno.
- [ ] Qué 3 defensas hay y en qué se diferencian.
- [ ] Quién es el primer héroe y qué mejora al subir de nivel.
- [ ] Cómo ganan experiencia las tropas, cuánta necesitan para subir de rango y qué mejora en cada uno.
- [ ] Si la experiencia es de cada unidad o de todo el grupo, y si se pierde al caer.
- [ ] Qué recursos hay: uno solo o varios, como carne, pieles y huesos.
- [ ] Qué bendiciones hay y cada cuántas rondas aparecen.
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
