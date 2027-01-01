# Valores y comportamientos del juego

Lo que hacía la versión de Godot y que no está, o no con este detalle, en `Spec.md`. Sacado de su código el 1 de enero de 2027. Sirve para que la versión de Unity se juegue igual.

- **Si algo no cuadra con `Spec.md`, pregunta.** No elijas por tu cuenta: ver «Diferencias sin resolver».
- El código original está en `referencia_godot/juego/`. Entre paréntesis, el archivo donde mirar.

## Medidas y tiempo

- **12 unidades de Godot = 1 casilla = 1 metro.** Las distancias de este documento están en unidades, salvo que diga casillas. Para pasarlas a metros, divide entre 12.
- La pelea va a ritmo fijo, a 60 pasos por segundo, aparte del dibujo.
- La velocidad de las fichas son casillas por segundo.
- El daño sale en el cuarto dibujo del ataque: **0,30 s** después de empezar. El ataque dura 0,60 s, y la `pausa` se cuenta desde que empieza.
- **Los disparos de las tropas hacen el daño al soltarse.** El proyectil es solo dibujo, vuela a 350 por segundo (el veneno tarda siempre 0,45 s) y la barra de vida baja cuando llega.
- **La flecha de la hoguera y de las torretas es al revés:** vuela a 300 por segundo y hace el daño al llegar.

## Tropas y enemigos (`unidad.gd`, `nivel_oblicuo.gd`)

Vida, daño y pausa coinciden con `Spec.md`. Aquí, lo que falta allí:

| Unidad | Velocidad | Radio al chocar | Alto hasta la barra de vida |
|---|---:|---:|---:|
| Guerrero | 2,0 | 9 | 22 |
| Lancero | 2,0 | 9 | 22 |
| Arquero | 2,0 | 9 | 22 |
| Hechicero | 2,0 | 9 | 24 |
| Jinete de mamut | 1,5 | 22 | 38 |
| Guardián de Hueso | 1,4 | 10 | 24 |
| Jinete de raptor | 5,0 | 14 | 36 |
| Velocirraptor | 2,5 | 14 | 24 |
| Triceratops | 1,2 | 30 | 46 |
| Pterodáctilo | 2,8 | 14 | 26 |
| Gallimimus | 4,5 | 14 | 34 |
| Anquilosaurio | 1,0 | 32 | 32 |
| Paquicefalosaurio | 1,2 | 25 | 38 |
| Dilofosaurio (en pruebas) | 2,0 | 16 | 43 |
| Cuerno Rojo | 1,2 | 37 | 57 |
| Sarka | 1,2 | 56 | 76 |
| Gran hoguera | — | 48 | 49 |
| Choza | — | 28 | 52 |
| Torreta | — | 14 | 52, y 4 más por nivel |
| Muralla / puerta | — | 14 / 20 | 22 / 34 |

- En las oleadas que mezclan raptores y triceratops, todos avanzan a 2,2, menos las variantes con velocidad propia.
- El pterodáctilo y el gallimimus son por dentro velocirraptores; el anquilosaurio y el paquicefalosaurio, triceratops. Heredan lo que no se indique.
- **Carrera de los dinosaurios sin nadie cerca:** 134 por segundo en la selva y 100 en Selva 2; los gallimimus, 180 y 135. En el valle, el triple de su velocidad.
- **Tribu:** ×3 entre oleadas y ×1,35 en combate.

## Cuándo pelea cada uno (`unidad.gd`)

- Se pega si la distancia entre centros es menor que la suma de los dos radios + 2, o que el alcance en casillas.
- Cada uno repasa su rival cada 0,15 s y solo cambia si hay otro al menos 6 más cerca. Los repasos se reparten en el tiempo: si todos buscan a la vez, el juego da tirones.
- Quien ya pelea aguanta 3 de margen antes de dejarlo.

**Tribu**

- Sale a por enemigos a 12 casillas (16 el guardián), siempre que el rodeo andando sea de menos del doble. Un tirador no persigue.
- Quien está en lo alto de una meseta no baja solo.
- Nadie persigue a un gallimimus que esté a más de 12 casillas.
- Al perseguir al enemigo elegido, quien dispara se acerca 6 de más. Los hechiceros se quedan a 70.
- El hechicero elige al herido con menos vida, nunca a sí mismo ni a un edificio.

**Dinosaurios.** Su orden de prioridad:

1. Quien los tiene bloqueados.
2. Una tropa que los sujeta al tocarlos.
3. La muralla o la puerta que les corta el paso, solo si no queda ningún hueco.
4. Lo que prefiera su especie.
5. Una tropa a menos de 20 casillas, con un rodeo de menos de 40.
6. Seguir su sendero hacia la hoguera.

| Especie | Qué prefiere |
|---|---|
| Pterodáctilo | A menos de 20 casillas: tiradores, curanderos incluidos; después, otras tropas; después, edificios |
| Gallimimus | La hoguera. Si tiene una tropa a menos de 10 casillas, intenta rodearla durante 4 s como mucho para morderla por la espalda |
| Anquilosaurio | Torretas a menos de 40 casillas; después, chozas a menos de 220 |
| Paquicefalosaurio | Edificios a menos de 220 |
| Sarka, al 35 % de vida | La hoguera, y pega un 30 % más seguido |

- El coletazo del anquilosaurio alcanza a las tropas de su misma altura hasta 26 más allá de los dos radios.
- La embestida es solo el primer golpe. Cuerno Rojo la recupera cada 8 s. El mamut la anula.
- Las manadas salen en filas de 5, separadas 20 a lo ancho y 40 a lo largo, con desorden; los triceratops, de dos en dos, a 46 y 72.

**Escudos.** El guardián en guardia y Bruk reciben la mitad del daño de frente. En el guardián el arco es de 120°; en Bruk, de 180°.

## Movimiento entre la multitud (`movimiento.gd`)

Costó mucho ajustarlo. Lo que tiene que conservarse:

- Nadie pisa el 75 % central del radio de otro. Entre eso y el radio entero solo hay empujones suaves.
- La tribu acelera en 1/12 de segundo y los dinosaurios en 1/6. Giran un octavo de vuelta cada 0,125 s.
- En cola se va al paso del de delante, sin empujarlo.
- Quien lleva 0,5 s tapado pide paso y los que están quietos sin pelear se apartan. A los 1,5 s se abre camino.
- Alrededor de una pelea llena se busca hueco 6 s y después se espera turno.
- Una unidad quieta o peleando pesa cuatro veces más.
- No se mira hacia donde empujan, sino hacia donde se quiere ir.
- Al cruzar el hueco de una muralla, los dinosaurios ocupan solo el 30 % de su radio entre ellos.
- Los que vuelan y los que están a distinta altura no se estorban.

## Caminos y alturas (`terreno.gd`, `nivel_oblicuo.gd`)

- Camino por casillas de 12, con diagonales solo si no hay esquina que cortar.
- La tribu anda por el suelo, las rampas y las mesetas despejadas; los dinosaurios, solo por el suelo.
- Las puertas cuentan como muralla para los dinosaurios y como paso para la tribu.
- Los datos de cada mapa están en `referencia_godot/mapas/`:

| Archivo | Qué dice |
|---|---|
| `mapa.json` | Tamaño, centro del poblado, los tres senderos y dónde va cada árbol y roca |
| `alturas.png` | Un punto cada 4 unidades. Hasta 3 es llano, 51 es una meseta y lo de en medio, rampa |
| `paso.png` (valle) | Por dónde se puede andar |
| `agua.png` (Selva 2) | El río, que nadie cruza |

- El trazado lo hacía `disenos/modelos/modelar_mapa.py`, que está en el zip del juego de Godot, en `copia_godot/`.

## Economía

- Huesos de cada choza, en orden (guerreros, lanceros, arqueros, hechiceros, mamuts, guardianes, raptores): 0, 40, 80, 120, 160, 120 y 60.
- La experiencia deja de sumar al llegar a avanzado.
- Una trampa salta con el primer enemigo terrestre a menos de 12 más su radio. El foso lo congela 4 s; las estacas hacen 60 a todos los terrestres a 3 casillas.
- Zona para construir: hasta 310 a los lados y 262 arriba y abajo de la hoguera, a más de 30 de cada árbol o roca.

## Héroes (`heroe.gd`)

Valores **antes** de aplicar el 60 % (selva) o el 80 % (valle) a la vida y al daño:

| Héroe | Vida | Daño | Pausa | Velocidad | Radio | Además |
|---|---:|---:|---:|---:|---:|---|
| Ruk | 620 | 42 | 0,8 | 4,0 | 16 | |
| Gorak | 1450 | 65 | 1,3 | 1,8 | 21 | |
| Zara | 380 | 45 | 1,3 | 2,4 | 12 | Alcance 7, daño en 1,8 casillas |
| Uma | 450 | 18 | 1,5 | 2,1 | 12 | Alcance 7 |
| Bruk | 1050 | 80 | 1,6 | 2,5 | 27 | |

| Héroe | Siempre | Habilidad | Recarga |
|---|---|---|---:|
| Ruk | Los aliados a menos de 110 atacan un 30 % más deprisa | Tres lobos, una vez (velocidad 4) | — |
| Gorak | Atrae hasta 5 enemigos a menos de 55 | 40 de daño y 1,7 s de aturdimiento a menos de 80 | 7 s |
| Zara | Cada golpe deja al enemigo ardiendo: 25 de daño a los 0,8 s | 70 de daño a menos de 60 del objetivo | 6 s |
| Uma | Cada 0,25 s cura 2 (3 en el valle) a las tropas a menos de 120 | Recupera a un caído, si su choza sigue en pie | 12 s |
| Bruk | Mitad de daño por delante | Salta hasta 60, hace 80 de daño a menos de 55 y empuja 35 | 8 s |

Las habilidades de ataque esperan a tener un enemigo a menos de 100. La recarga avanza al 64 % en la selva y al 80 % en el valle.

## Poderes (`bendiciones.gd`)

- Meteoritos: tres, de 70 de daño en un radio de 90. Tardan 0,42 s en caer.
- Estampida: 225 de daño, una vez por enemigo, a los de ese sendero que estén a menos de 70 de un mamut.

## Formaciones (`formaciones.gd`, `ordenes.gd`)

- De delante a atrás: guardianes, mamuts, Gorak y Bruk; guerreros; lanceros y Zara; hechiceros y Uma; arqueros. Jinetes de raptor, Ruk y lobos, a los lados.
- Entre dos cuerpos quedan 4. El muro mide entre 90 y 240 de ancho.
- En combate se pone de cara al enemigo más cercano si está a menos de 360.
- Cada uno va al sitio que le pilla de frente, para no cruzarse.

## Teclas (`controles.gd`)

Están en `Spec.md`. Además: WASD o flechas mueven la cámara, la rueda acerca y aleja, y F1 abre el panel de desarrollo.

## Diferencias sin resolver

- **Premio por adelantar una oleada:** `Spec.md` dice 6 huesos y 18 de carne. El código da **15 huesos y 24 de carne**, el 15 % del premio actual. Hay que preguntar cuál vale.
