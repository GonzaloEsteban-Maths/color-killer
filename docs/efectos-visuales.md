# Efectos visuales

Qué efectos están aprobados, qué normas siguen y qué se aprendió midiéndolos en Godot. En Unity están hechos los tres primeros.

Las fichas, los tiempos exactos y las medidas antiguas están en `referencia_godot/docs/efectos-visuales-godot.md` y en `referencia_godot/juego/efectos_fichas.gd`.

## Normas

1. Cada tipo de efecto se propone con una ficha y no se hace hasta que se aprueba. Los pasos están en [`como-anadir-efectos.md`](como-anadir-efectos.md).
2. Los efectos no cambian la pelea: con ellos y sin ellos, el daño, los tiempos, las muertes y el azar son los mismos.
3. No hay un máximo de coste, pero cada uno se mide y se cuenta.
4. Hay topes, haya las unidades que haya, y no se suben para que quepa un efecto.
5. La sangre se puede quitar del todo en Ajustes. La vibración y los destellos pueden ser normales, reducidos o ninguno.

## Estilo en 3D

1. Piezas sólidas de pocas caras, como los modelos. Solo el polvo es translúcido y de borde suave.
2. Colores apagados de hueso, piedra, tierra y sangre oscura. Nada de neón, y el azul es solo de la tribu.
3. Cada arma se reconoce por su forma: la maza suelta piedra y una onda; el mordisco, tres arañazos y hueso.
4. Breves y pegados al golpe: de 0,2 a 0,6 s. Solo quedan un rato las manchas, los huesos y los cuerpos, y luego se borran.
5. El destello tiñe sin tapar la figura, y se tiene que entender quién pega a quién a la distancia normal de juego.

## Hechos en Unity

Aprobados por la persona el 2 de enero de 2027, los tres en su versión «más espectacular». Falta que los vea en marcha.

| Efecto | Qué se ve |
|---|---|
| Golpe de maza | Destello color hueso de 0,06 s, retroceso, pausa de 0,05 s en los dos dibujos, 12 esquirlas de piedra, polvo y una onda de polvo en el suelo |
| Mordisco del raptor | Destello, retroceso pequeño, tres arañazos y 8 lascas de hueso |
| Sangre | 10 gotas y una mancha pequeña en cada golpe; al morir, 16 gotas y una mancha grande. Las manchas se borran en 3 a 10 s. Se quita con la tecla B |
| Muerte | 26 piezas de polvo y 4 huesos que quedan en el suelo unos 3 s. El cuerpo se queda 1,6 s y se deshace en 0,7 s |

- **Dónde:** las cantidades y colores, en `unity/Assets/Codigo/Efectos/FichasEfectos.cs`; el gestor, que es el único que crea efectos, en `GestorEfectos.cs`.
- **Topes:** los de «Lo que se aprendió». Si baja de unas 45 imágenes por segundo pone la mitad de piezas, y de 30, la cuarta parte.
- **No cambian la pelea:** la misma batalla, a los 600 pasos, da el mismo resultado exacto con ellos y sin ellos, con 100 y con 500 unidades.
- **Coste** (con batería, 1920×1080, cuatro veces cada una): con 100 unidades, 4,61 ms por imagen sin efectos y 4,56 con ellos; con 500, 12,55 y 12,57. La diferencia no se distingue del ruido. Calcularlos cuesta unos 0,4 ms.

### Lo que se aprendió midiendo en Unity

- **El juego suelto, no el editor:** `EscenaDeCombate.Compilar(ruta)` lo crea y `combate.exe -medir C:/ruta/resultado.txt` mide solo, en poco más de un minuto. El editor abierto y trabajando quita hasta un tercio de la fluidez: déjalo en reposo.
- **No alternes «sin, con, sin, con»:** al reutilizar las unidades, Unity las dibuja en orden inverso una partida sí y otra no, y eso cambia el tiempo más que los efectos. La primera medida les achacó 10 ms que no eran suyos. `-medir` usa un reparto que lo compensa.
- **Con 500 unidades limita la gráfica.** Por eso están apagados el sombreado de rincones (SSAO) y las sombras en cuatro tandas. Las reglas cuestan menos de 1 ms por paso.
- **Compilar cambia ajustes del proyecto** en `Assets/Settings` y `ProjectSettings`. No los compartas.

## Aprobados en Godot

Lo aprobado es **qué se ve y cuándo**. Cómo se ve cada uno en 3D hay que enseñarlo de nuevo antes de darlo por bueno.

| Efecto | Qué se ve |
|---|---|
| Proyectiles | Salen de la mano o del arma, vuelan en curva y quien los recibe reacciona cuando llegan. La flecha se clava |
| Golpes | Destello de 0,05 a 0,09 s, retroceso y una pausa mínima en los fuertes. Cada arma tiene el suyo, pequeño |
| Sangre | Un chorro corto al recibir un golpe y una salpicadura con mancha al morir. Los edificios no sangran |
| Muertes | Caída y polvo. El cuerpo se queda 1,6 s (5 los jefes) y se deshace en 0,7 s |
| Estelas | Aire claro en la jabalina y brillos verde azulados en el orbe |
| Torreta y hoguera | Tirón y polvo ocre; tizones que prenden |
| Cura del hechicero | Cruz, motas verdes y un círculo a los pies |
| Jinete de raptor | Polvo al galope. Su golpe usa el impacto de la jabalina |
| Edificios | Caen a su sitio con polvo, brillan al mejorar, se desmontan al vender y se hunden entre maderos y humo |
| Poderes y héroes | Meteoritos con cráter, rayo que salta, mamuts de pintura rupestre, manos y copos |
| Jefes | Golpe, pisada, llegada y caída propios de Cuerno Rojo y de Sarka, cada uno a su tamaño |
| Momentos | Brochazo de ocre con el nombre de la oleada, rojo el de los jefes. Al perder, la hoguera se apaga |
| Ambiente | Hojas o copos, luz del fuego, polvo en las pisadas grandes, destellos en el agua y humo |
| Veneno del dilofosaurio (en pruebas) | Chorro morado que se rompe en hilos y salpica al llegar |

## Lo que se aprendió

- **Los efectos costaban poco:** todos juntos, menos de un 5 % del fotograma. Se dibujaban en una sola capa, sin crear un objeto por partícula.
- **Con 500 unidades limitaba la pelea, no la gráfica:** sobre todo, buscar rival mirando a todas las del otro bando. En Unity conviene buscar solo entre las cercanas desde el principio.
- **Los tirones** venían de que todas buscaban rival a la vez y de cargar los dinosaurios grandes de golpe. Hay que repartir las búsquedas y cargar antes de que hagan falta.
- **Topes que funcionaron:** 1.000 partículas en el aire, 150 manchas, 100 impactos, 75 muertes, 100 estelas y 40 cuerpos a la vez; 200 partículas nuevas por fotograma.
- **Cuando va lento** se quitan primero las estelas, el polvo de las pisadas y los cuerpos.
- Las muertes cercanas y simultáneas se juntan en una. Fuera de la cámara no se crea nada.
- **Al medir:** con el cargador puesto, de una en una, tres veces y alternando el antes y el después. Ese portátil cambia de velocidad solo.
