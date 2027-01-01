# Efectos visuales

Qué efectos están aprobados, qué normas siguen y qué se aprendió midiéndolos en Godot. En Unity no hay ninguno hecho todavía.

Las fichas, los tiempos exactos y las medidas antiguas están en `referencia_godot/docs/efectos-visuales-godot.md` y en `referencia_godot/juego/efectos_fichas.gd`.

## Normas

1. Cada tipo de efecto se propone con una ficha y no se hace hasta que se aprueba. Los pasos están en [`como-anadir-efectos.md`](como-anadir-efectos.md).
2. Los efectos no cambian la pelea: con ellos y sin ellos, el daño, los tiempos, las muertes y el azar son los mismos.
3. No hay un máximo de coste, pero cada uno se mide y se cuenta.
4. Hay topes, haya las unidades que haya, y no se suben para que quepa un efecto.
5. La sangre se puede quitar del todo en Ajustes. La vibración y los destellos pueden ser normales, reducidos o ninguno.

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
