# Migración visual: sprites 2D en 8 direcciones, creados desde modelos 3D

Fases 1 y 2: propuesta y primera prueba. Versión 3, del 28 de diciembre de 2026. Sustituye a la primera, que proponía pasar el juego a 3D.

**En una frase:** el juego sigue en 2D con píxel art. El 3D es solo un taller: se modela en Meshy o Blender, se fotografía cada postura desde 8 lados y el juego usa esas imágenes.

## Estado

| Fase | Situación |
|---|---|
| 1. Análisis | Terminada. Todas las preguntas tienen respuesta |
| 2. Primer sprite | **Hecha. Acabado elegido: A, píxel art marcado.** Ver el apartado 10 |
| 3. Nivel de prueba | Sin empezar |
| 4. Resto del juego | Sin empezar |

### Herramientas

Comprobado el 28 de diciembre de 2026. Es más reciente que lo que dicen los apartados siguientes sobre Blender y Meshy, y resuelve la pregunta C.

| Herramienta | Situación |
|---|---|
| Blender | **5.3.1 instalado** con winget en Windows 11. Se usa por línea de comandos, sin su MCP. No está en el PATH |
| Prueba de Blender | **Superada:** figura sencilla en 8 direcciones de 96 × 96, con fondo transparente y cámara ortográfica a 45°, sin abrir la interfaz. Tardó 7 segundos |
| MCP de Meshy | Servidor remoto oficial **registrado** en Claude Code. **Falta iniciar sesión** |

Plan gratis de Meshy:

- **Generar por MCP: sí.** Gasta los mismos 100 créditos al mes que la web ([MCP remoto](https://docs.meshy.ai/en/api/remote-mcp), [créditos](https://help.meshy.ai/en/articles/9991982-can-i-get-free-credits)).
- **Descargar lo generado por MCP: en principio, no.** La [página del MCP](https://www.meshy.ai/mcp) exige un plan de pago o descargas adicionales. La documentación técnica solo dice que depende del plan.
- **Descargas incluidas:** 10 al mes, solo de modelos Meshy 6 Lite sin textura ([plan gratis](https://help.meshy.ai/en/articles/15696428-what-is-included-on-the-free-plan)). Los colores habría que ponerlos en Blender.

No ha hecho falta para la fase 2. Si se usa más adelante, falta iniciar sesión; para descargar, la vía segura parece su web.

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
| 12 | El Spec dejará de exigir que el mapa se vea entero. Aprobado, pero todavía sin escribir: en la fase 2 no se toca el Spec |
| 13 | Se renderizan las 8 direcciones, sin espejar |
| 14 | Blender se usa por línea de comandos. Ya está instalado |
| 15 | Ptero-Bot y `factory v.2` se quedan como están por ahora |
| 16 | El guerrero de prueba se hace directamente en Blender, sin Meshy |
| 17 | Acabado **A, píxel art marcado**: colores contados, bordes nítidos y contorno |
| 18 | El guerrero lleva la maza apoyada en el hombro derecho |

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

### Qué cambia en `Spec.md`

No se ha modificado. La identidad visual sigue siendo válida casi entera. Habría que actualizar:

- «El mapa se ve entero en la pantalla» y reconocer las siluetas «con el mapa entero a la vista».
- La medida de 3 × 3 casillas de los campamentos.
- La propuesta de sacar 3 direcciones en espejo.
- Los pendientes que ya tienen respuesta: ángulo, color de la tribu, tamaños y barrancos.

`AGENTS.md` dice que los PNG de `disenos/` los crean los programas `generar_*.js`. Habrá que añadir el programa de Blender cuando exista.

## 4. Especificación de los sprites

### Escala y cámara del render

| Parámetro | Valor |
|---|---|
| Resolución | 24 píxeles por metro. Una casilla es 1 m |
| Relación con las reglas | 2 píxeles de dibujo por cada píxel del mapa de 960 × 540 |
| Tamaño del mapa dibujado | 1920 × 1080, el mismo que ya tiene la selva |
| Tipo de cámara | Ortográfica, sin perspectiva |
| Inclinación | **45°** respecto al suelo |
| Direcciones | 8, girando el modelo de 45 en 45 grados |
| Sol | Fijo, arriba a la izquierda. Sombra abajo a la derecha |

Con 45°, una persona robusta de 1,8 m mide unos 44 píxeles. Se ve bien la cara delantera sin perder la parte de arriba. En la fase 2 se compararon 40°, 45° y 50°: se parecen mucho y se fijó 45°. Ya no se cambia.

### Tamaños

La celda es el recuadro de cada fotograma. Incluye espacio para armas, saltos y colas.

| Elemento | Medida real | Celda |
|---|---|---:|
| Tropa humana y héroe a pie | 1,8 m de alto | 128 × 128 (en 96 se cortaba la sombra) |
| Lobo | 1,6 m de largo | 96 × 96 |
| Gorak, más corpulento | 2,3 m de alto | 128 × 128 |
| Compsognathus* | 1,2 m de largo | 64 × 64 |
| Velocirraptor | 3 m con cola | 128 × 128 |
| Triceratops, mamut y Matriarca | 4,5-5 m de largo | 192 × 192 |
| Ruk y Bruk, con montura | 2-5 m de largo | 192 × 192 |
| Campamento | 4 × 4 m, hasta 3 m de alto | 128 × 160 |
| Gran hoguera | 6 m de ancho | 192 × 192 |
| Árbol | 4-6 m de alto | 128 × 160 |

*En el Spec, pero todavía no en el juego.

Los pies caen siempre en el mismo punto de la celda. En la del guerrero, de 128, es el (58, 88). Si se mueve, la unidad parece dar saltos.

### Fotogramas por animación

| Animación | Fotogramas | Velocidad | Nota |
|---|---:|---:|---|
| Reposo | 4 | 4 por segundo | Nueva: hoy no existe |
| Caminar | 8 | 10 por segundo | Hoy tiene 6 |
| Atacar | **6** | **10 por segundo** | **No cambiar:** el golpe llega en el fotograma 3 y marca el ritmo del combate |
| Daño | 3 | 10 por segundo | Igual que ahora |
| Morir | 6 | 5 por segundo | Igual que ahora |

Son 27 fotogramas por dirección y **216 por unidad**. Los campamentos necesitan un solo dibujo por nivel. La hoguera conserva sus 3 estados de 6 fotogramas. Ninguno necesita direcciones.

### Colores

- **Paleta común de 48 colores** para unidades, edificios y terreno de la selva.
- **Hasta 24 por unidad**, 32 por edificio y 32 para el terreno. Los sprites actuales usan más de lo que parece: 101 el guerrero y 170 el mamut.
- Tres tonos por material: sombra, medio y luz. Sin degradados suaves.
- Contorno exterior de 1 píxel, oscuro y teñido del color vecino. Nunca negro puro.
- Cada píxel es opaco o transparente. Las sombras del suelo son la única excepción.

### Organización de las hojas

Una carpeta por unidad y un PNG por animación:

```
disenos/unidades/guerrero_maza_1/
  reposo.png     384 × 768
  caminar.png    768 × 768
  atacar.png     576 × 768
  dano.png       288 × 768
  morir.png      576 × 768
  sombra_*.png   la misma cuadrícula, una por animación
  datos.json     celda, punto de los pies y velocidades
```

- **Columnas:** fotogramas. **Filas:** direcciones, siempre en este orden: sur, suroeste, oeste, noroeste, norte, noreste, este y sureste.
- **Sombra aparte:** así una sombra nunca tapa a otra unidad.
- **Rangos:** `_1`, `_2` y `_3`, como ahora. Se reutilizan modelo y animaciones, y cambian los accesorios.
- Ninguna hoja pasa de 1536 × 1536.
- Los modelos y programas van en una carpeta que Godot ignore, con un archivo `.gdignore`.

**Memoria:** una tropa ocupa unos 8 MB por rango y un animal grande unos 30 MB, sin sombras. Todo cargado a la vez serían unos 350 MB. Se cargará solo lo que use la partida y se recortarán las celdas donde sobre espacio.

### Zoom

En cada nivel, un píxel del dibujo ocupa exactamente 1, 2 o 3 píxeles de la pantalla. Así todos salen iguales.

| Ventana | Nivel 1: persona de 44 px | Nivel 2: persona de 88 px |
|---|---:|---:|
| 1366 × 768 | 53 % del ancho del mapa | 27 % |
| 1920 × 1080 | 75 % | 38 % |
| 2560 × 1440 | 100 % | 50 % |
| 3840 × 2160 | El mapa no llena la vista | 75 % |

- El nivel 1 es el normal hasta 1440 píxeles de alto. En 4K se empieza en el 2.
- Hay un nivel 3 para ver detalles.
- **No habrá vista del mapa completo en pantallas de 1080 o menos.** Exigiría reducir los dibujos y deformarlos. Si se echa de menos, la solución limpia es un minimapa.
- La cámara se moverá por píxeles enteros, para que la imagen no tiemble.
- Los mapas dejarán de suavizarse, como se hace hoy con la selva.
- El panel mantiene su tamaño actual y no depende de este zoom.

## 5. Guía de estilo

### Paleta

El mapa actual tiene un color medio muy oscuro (`#4A432C`). Se suben la tierra y el musgo; los senderos ya son claros y se quedan casi igual.

| Uso | Sombra | Medio | Luz |
|---|---|---|---|
| Tierra | `#3D3022` | `#5C4A33` | `#7A6446` |
| Musgo | `#454D20` | `#6B7333` | `#979A4C` |
| Senderos | `#6B5236` | `#937551` | `#B5946C` |
| Roca | `#4B4036` | `#7D6E5E` | `#A89783` |
| Follaje | `#26371F` | `#4A6130` | `#7A8F46` |
| Agua | `#1D3F48` | `#33707A` | `#7FB5AE` |
| Madera y cuero | `#3E2820` | `#74492F` | `#A87648` |
| Hueso y colmillo | `#8F7F62` | `#CDBD98` | `#F0E6C8` |
| Piel humana | `#7E4838` | `#B97850` | `#E0A878` |
| **Tribu: azul claro** | `#2F6FC4` | `#4F92DC` | `#8CC8F5` |
| **Raptores: rojo** | `#6E2028` | `#C2402E` | `#F08A3C` |
| Triceratops: malva, con rojo en la cresta | `#3F3C60` | `#6E6A94` | `#A29CC0` |
| Fuego | `#D9481F` | `#FF942E` | `#FFE27A` |
| Magia | `#2C8C7C` | `#49C9AE` | `#A6FFDC` |

Son 42 colores. Los 6 restantes se reservan para contornos y casos especiales.

- **Azul:** pintura de guerra, telas y plumas, en un 15-25 % de cada tropa. En la parte de arriba manda `#8CC8F5`, que contrasta con todos los suelos (de 2,4 a 4,7).
- **Rojo:** el tono medio tiene casi la misma claridad que el suelo (de 1,0 a 1,6). Los raptores necesitan lomo naranja y contorno oscuro para distinguirse.
- El rojo desaparece de banderas y tiendas de la tribu, incluida la de los lanceros.

### Luz, formas y terreno

- Un solo sol cálido y sombras frías, iguales en todo. Las sombras son más largas cuanto más alto es el objeto.
- Siluetas gruesas: se exageran armas, hombros, cuernos y colmillos, pero no la cabeza.
- Guerrero: maza enorme. Lancero: lanza larga. Lanzapiedras: roca al hombro. Hechicero: tocado de cuernos y bastón.
- Materiales: piel, tronco, cuerda, piedra, hueso y colmillo. Nada medieval ni industrial.
- El suelo es tranquilo, con bordes irregulares y sin cuadrícula visible.
- Los barrancos se dibujan lejos de los senderos, porque las unidades pueden cruzarlos.
- Árboles y rocas grandes son sprites sueltos, para que una tropa pueda quedar detrás. Si queda oculta, se marca su silueta.
- Todos los diseños son propios. No se usan imágenes de otros juegos como entrada para Meshy.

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
| `disenos/menu/letra/FingerPaint-Regular.ttf` | Tipografía Finger Paint | OFL, incluida en `OFL.txt` | `juego/menu.gd` |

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

### Valores reales

| Parámetro | Valor |
|---|---|
| Escala y cámara | 24 píxeles por metro, ortográfica, 45° |
| Celda y apoyo | 128 × 128, pies en (58, 88) |
| Fotogramas | Reposo 4, caminar 8, atacar 6, en 8 direcciones: 144 dibujos |
| Golpe | Fotograma 3 a 10 por segundo, como en el juego |
| Fragmento de selva | 1480 × 960 píxeles, con 92 árboles y rocas. Más grande que lo previsto, para llenar la pantalla |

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

### Pendiente antes de la fase 3

- Faltan las animaciones de daño y muerte; no entraban en esta prueba.
- El guerrero atraviesa rocas y paredes: la escena solo sirve para juzgar el aspecto.

## Fuentes

Consultadas el 28 de diciembre de 2026.

- Meshy: [términos de uso](https://www.meshy.ai/terms-of-use), [planes](https://meshy.ai/pricing), [créditos en la web](https://docs.meshy.ai/webapp/pricing), [créditos por API](https://docs.meshy.ai/en/api/pricing), [MCP](https://docs.meshy.ai/en/api/remote-mcp) y [esqueletos](https://docs.meshy.ai/en/api/v2/rigging).
- Licencia: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es).
- Blender: [MCP de la comunidad](https://github.com/ahujasid/mcp-for-blender).
