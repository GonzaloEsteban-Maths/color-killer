---
name: crear-unidad-primal-defense
description: Diseña, modela en Blender, anima e integra tropas, héroes y enemigos del RTS Primal Defense en Godot. Úsala también para retocar su silueta, ataque, retrato o efectos y probarlos en el campo de batalla.
---

# Crear unidades de Primal Defense

Trabaja desde la raíz de color-killer. Lee AGENTS.md y las secciones pertinentes de Spec.md, incluida «Identidad visual». Sigue el flujo del proyecto con `node tareas actualizar`. Si hay un conflicto, avisa al arquitecto a través del usuario y no intentes resolverlo. No compartas cambios pendientes para desbloquear la actualización.

## Del concepto al prototipo

- Distingue una petición de ideas, un modelo para revisar y una incorporación a las oleadas o al sistema de compras. Implementa el alcance pedido. Pregunta por decisiones pendientes que lo condicionen. Para un ensayo identifica las cifras provisionales y deja intacta la progresión.
- Define qué hará distinto en combate, cómo podrá responder el jugador y qué gesto anticipará el ataque. Diseña una silueta legible al zoom normal, también en reposo y de perfil. El dilofosaurio comparte esqueleto con el raptor, pero el cuello, la gola, la vela dorsal y la cola permiten reconocerlo antes de disparar.
- Para efectos nuevos presenta la ficha y las opciones de docs/como-anadir-efectos.md antes de programarlos. Espera aprobación explícita. Avanza en el modelo mientras tanto. Las decisiones del dilofosaurio sobre color, daño o pruebas de rendimiento son específicas de esa unidad.

## Modelo, dibujos y retrato

Busca en disenos/modelos/ el generador y la ficha JSON de una unidad de anatomía similar. Reutiliza taller.py, paleta.json y el lápiz rupestre donde corresponda. Si compartes generador, aísla los cambios de geometría, materiales y posturas tras la opción de la nueva unidad. Conserva los originales. Usa nombres de código en español sin tildes ni eñes.

En la ficha revisa escala, celda, apoyo, direcciones y animaciones. Comprueba reposo, caminar, atacar, dano y morir según el modelo. Sincroniza el gesto con FOTOGRAMA_GOLPE de juego/unidad.gd. Para cambiar el tamaño vuelve a renderizar. Si se corta el cuerpo o la sombra, ajusta celda y apoyo y regenera todas las hojas afectadas.

Ejemplo reproducible del dilofosaurio en PowerShell. Adapta el generador, argumentos y destino a la unidad. Localiza Blender y Godot 4.8 estable normal si no están en PATH. Para una revisión parcial de dibujo usa un destino temporal separado y las opciones --solo y --direccion de renderizar.py. Si falla la GPU, el renderizador del proyecto admite `$env:RENDER_CPU='1'` en esa sesión.

```powershell
blender -b --factory-startup --python-exit-code 1 -P disenos/modelos/modelar_raptor.py -- dilofosaurio
blender -b --factory-startup --python-exit-code 1 -P disenos/modelos/renderizar.py -- disenos/modelos/dilofosaurio.json disenos/unidades/dilofosaurio --final
blender -b --factory-startup --python-exit-code 1 -P disenos/modelos/iconos_fieras.py -- dilofosaurio
node skills/crear-unidad-primal-defense/scripts/comprobar-hojas.mjs dilofosaurio
godot --headless --path . --import
```

Comprueba el resultado de cada comando antes del siguiente. El comprobador lee la ficha, datos.json y las dimensiones de los PNG estándar con sombras. Revisa aparte los avisos de recorte de Blender y mira las imágenes. Para tropas y héroes usa sus generadores de iconos y retratos. Actualiza la figura de mural.png mediante disenos/pinturas/generar_pinturas.js y conserva los .import y .uid de Godot.

## Integración según el papel

- Revisa TIPOS y _cargar_dibujos en juego/unidad.gd, FIGURAS, RADIOS, ALTOS, precarga y retratos en juego/nivel_oblicuo.gd y el panel de juego/interfaz.gd. El número de columnas de cada acción debe coincidir con la ficha. Comprueba selección, barra de vida, sombra, suelo y choque.
- Enemigo. Decide si necesita tipo propio o una variante con aspecto. Usa juego/desarrollador.gd para ensayos sin alterar las oleadas. Si se pidió incorporarlo a la campaña, revisa manadas_selva.gd, el plan del valle, los anuncios y el recuento en relato.gd y mural.gd.
- Tropa o héroe. Revisa FILAS de formaciones.gd, escuadrones, órdenes y desbloqueos. Las compras van en el menú del mapa. Los héroes se consiguen por carta. Comprueba que coincidan los índices de iconos, retratos, botones y bendiciones.
- Tirador. Distingue daño directo de estados persistentes. Para el disparo estándar el daño se aplica al soltarlo y la respuesta visual espera la llegada. Usa el motor compartido de proyectiles. Si añades una fila, comprueba generar_proyectiles.js, VUELO y las dimensiones en proyectiles.gdshader. Ajusta la salida al arma o boca en las ocho direcciones. Si hay estela aprobada, sincronízala con la misma altura, curva y duración. Registra los efectos en FICHAS, AVISOS y APROBADOS. Sigue las pruebas y documentación de AGENTS.md.

## Prueba y entrega

Prueba en los mapas RTS pertinentes. Para una captura coloca dos rivales en un tramo transitable lejos de la hoguera, orientados entre sí. Verifica quién recibe el golpe, la vida antes y después, el intervalo entre dos ataques y la ausencia de daño duplicado al impactar. Comprueba el zoom normal y usa un acercamiento entero para detalles. Si se pide imagen, entrega una captura real de Godot.

Pasa las pruebas exigidas por AGENTS.md y añade una comprobación de la mecánica nueva cuando proceda. Distingue los fallos comprobados de los supuestos. Explica en español sencillo qué se ve, dónde probarlo y qué decisiones faltan. Pide al jugador que lo pruebe antes de compartir. Usa solo el comando de guardado del proyecto cuando corresponda y comprueba su resultado.
