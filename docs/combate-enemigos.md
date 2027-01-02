# Combate de los enemigos

Qué hace hoy el código de Unity. Solo hay velocirraptores contra guerreros de maza.
Las reglas a las que hay que llegar están en `valores-del-juego.md`.

## Cómo decide cada uno

| | Velocirraptor | Guerrero |
|---|---|---|
| Elige | Al guerrero que lo sujeta; si no, al más cercano a 20 m | Al raptor más cercano a 12 m |
| Persigue | En línea recta, a 11,2 m/s; a 2,5 si está sujeto | En línea recta, a 2,7 m/s |
| Sin rival | Sigue recto en su dirección inicial. Se para si no quedan guerreros | Vuelve a su puesto inicial |
| Se retira | Nunca | Nunca |

- **Atacar:** con los centros a 2,08 m (suma de radios + 0,17). Ya peleando, aguanta hasta 2,33 m.
- **El golpe:** cae a los 0,30 s, el ataque dura 0,60 s y se repite cada segundo. Siempre acierta si el rival sigue vivo, aunque se haya alejado.
- **Cambiar de rival:** lo repasa cada 0,15 s y solo cambia si otro está 0,5 m más cerca. El golpe ya empezado va al rival de antes.
- **Dejar de perseguir:** si en un repaso no queda nadie dentro de su distancia de búsqueda.
- **Sujetar:** un raptor a menos de 2,42 m de un guerrero libre queda sujeto a él, uno por guerrero. Se suelta a 3,25 m o si muere uno de los dos.
- **Si se tapan:** rodean al de delante. Tras unos 6 s sin hueco, esperan turno.

## Qué se puede ajustar

| Qué | Dónde |
|---|---|
| Vida, daño, pausa, velocidad, carrera, radio, distancia de búsqueda y aceleración | `Guerrero` y `Raptor`, en `unity/Assets/Codigo/Pelea/Pelea.cs` |
| Momento del golpe y duración | `AtaqueGolpe` y `AtaqueDura`, en `Pelea.cs`. Comunes a todos |
| Alcance, márgenes, ventaja, repaso y giro | Constantes `Junto`, `MargenPelea`, `MargenSujeta`, `MargenSuelta`, `Ventaja`, `Repaso` y `GiroPorSegundo`, en `Pelea.cs` |
| Rodeos, empujones y esperas | Números sueltos en `Andar`, `Querer`, `Medir` y `Esperar`, en `Pelea.cs` |
| Cuántos hay y cómo se colocan | `Tamanos` y `Empezar`, en `EscenaCombate.cs` |
| Ritmo de las animaciones y altura de la barra | `Montar`, en `unity/Assets/Editor/EscenaDeCombate.cs`. Después, menú **Primal Defense > Rehacer escena de combate** |

## Decisiones tomadas sin consultar

| Decisión | Motivo |
|---|---|
| Quien pierde a su rival espera hasta 0,15 s para buscar otro. En Godot buscaba al momento | Repartir el cálculo |
| Los raptores se paran si no quedan guerreros | No hay hoguera a la que ir |
| Filas de más de 5 en las peleas grandes | Que 300 raptores no formen una columna larguísima |
| Peleas de 10-15, 40-60 y 200-300, a 30 m | Ver la carga y medir con 100 y 500 |
| Para rodear no pasan del doble de su velocidad normal | Que no derrapen a 11 m/s alrededor de una pelea |
| El primer golpe puede retrasarse hasta 0,25 s, al azar | Que no peguen todos a la vez |
| El mordisco se ve 1,43 veces más rápido | Que coincida con el daño a los 0,30 s |

## Puntos débiles

**Predecible**

- Todos van al más cercano: nadie busca al herido, se reparte ni flanquea.
- Nadie huye, falla ni esquiva.
- Con los mismos números, el resultado apenas varía: en 4 pruebas de 10 contra 15 ganaron siempre los guerreros, con 7 a 9 vivos.

**Lineal**

- Van en línea recta y sin mapa: no conocen paredes ni caminos.
- Los raptores de detrás se amontonan o esperan parados.
- Al morir su rival, el raptor puede seguir corriendo recto hasta 0,15 s, y el guerrero empezar a volver a su puesto.
- El guerrero mide los 12 m desde donde está, no desde su puesto: una cadena de enemigos puede alejarlo mucho.
- Las unidades actúan en orden de creación y los guerreros van primero: en un empate pegan antes.

**Costoso**

- Con 500 unidades, unos 0,8 ms por paso, con picos de 2,7. No se ha probado con más.
- Lo caro es buscar sin nadie cerca (un raptor mira hasta 289 casillas) y el amontonamiento, donde cada uno mira a muchos vecinos.

## Antes de añadir otro enemigo

- `Andar` busca vecinos contando con que el raptor es el más ancho. Uno mayor se solaparía: hay que usar el radio máximo.
- El dibujo supone que todo lo que no es tribu muerde como un raptor.
- Faltan las preferencias por especie, la embestida, la hoguera, los muros y las alturas.
