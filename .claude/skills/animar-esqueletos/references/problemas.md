# Problemas que ya han salido

| Se ve | Causa | Arreglo |
|---|---|---|
| Las garras de las manos se mueven con la boca | El corte de la mandíbula también coge lo que queda debajo | Subir `piso` en la ficha hasta justo bajo la barbilla |
| La boca estira la piel como un chicle | El modelo la trae cerrada y maciza | `cerrada=True` y bajar `abre` |
| El cuerpo flota o rebota al morir | La altura se corrige antes de tumbar las patas, o las curvas se pasan de largo | Primero las patas (`tumbar`), luego el suelo con la rampa `posa`. No añadir rebotes a cuello ni cola |
| Unos clips salen a 24 fps en Unity | Importar un FBX cambia los fps de la escena de Blender | Fijar los fps **después** de importar |
| El modelo se ve a facetas | Quedan aristas marcadas como duras | Borrar el atributo `sharp_edge` y suavizar todas las caras |
| La piel se abre por las costuras | El `.glb` repite vértices donde se corta la textura | Unirlos antes de tocar los pesos (`remove_doubles`) |
| Dientes o plumas se deforman | Cada pieza suelta toma pesos de varios huesos | `pegar_piezas`: cada pieza sigue entera a un solo sitio |
| Al morir se queda tieso como un palo | Cuello y cola vuelven a 0° y siguen rectos al cuerpo | Curvarlos hacia el lado de la caída, de la base a la punta y con retraso. Tumbado, el giro `z` los baja al suelo y el giro `x` los curva hacia el lomo. Comprobar que cabeza, cuerpo y cola acaban todos a unos 0 cm |
| La rodilla dobla al revés | El plano de la pata cambia de lado cuando está casi recta | Usar siempre el plano de reposo girado con la cadera, y no estirar más del 98,5 % |
| Salto al repetirse el bucle | La última postura no es la primera | Calcular el último fotograma como el 0, y usar solo ondas con un número entero de vueltas |
| El tirón se nota en la cola o el cuello | Todos los huesos giran a la vez | Retrasar un poco cada hueso respecto al anterior |
| Nombres de clip sucios en Unity | El FBX junta esqueleto y acción | Exportar cada acción como pista NLA y quedarse con lo que va detrás de la barra |
| Avisa «Ficha incompleta» | Número de hueso mal copiado o sin nombre | Comparar con el árbol de `inspeccionar_modelo.py` |
| Tumbado, el cuerpo flota | Se apoya en lo que más sobresale: un adorno, la gola, una calavera | Apoyar el torso y dejar que el adorno se hunda unos centímetros |
