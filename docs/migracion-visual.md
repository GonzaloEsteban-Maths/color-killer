# Migración visual: sprites 2D en 8 direcciones, creados desde modelos 3D

Fases 1 a 3: propuesta, primera prueba y nivel jugable. Versión 4, del 28 de diciembre de 2026. Sustituye a la primera, que proponía pasar el juego a 3D.

**En una frase:** el juego sigue en 2D con píxel art. El 3D es solo un taller: se modela en Meshy o Blender, se fotografía cada postura desde 8 lados y el juego usa esas imágenes.

**El aspecto** (cámara, paleta, escala, luz y archivos) está solo en [`Spec.md`, «Identidad visual»](../Spec.md#identidad-visual). Aquí quedan el análisis, el proceso y las tareas.

## Estado

| Fase | Situación |
|---|---|
| 1. Análisis | Terminada. Todas las preguntas tienen respuesta |
| 2. Primer sprite | **Hecha. Acabado elegido: A, píxel art marcado.** Ver el apartado 10 |
| 3. Nivel de prueba | **Segunda versión hecha, con mapa grande y minimapa. Pendiente de que la apruebes.** Ver el apartado 11 |
| 4. Resto del juego | Sin empezar |

### Herramientas

Comprobado el 28 de diciembre de 2026. Es más reciente que lo que dicen los apartados siguientes sobre Blender y Meshy, y resuelve la pregunta C.

| Herramienta | Situación |
|---|---|
| Blender | **5.3.1 instalado** con winget en Windows 11. Se usa por línea de comandos, sin su MCP. No está en el PATH |
| Prueba de Blender | **Superada:** figura sencilla en 8 direcciones de 96 × 96, con fondo transparente y cámara ortográfica a 45°, sin abrir la interfaz. Tardó 7 segundos |
| MCP de Meshy | Servidor remoto oficial **registrado** en Claude Code. Sesión iniciada: plan gratis, 100 créditos y **0 descargas disponibles por MCP** |

Plan gratis de Meshy:

- **Generar por MCP: sí.** Gasta los mismos 100 créditos al mes que la web ([MCP remoto](https://docs.meshy.ai/en/api/remote-mcp), [créditos](https://help.meshy.ai/en/articles/9991982-can-i-get-free-credits)).
- **Descargar lo generado por MCP: en principio, no.** La [página del MCP](https://www.meshy.ai/mcp) exige un plan de pago o descargas adicionales. La documentación técnica solo dice que depende del plan.
- **Descargas incluidas:** 10 al mes, solo de modelos Meshy 6 Lite sin textura ([plan gratis](https://help.meshy.ai/en/articles/15696428-what-is-included-on-the-free-plan)). Los colores habría que ponerlos en Blender.

No se ha usado en las fases 2 y 3. Por MCP se gastarían créditos sin poder descargar el modelo; harían falta Pro, descargas adicionales o la web.

### Decisiones tomadas

| N.º | Decisión |
|---|---|
| 1 | El motor no pasa a 3D. Sprites 2D en 8 direcciones, renderizados desde modelos 3D |
| 2 | Vista más cercana, con personas de unos 45 píxeles y niveles de zoom fijos que no deformen los píxeles |
| 3 | Selva de tierra y musgo, algo más clara que ahora |
| 4 | Azul claro para la tribu y rojo para los dinosaurios |
| 5 | Campamentos de 4 × 4 casillas, si no cambia el equilibrio. Ver el apartado 3 |
| 6 | Los barrancos solo decoran |
| 7 | Meshy Pro no se paga todavía. Primero se valida una unidad con el plan gratis |
| 8 | La prueba será el guerrero con maza y el vado central |
| 9 | Vista oblicua tipo *StarCraft* 1, no isométrica de rombos. El Spec no lo impide. Ver el apartado 1 |
| 10 | De `01_objetivo` se toman volumen, paleta, luz y siluetas, no la tecnología |
| 11 | No se borra material ajeno ni se toca el historial de git hasta hablarlo con el equipo |
| 12 | El Spec ya no exige que el mapa se vea entero |
| 13 | Se renderizan las 8 direcciones, sin espejar |
| 14 | Blender se usa por línea de comandos. Ya está instalado |
| 15 | Ptero-Bot y `factory v.2` se quedan como están por ahora |
| 16 | El guerrero de prueba se hace directamente en Blender, sin Meshy |
| 17 | Acabado **A, píxel art marcado**: colores contados, bordes nítidos y contorno |
| 18 | El guerrero lleva la maza apoyada en el hombro derecho |
| 19 | El encargo de la fase 3 hablaba de 3D low poly. Al preguntarlo, se confirma el **píxel art aprobado** en la fase 2 |
| 22 | La escena de prueba lleva **minimapa** |
| 21 | Mapa de la escena de prueba **mucho más grande, abierto y limpio**, con mesetas como las de *StarCraft*, senderos anchos, enemigos en manada y cámara que se mueve con el ratón en los bordes |
| 20 | Los modelos de la fase 3 se hacen **en Blender**, porque el plan gratis de Meshy no deja descargarlos |

### Decisiones pendientes

Ninguna por ahora.

## 1. La vista: oblicua o isométrica de rombos

**No hay contradicción con el Spec.** Pide una vista «en diagonal, como *Warcraft III* y *StarCraft*», inclinada, siempre desde el mismo lado y sin giro. No menciona rombos y deja pendiente el ángulo exacto.

| | Oblicua (la elegida) | Isométrica de rombos |
|---|---|---|
| Suelo | Las casillas siguen siendo cuadradas y rectas | Cada casilla es un rombo |
| Mapa actual | Sirve su trazado | Hay que girarlo y aplastarlo |
| Reglas y ratón | Siguen usando las mismas posiciones | Hay que convertir cada posición |
| Edificios | Se ve sobre todo la fachada y el tejado | Se ven dos fachadas en esquina |

Las muestras de Ptero-Bot y `factory v.2` están hechas para vistas isométricas. Sirven para estudiar volumen y animación, pero no para copiar el ángulo.

**La pequeña trampa de la vista oblicua:** los sprites se fotografían inclinados, pero el suelo se dibuja sin aplastar. Un raptor que camina hacia arriba se ve más corto que uno que camina de lado, aunque ambos avanzan igual. A cambio, las distancias y alcances no cambian.

## 2. Solución técnica

Godot 4.8, en 2D y con el renderizador actual. No hay cambio de motor.

### El camino de un sprite

1. **Modelo.** Se crea en Meshy o Blender y se guarda en GLB o `.blend`.
2. **Repaso en Blender.** Se exageran manos, maza, cuernos y colmillos, y se simplifican los colores por zonas. Un detalle menor de 4 cm ocupa menos de un píxel y desaparece.
3. **Animación.** Con el esqueleto de Meshy o uno propio.
4. **Render.** Un programa gira el modelo a las 8 direcciones y guarda cada fotograma. La cámara y el sol no se mueven, así la luz siempre viene del mismo lado.
5. **Conversión a píxel art.** Otro programa limita los colores a la paleta, elimina los bordes borrosos, añade el contorno y monta las hojas.
6. **Retoque.** Se corrigen caras, manos y píxeles que parpadean. Las correcciones se guardan aparte, para no perderlas al volver a generar.

Los pasos 4 y 5 son iguales para todas las unidades. Eso mantiene el mismo ángulo, luz y paleta.

El motor de Godot no ve nunca los modelos. Por eso ya no importan los límites de polígonos de la versión anterior.

### ¿Basta Blender por línea de comandos?

**Sí, y es lo recomendado.** El trabajo principal es repetir el mismo render muchas veces. Un programa lo hace siempre igual, se guarda en el proyecto y cualquiera puede repetirlo:

`blender --background --factory-startup --python renderizar.py -- guerrero_maza_1.json carpeta_de_salida`

| Tarea | Línea de comandos | MCP |
|---|---|---|
| Renderizar 8 direcciones y todas las animaciones | Sí | No aporta nada |
| Importar modelos, cambiar materiales, unir armas | Sí | Más cómodo para probar |
| Modelar formas sencillas | Sí, revisando imágenes de prueba | Algo más rápido |
| Corregir un esqueleto a ojo | Incómodo | Ayuda, pero sigue siendo mejor una persona en Blender |

El MCP de la comunidad añade un programa más, puede ejecutar cualquier código en Blender y no lleva contraseña. Solo lo reconsideraría si los esqueletos dan muchos problemas.

Comprobado en la fase 2: el render sin ventana funciona.

### Meshy

No se ha usado en la fase 2. Si hace falta más adelante, hay dos opciones:

- **Web de Meshy:** una persona genera y descarga el modelo. Es suficiente para una unidad.
- **MCP:** `claude mcp add -s user --transport http meshy https://mcp.meshy.ai/mcp`, y luego `/mcp` → `meshy` → *Authenticate*. Admite cualquier plan.

**Sin Meshy:** es lo que se hizo con el guerrero. A 45 píxeles basta un personaje de Blender con volúmenes sencillos, no hay límite de intentos y la obra es propia. No se ha comparado con un modelo de Meshy.

## 3. Qué se conserva y qué se rehace

La primera versión obligaba a rehacer cámara, ratón, mapa y efectos en 3D. Ahora casi todo se queda.

| Parte | Cambio | Qué hay que hacer |
|---|---|---|
| Oleadas, dinero, mejoras, experiencia, bendiciones | Ninguno | |
| Movimiento, rutas, alcances, daño | Ninguno | Mismas posiciones y distancias |
| Sonido, música, menú y panel | Ninguno | |
| Trazado de los mapas | Ninguno | Mismos caminos, claro y sitios |
| Dibujo de la selva | Pequeño | Aclararla y sacar árboles y rocas altas como piezas sueltas |
| Nieve y volcán | Medio | Están a la mitad de detalle; hay que generarlos al doble |
| Cámara | Pequeño | Cambiar el zoom continuo por niveles fijos |
| Selección con ratón | Pequeño | Aceptar clics en el cuerpo, no solo en los pies |
| Barras de vida, aros y proyectiles | Pequeño | Ajustar la altura y poner los aros bajo los pies |
| Unidades | Medio | Elegir dibujo según la dirección, en vez de girar la imagen |
| Quién tapa a quién | Medio | Ordenar unidades, edificios y árboles por su posición vertical |
| Héroes, lobos y Matriarca | Medio | Sprites propios. Hoy reutilizan, tiñen o amplían otros |
| Sprites de unidades y edificios | Completo | Se rehacen todos |
| Efectos de poderes | Ninguno por ahora | Revisar al final si desentonan |

El cambio de código más delicado es la dirección. Hoy `rotation` gira el dibujo y también decide si Bruk recibe el golpe de frente. Se guardará el rumbo en una variable propia y el dibujo dejará de girar. Afecta a `unidad.gd`, `heroe.gd` y `prueba.gd`.

### Campamentos de 4 × 4 y equilibrio

**Se puede hacer sin cambiar el equilibrio,** según el código actual:

- El combate usa el radio del campamento, que es de 18 píxeles. **Ese número no se toca.**
- Solo crecen el dibujo y la zona que se puede pulsar, de 36 a 48 píxeles.
- Las tropas no pueden desplegarse en el claro, así que no pierden sitio.
- Los cinco sitios se quedan donde están. A ras de suelo no tocan la hoguera, aunque el margen mínimo es de unos 2 píxeles.

**Límite nuevo:** los campamentos no deben pasar de 3 m de alto en el centro. El de los hechiceros está justo delante de la hoguera y la taparía. Los postes y estandartes finos sí pueden sobresalir.

Efecto visible: los dinosaurios parecerán meterse un poco en el borde del campamento al atacarlo. En la fase 3 se comprobará jugando que las oleadas salen igual.

### Qué ha cambiado en `Spec.md`

Hecho al empezar la fase 3: «Identidad visual» recoge el estilo aprobado, el mapa ya no tiene que verse entero y se han quitado los pendientes resueltos. No se han tocado reglas, estadísticas, economía ni equilibrio.

## 4 y 5. Especificación y guía de estilo

Están en [`Spec.md`, «Identidad visual»](../Spec.md#identidad-visual), que es la única fuente de verdad: cámara, escala, tamaños, colores, formas, luz, archivos y animaciones. Si cambia el estilo, se cambia allí.

## 6. Animación por grupos

| Grupo | Unidades | Propuesta |
|---|---|---|
| Humanoides | Guerrero, lancero, lanzapiedras, hechicero, Gorak, Zara y Uma | Esqueleto automático de Meshy y animaciones compartidas |
| Montados | Jinete de mamut, Ruk y Bruk | Jinete y montura por separado, unidos en Blender |
| Cuadrúpedos | Mamut, triceratops, lobo y anquilosaurio* | Probar el esqueleto de cuadrúpedos de Meshy; si falla, Blender |
| Bípedos con cola | Velocirraptor, Matriarca y compsognathus* | Un esqueleto propio en Blender, compartido |
| Voladores | Pterosaurio* | Esqueleto sencillo en Blender y sombra separada |

El esqueleto automático de Meshy ya no es solo para humanoides: también admite cuadrúpedos. No aclara si funciona con trompas o cuerpos de dinosaurio.

Como solo se ven sprites pequeños, una deformación leve no se nota y un esqueleto sencillo suele bastar.

## 7. Coste, licencia y plazo

### Licencia del plan gratis de Meshy

**Sirve para un repositorio público, citando a Meshy.** Los modelos del plan gratis tienen licencia Creative Commons Atribución 4.0 (CC BY 4.0), que permite compartir, modificar y usar comercialmente.

Condiciones que hay que cumplir:

1. Nombrar a Meshy, enlazar la licencia e indicar que se ha modificado. También vale para los sprites, porque salen del modelo.
2. Apuntarlo en un archivo de licencias, como ya se hace en `sonidos/LICENCIAS.md`.
3. No añadir restricciones a esos archivos.

Tres avisos:

- **Propiedad:** los términos dicen que el modelo es de Meshy y que lo cede con CC BY. Su página de precios dice que es del usuario. En ambos casos se puede usar, pero no es una obra exclusiva nuestra.
- **Si después se paga Pro,** no consta que cambie la licencia de lo ya creado gratis.
- **Fecha:** los términos consultados llevan fecha del 1 de enero de 2027. Conviene releerlos el día que se genere el modelo. Esto es una lectura de sus condiciones, no un consejo legal.

### Qué permite el plan gratis

- 100 créditos y hasta 10 descargas al mes, del modelo *Meshy 6 Lite*.
- En la web, un modelo con textura cuesta unos 20 créditos: **unos 5 intentos al mes**. Esqueleto y animaciones no gastan créditos en la web.
- Solo 20 animaciones de su biblioteca. Las que falten se hacen en Blender.
- Por el MCP los precios pueden ser distintos. Hay que mirar el saldo antes de cada paso.

Son suficientes para validar el guerrero.

### Coste de todo el juego

Hacen falta unos 19 modelos: 13 personajes y animales, y 6 edificios. Rangos, árboles y rocas se hacen en Blender.

| Opción | Dinero | Límite |
|---|---:|---|
| Todo en Blender | 0 € | Más trabajo por modelo |
| Meshy gratis | 0 € | De 38 a 57 intentos, a 5 al mes: entre 8 y 12 meses |
| Meshy Pro | Unos 19 € al mes | De 1.600 a 2.400 créditos: 2 o 3 meses, **38-57 €** |

Cálculo con 2 o 3 intentos por modelo. Tras la fase 2 se sustituirá por datos reales.

### Plazo

Estimación de mi tiempo de trabajo. No incluye vuestras revisiones, las esperas de Meshy ni los retoques a mano.

| Fase | Qué se obtiene | Mi tiempo |
|---|---|---:|
| 2 | Guerrero en 8 direcciones, vado y programas de render | 1-2 horas |
| 3 | Un nivel jugable con guerreros, raptores, hoguera y un campamento | 2-3 horas |
| 4 | Resto de la selva, nieve y volcán | 6-10 horas |

Son cifras poco seguras hasta hacer la primera unidad. El calendario real lo marcarán vuestras pruebas y, con el plan gratis, el límite mensual de Meshy.

### Riesgos

| Riesgo | Cómo se controla |
|---|---|
| El render parece un 3D reducido, no píxel art | Tres tonos, paleta fija, contorno y retoque. Es lo primero que decide la fase 2 |
| Los píxeles parpadean al animar | Pocos colores, volúmenes simples y revisión fotograma a fotograma |
| El raptor no se anima bien | Es la primera unidad de la fase 3 |
| Se mezclan dos ángulos en el juego | El juego compartido no cambia hasta que la selva esté completa |

## 8. Material ajeno en el repositorio

Lista para decidir con el equipo. **No se ha borrado ni cambiado nada.** El repositorio es público.

### Hay que decidir

| Archivos | Origen | Licencia | Dónde se usan |
|---|---|---|---|
| `ejemplos/03_unidades/PteroBot_FREE/`: 5 PNG en `sheets/`, `ptero.json`, `palette.hex` y `README.txt` | [MEKAI GAMES, Robot Series 11](https://mekai-games.itch.io/robot-series-pack-11-dino-mechs), muestra gratuita. Subido en `8b40d22` | Según nuestra ficha, permite usarlo en juegos, pero **prohíbe redistribuirlo suelto o en código fuente**. El `LICENSE.txt` original no está en el repositorio, así que no se ha podido comprobar | Solo como referencia, citado en `NOTAS.md`. El juego no lo usa |
| `ejemplos/04_edificios/factory v.2/`: 30 archivos (PNG, GIF y Aseprite) y 19 `.import` | **Desconocido.** Subido en `3be39d5`; los `.import`, en `3050cb2`. Una búsqueda no encontró el paquete | **Desconocida.** Sin licencia conocida, no hay permiso para publicarlo | Solo como referencia, citado en `NOTAS.md`. El juego no lo usa |

Opciones para cada uno:

1. **Retirarlo y dejar el enlace** (recomendada). Deja de verse en la versión actual, pero sigue en el historial.
2. **Retirarlo también del historial.** Es delicado, afecta a las copias de todos y solo debe hacerlo el arquitecto.
3. **Pedir permiso al autor.** En `factory v.2`, primero hay que preguntar de dónde salió a quien lo subió.

### En regla, según las fichas del proyecto

| Archivos | Origen | Licencia | Dónde se usan |
|---|---|---|---|
| `sonidos/musica_bosques.ogg` y `musica_oasis.ogg` | Alexandr Zhelanov, *Tribal Music* | CC BY 4.0: hay que nombrarlo | `juego/musica.gd`. Se le cita en el menú de música |
| Efectos de `sonidos/`, salvo los propios | Varios autores de OpenGameArt y Kenney, detallados en `sonidos/LICENCIAS.md` | CC0, dominio público | `juego/sonidos.gd`, `musica.gd` y `efectos_poder.gd` |
| `disenos/menu/letra/FingerPaint-Regular.ttf` | Tipografía Finger Paint | OFL, incluida en `OFL.txt` | Títulos, en `juego/piezas.gd` |
| `disenos/letras/AveriaSansLibre-Bold.ttf` | Tipografía Averia Sans Libre, de Dan Sayers | OFL, incluida en `disenos/letras/OFL.txt` | El resto de los textos, en `juego/piezas.gd` |

No se han vuelto a comprobar las páginas originales de los sonidos.

### Solo en este ordenador

Las cinco imágenes de `01_objetivo` y las tres de `06_evitar` son de otros juegos. Git las ignora y no aparecen en el historial. **Deben seguir sin subirse.** En otro ordenador esa protección no existe, porque está en un ajuste local.

El resto de dibujos y las capturas de `05_actual` son del proyecto.

## 9. Prueba propuesta para la fase 2

**Unidad:** guerrero con maza, rango básico. Cuerpo robusto, maza enorme, pintura azul clara, cinco animaciones y 8 direcciones.

**Terreno:** vado central de la selva, 24 × 16 m alrededor del punto (498, 264). Son 576 × 384 píxeles con sendero, tierra, musgo, río, roca y árboles. Se parte del generador actual, con la paleta nueva y los árboles sueltos.

**Orden:**

1. Instalar Blender y comprobar el render sin ventana.
2. Hacer una sola postura en 3 ángulos y elegir uno.
3. Comparar un modelo de Meshy con uno sencillo de Blender.
4. Con el ganador, hacer las animaciones y las 8 direcciones.
5. Colocarlo sobre el vado en una imagen y una animación de prueba, fuera del juego.

**Se da por buena si:**

1. Parece píxel art, no un 3D reducido.
2. El guerrero se distingue sobre musgo, tierra, sendero y roca.
3. Se reconoce por su silueta en negro, en las 8 direcciones.
4. No tiembla ni salta al caminar o girar.
5. La luz viene del mismo lado en la unidad y en el terreno.
6. Usa 24 colores como máximo y respeta las hojas descritas.
7. Repetir el proceso da el mismo resultado.
8. Quedan anotados los créditos, intentos y tiempo reales.

## 10. Resultado de la fase 2

![A a la izquierda y B a la derecha; arriba, a la distancia normal, y abajo, al doble](../disenos/modelos/comparacion_a_b.png)

**Para verlo:** abrir `juego/prueba_estilo.tscn` en Godot y pulsar F6. Tab cambia entre A y B; clic o WASD, andar; espacio o clic derecho, atacar; 1, 2 y 3, zoom; P, paseo automático.

### A o B

| | A: píxel art marcado | B: prerrenderizado clásico |
|---|---|---|
| Colores del guerrero | 17 | Unos 13.900 |
| Bordes | Nítidos, con contorno | Suaves, sin contorno |
| Se distingue del suelo | Mejor, por el contorno | Algo peor |
| Volumen de rocas y agua | Más plano | Más rico |
| Riesgo | Rocas y sombras algo duras | Parece un 3D reducido |
| Retoque a mano | Fácil | Difícil |

**Elegido: A.** El guerrero se lee mejor a la distancia normal y encaja con el píxel art que pide el Spec.

### Proceso real

Todo está en `disenos/modelos/`, que Godot ignora:

1. `modelar_guerrero.py` crea el modelo, el esqueleto y las animaciones de reposo, caminar y atacar.
2. `renderizar.py` sirve para cualquier modelo `.blend` o `.glb`. Lee una ficha como `guerrero_maza_1.json` y saca A, B y la sombra. Con `--solo caminar` hace una sola animación, y así se lanzan varias a la vez.
3. `modelar_vado.py` crea el suelo, 4 árboles y 3 rocas con la misma cámara, sol y paleta.
4. `paleta.json` guarda los colores.

Las imágenes finales están en `disenos/prueba_estilo/`. La escena no forma parte de la partida.

### Coste y tiempo

- **Dinero:** 0 €. **Créditos de Meshy:** 0.
- **Render de una unidad:** unos 2 minutos y medio la tanda completa, con las tres animaciones a la vez. Una repetición de dos animaciones tardó minuto y medio.
- **Suelo:** alrededor de 1 minuto.
- **Mi tiempo para guerrero, programas, vado y escena:** unos 20 minutos. No incluye vuestra revisión ni retoques a mano. Una segunda unidad aprovecharía los programas; un dinosaurio necesitará esqueleto propio y aún no se ha medido.

### Comprobaciones

| Criterio | Resultado |
|---|---|
| La escena arranca sin errores | Sí |
| El juego original funciona | Menú y partida arrancan. Al cerrar sale un aviso de música sin liberar, que viene del propio juego y no de la prueba. No se ha cambiado ningún archivo suyo |
| Dirección correcta | Sí, en las 8, caminando y atacando |
| Sin temblor | Sí: píxeles enteros y pies fijos. Con un clic en un ángulo cualquiera, los pasos no son perfectamente rectos |
| Dibujos y sombras sin cortar | Sí |
| Se reconoce por la silueta | **Casi siempre.** Con la maza al hombro, asoma en 6 de las 8 direcciones. De espaldas, al norte y al noreste, queda sobre el manto azul y se distingue por el color. Al atacar solo se confunde hacia el norte |
| Mismo ángulo, luz y paleta que el suelo | Sí, por usar el mismo programa |
| Repetir da lo mismo | A, idéntico. B, casi: 17 píxeles varían un tono imperceptible |

**Tres rondas de correcciones, el máximo acordado:** luz, piernas y sombra; suelo más tranquilo y extenso; maza más alta. Después, con permiso, una cuarta: maza al hombro.

**Frente a `01_objetivo`:** se acerca en volumen, sombras y color de equipo. Allí los personajes ocupan más pantalla y el suelo es más vivo.

## 11. Resultado de la fase 3

![Una manada avanza por el sendero, con el minimapa abajo a la izquierda](../disenos/modelos/fase_3.png)

**Para jugarlo:** elegir «La selva» en el menú del juego, o abrir `juego/nivel_oblicuo.tscn` en Godot y pulsar F6. La selva antigua ya no sale en el menú: se abre con `juego/prueba.tscn`. Se maneja como el juego: se compra el campamento de guerreros, se despliegan los escuadrones y se inicia la oleada. La rueda cambia el zoom. El mapa se mueve llevando el ratón al borde de la pantalla, con WASD, con las flechas, arrastrando o pulsando en el minimapa.

### Qué incluye

- **Mapa:** 1920 × 1080 unidades, cuatro veces la superficie del original. Se inspira en la selva: tres senderos que cruzan un río y llegan al poblado de abajo a la izquierda. El claro y los sitios de construcción miden lo mismo.
- **Tropa:** guerrero con maza. **Enemigo básico:** velocirraptor. **Enemigo grande:** triceratops.
- **Torre y base:** la gran hoguera, que es lo único que dispara en el juego actual. Lanza una llamarada con cada flecha.
- **Campamento:** solo el de los guerreros. Después se añadieron los otros cuatro (ver "Añadido después").
- **Oleadas:** las cuatro primeras del juego. La cuarta trae un triceratops.

### Cómo está hecho

| Archivo | Para qué sirve |
|---|---|
| `juego/nivel_oblicuo.gd` | Amplía `prueba.gd`: usa sus reglas y cambia el dibujo, el mapa y la llegada en manada |
| `juego/figura.gd` | El dibujo en 8 direcciones que sigue a cada unidad |
| `juego/camara_oblicua.gd` | La cámara de siempre, con cuatro zooms fijos y movimiento con el ratón en los bordes |
| `disenos/modelos/taller.py` | Herramientas comunes para modelar |
| `disenos/modelos/modelar_*.py` | Un programa por figura |
| `juego/minimapa.gd` | El minimapa: puntos, recuadro de la vista y clics |
| `disenos/modelos/modelar_mapa.py` | El mapa grande: aquí se dibujan con puntos los senderos, el río y las mesetas. Ver "Tercera versión del mapa" |
| `disenos/modelos/renderizar.py` | Con `--final` saca las hojas que usa el juego |

No se ha cambiado ningún archivo del juego original ni ningún dibujo antiguo.

### Comprobaciones

**Primera versión, con el trazado original.** Una prueba automática jugó las cuatro oleadas con clics de ratón, en el juego original y en la escena nueva, con los mismos escuadrones en los mismos sitios. Demuestra que los dibujos nuevos no alteran las reglas.

| Prueba | Juego original | Escena nueva |
|---|---|---|
| Oleada 1, en pasos de 1/60 s | 1.877 | 1.877 |
| Oleada 2 | 2.034 | 2.034 |
| Oleada 3 | 1.911 | 1.911 |
| Oleada 4 | 5.259 | 5.259 |
| Vida de la hoguera y escuadrones en pie | 1.000 y 3 | 1.000 y 3 |
| Sin desplegar tropas | Derrota en la oleada 3 | Derrota en la oleada 3, con la misma vida en cada una |

**Segunda versión, con el mapa grande.** Vida, daño, velocidad y precios son los mismos, pero el resultado cambia, porque el recorrido es más largo y los enemigos llegan juntos:

| Oleada, con tres escuadrones de guerreros | Mapa original | Mapa grande |
|---|---|---|
| 1 | 31 s | 52 s |
| 2 | 34 s | 56 s |
| 3 | 32 s | 66 s |
| 4 | 88 s | 118 s |
| Vida final de la hoguera | 1.000 | 930 |
| Sin tropas | Derrota en la oleada 3 | Derrota en la oleada 2 |

Es más difícil sin cambiar ningún número. **Hay que decidir si se reajusta el equilibrio.**

- El dinero también coincide, salvo los 150 de premio de la cuarta oleada: aquí es la última y, como en el juego, la última no los da.
- Seleccionar, desplegar, arrastrar y pulsar enemigos funciona con la cámara nueva.
- Las dos arrancan y se juegan sin errores. Al cerrar, a veces sale un aviso de recursos sin liberar: ya lo daba el juego original y la escena nueva lo hereda.
- Se revisaron las capturas: tropas, enemigos, disparo, victoria y derrota. Se corrigieron árboles que tapaban senderos y brasas fuera de sitio.
- **No comprobado:** el sonido, otras resoluciones de pantalla y la fluidez con 50 o 60 dinosaurios.

### Coste

- **Dinero:** 0 €. **Créditos de Meshy:** 0.
- **Render:** unos 5 minutos para las animaciones del raptor, el triceratops y las que faltaban del guerrero, de cinco en cinco. El mapa grande tarda unos 6 minutos y se hace a trozos, **de uno en uno**: cada trozo puede usar hasta 6 GB de memoria.
- **Tamaño de los modelos:** raptor, 1.598 caras; triceratops, 3.008; hoguera, 4.084; campamento, 761.

### Diferencias con las referencias

- Los personajes ocupan menos pantalla que en `01_objetivo`, y el suelo es más apagado.
- El poblado tiene menos detalles en el suelo: faltan leña, pieles y caminos pisados.
- Con el raptor visto de frente o de espaldas, su silueta es estrecha y se reconoce sobre todo por el color y las rayas.

### Añadido después: las otras cuatro tropas

- **Campamento:** `modelar_lanceros.py`. Es de la familia del de guerreros, con jabalinas en la cumbre, zigzag azul, lancero y escudo. Su celda es de 152 × 160, más ancha, para que no se corte la sombra.
- **Lancero:** `modelar_guerrero.py -- lancero`. Usa el cuerpo del guerrero, con jabalina y posturas propias. La jabalina desaparece de la mano en el fotograma 3, cuando sale volando.
- **Campamento de lanzapiedras:** `modelar_lanzapiedras.py`. Tienda más baja, rodeada por un muro de piedras, con un tirachinas gigante y munición.
- **Lanzapiedras:** `modelar_guerrero.py -- lanzapiedras`. Lleva una honda y una bolsa de piedras a la espalda. La piedra tiene su propio hueso, para que en el fotograma 3 desaparezca ella y no la honda.
- **Campamento de hechiceros:** `modelar_hechiceros.py`. Tienda alta de punta torcida, con espiral clara, cristales y fuego mágico de la familia `magia`.
- **Hechicero:** `modelar_guerrero.py -- hechicero`. Túnica azul, pelo blanco, cuernos y bastón. El cristal tiene su propio hueso y crece antes de soltar el orbe.
- **Campamento de jinetes:** `modelar_jinetes.py`. Tienda lanuda con un cráneo de mamut sobre la puerta, cerca de troncos, heno y abrevadero.
- **Jinete de mamut:** `modelar_mamut.py`. Mamut lanudo con manta azul y jinete con lanza. Se alza y da el pisotón en el fotograma 3. Al morir, el jinete sale despedido. Su celda es de 208 × 192, por la sombra de los colmillos.
- **Bruk:** `modelar_triceratops.py -- bruk` le pone al triceratops la cresta azul, la manta y a Bruk encima (`jinete.py`). Su retrato sale de `iconos_heroes.py`. Se ve igual en los tres rangos.
- **Ruk y sus lobos:** `modelar_lobo.py` crea el lobo y, con `-- ruk`, el mismo lobo vez y media más grande con Ruk encima (`jinete.py`). Los lobos llevan collar azul para distinguirlos como aliados. En el mapa antiguo no cambian. Con 8 GB de memoria, `renderizar.py` va mejor **de dos en dos** como mucho.
- **Gorak:** `modelar_gorak.py`. Mide unos 2,2 m y tiene la cabeza del mismo tamaño que los demás, para que el cuerpo parezca enorme. Golpea el suelo con el martillo a dos manos, en el fotograma 3. No añade ningún efecto visual nuevo.
- **Zara:** `modelar_zara.py`. Mide unos 2 m, con melena roja, capa azul y un bastón con una llama. La llama tiene su propio hueso: arde siempre hacia arriba, crece antes del golpe, sale hacia delante en el fotograma 3 y se apaga al morir. No añade ningún efecto visual nuevo.
- **Uma:** `modelar_uma.py`. Mide unos 2 m, con trenzas blancas, manto de plumas azules, vestido claro y un bastón curvo con hojas y una luz verde. El vestido claro y las plumas la distinguen del hechicero. La luz tiene su propio hueso, como la llama de Zara. No añade ningún efecto visual nuevo.
- **Rangos:** los mismos programas, con `rango2` o `rango3` detrás. El intermedio lleva hombreras de hueso y diadema con plumas; el avanzado, casco con cuernos, cresta y capa larga. El mamut gana placas de hueso y, al final, faldón azul y banderas. Se dibujan con `--sin-sombra`: usan la del básico.
- **Render de cada pareja:** unos 9 minutos en un portátil con 8 GB de memoria, de tres en tres.
- **En la escena:** ya se pueden construir los cinco campamentos.
- **Iconos y retratos de campamentos y tropas:** `iconos_campamentos.py` e `iconos_tropas.py` los sacan de los mismos modelos, vistos más de frente. Solo se usan en la escena nueva; el juego principal conserva los suyos. Los ojos y la boca de las tropas se añaden solo para el retrato. `iconos_fieras.py` hace los retratos de la hoguera, los dinosaurios y la Matriarca, que de momento es el velocirraptor con corona, cicatriz y collar. Los de héroes y lobos siguen siendo los antiguos.
- **Persecución, también en el juego principal:** una tropa que persigue a un enemigo ya no lo deja porque se aleje. Solo cambia si se le acerca otro. Los tiempos por oleada de la tabla de arriba son anteriores a este cambio.

### Tercera versión del mapa: 8 direcciones y más textura

- **Trazado nuevo:** todos los tramos van en una de las 8 direcciones.
- **Suelo:** ya no se renderiza en Blender. `modelar_mapa.py` lo pinta punto a punto en menos de un minuto. Las órdenes son `piezas` (árboles, plantas y rocas) y `mapa` (suelo, sombras, alturas y trazado). Lo dicho antes sobre los trozos de 6 GB ya no se aplica.
- **Piezas nuevas:** palmeras, helechos, arbustos, juncos, troncos, tocones y huesos.
- **Sombras:** van en `sombras.png` y se unen con las de las tropas.
- **Prueba automática:** las oleadas se juegan sin errores ni atascos. Sin tropas se pierde en la oleada 2, como antes. Con cuatro escuadrones de nivel 1, uno de cada tipo, se pierde en la cuarta. Los tiempos por oleada de la tabla de arriba son del mapa anterior.

### Segundo nivel: el valle nevado, con la base en alto

**Para jugarlo:** elegir «El valle nevado» en el menú del juego, o abrir `juego/nivel_nevado.tscn` en Godot y pulsar F6.

- **Trazado:** los enemigos llegan por la izquierda por tres senderos que cruzan un río helado. Dos se juntan en la rampa oeste y el otro sube por la rampa sur. El poblado está sobre una meseta de 3 metros, y cada rampa mide unas 12 casillas de ancho.
- **Programa:** `modelar_mapa.py` hace los dos mapas: `selva` y `nieve`. La escena nevada es la de la selva con otra carpeta y otro número de nivel.
- **`juego/terreno.gd`:** impide cruzar las paredes y busca el camino por las rampas. Solo actúa en los mapas con `paso.png`; la selva se juega igual que antes.
- **Tropas en lo alto:** disparan hacia abajo, pero no bajan a por un enemigo si para ello tienen que dar mucho rodeo.
- **Oleadas:** las mismas 10 y los mismos jefes que la selva, con 1,4 veces su vida: Cuerno Rojo tiene 1.120 y Sarka, 11.200.
- **Pruebas automáticas:** 96 recorridos alrededor de la base sin cruzar paredes ni atascarse. Sin mejorar nada, con cinco escuadrones, se pierde en la oleada 3. Con 14 escuadrones y todas las mejoras se superan las 10 oleadas, pero Sarka gana. Esa prueba no usa héroes ni poderes. **Hay que decidir si se suaviza.**
- **Héroes, en los dos mapas nuevos:** se ven con el dibujo nuevo, más grandes y con su color. Los cinco héroes y los lobos ya tienen el suyo. La estampida sigue con el antiguo.

### Pendiente para la fase 4

- **Edificios:** el aspecto de los niveles 2 y 3.
- **Mapas:** ninguno. El volcán es del modo antiguo y está abandonado.
- **Otros:** proyectiles, efectos de poderes, retratos con el color de la tribu y cambio definitivo del juego principal.
- **Por decidir:** si se reajusta el equilibrio al mapa grande y cómo se ve una tropa que queda detrás de un árbol. Aquí queda tapada.

## Fuentes

Consultadas el 28 de diciembre de 2026.

- Meshy: [términos de uso](https://www.meshy.ai/terms-of-use), [planes](https://meshy.ai/pricing), [créditos en la web](https://docs.meshy.ai/webapp/pricing), [créditos por API](https://docs.meshy.ai/en/api/pricing), [MCP](https://docs.meshy.ai/en/api/remote-mcp) y [esqueletos](https://docs.meshy.ai/en/api/v2/rigging).
- Licencia: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es).
- Blender: [MCP de la comunidad](https://github.com/ahujasid/mcp-for-blender).
