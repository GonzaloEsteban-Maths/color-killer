# Estado de la migración a Unity

Actualízalo cada vez que se termine algo. Última revisión: 2 de enero de 2027.

## Decidido

- El juego pasa de Godot a **Unity 6.7** (instalada: 6000.7.1f1). Todos deben usar la misma versión.
- **Todo en 3D:** unidades, edificios y mapas. La cámara sigue inclinada 45°.
- **Los modelos se crean con Meshy** (1 de enero de 2027). Blender se usa para esqueletos y animaciones.
- **Los modelos de Meshy se pueden publicar aquí:** con un plan de pago son de quien los crea (condiciones del 1 de enero de 2027). Con el plan gratis habría que citar a Meshy.
- **Todos los diseños antiguos están solo en `copia_godot/`**, también la interfaz, las pinturas, el menú, las letras y la paleta. El estilo que describe `Spec.md` no cambia: se traen del zip cuando haga falta.
- Las reglas no cambian: son las de `Spec.md` y `docs/valores-del-juego.md`.
- Se abandonan el modo visto desde arriba y el mapa del volcán, que era suyo.

## Dónde está lo de antes

- **Juego completo:** `copia_godot/primal-defense-godot-2027-01-01.zip`. Para jugarlo, descomprímelo **fuera de esta carpeta** y abre su `project.godot` con Godot 4.8. Lleva también los mapas y los sprites dibujados. La última versión de sus documentos está en `referencia_godot/docs/`.
- **Piloto del guerrero hecho a mano, retirado:** `copia_godot/primal-defense-piloto-guerrero-2027-01-01.zip`.
- **Historial:** las versiones anteriores siguen en GitHub.
- **Código para consultar:** `referencia_godot/`. No se ejecuta ni se mejora. Se borra cuando Unity haga todo lo que hacía.

## Qué está hecho

| Parte | Estado |
|---|---|
| Guerrero con maza | **Con esqueleto de Meshy y cuatro animaciones**, y la maza en las dos manos. Su prefab ya las usa. Falta que la persona lo apruebe. Se ve también en el comparador |
| Primera escena de combate | `Assets/Escenas/Combate.unity`, menú **Primal Defense > Combate**. Guerreros contra velocirraptores: 10 contra 15, 40 contra 60 y 200 contra 300. Las reglas están en `Codigo/Pelea/Pelea.cs`, a 60 pasos por segundo y separadas del dibujo. **Sin** hoguera, órdenes, economía, sonido ni mapa: el suelo es provisional. Falta que la persona la apruebe |
| Primeros efectos | Golpes, sangre y muerte de estas dos unidades, con el gestor único. Ver `docs/efectos-visuales.md` |
| Velocirraptor, gallimimus y triceratops | **Con esqueleto y cuatro animaciones** (Idle, Run, Attack y Death). El raptor se queda con el esqueleto de Meshy más mandíbula, decidido por la persona el 2 de enero de 2027. **Los prefabs de los tres ya las usan**. El triceratops anda con la animación de cuatro patas de Meshy, con el apoyo de los pies corregido. Se ven en `Assets/Escenas/CompararEsqueletos.unity` (menú **Primal Defense > Comparar esqueletos**). El método está en `.claude/skills/animar-esqueletos/` |
| Resto de unidades y edificios | El lancero de Meshy (sin lanza) en `unity/Assets/Modelos/`, sin esqueleto ni animaciones. Lo demás, sin empezar |
| Proyecto de Unity | Creado en `unity/`, con URP y sin conectar a la nube de Unity. Escena de prueba `Assets/Escenas/Prueba.unity`: suelo, sol, cámara a 45° y los seis modelos a tamaño real. Los tres dinosaurios y el guerrero respiran; el lancero está quieto |
| Mapa principal | **Dos candidatos, ninguno elegido:** Los Siete Tocones y La Boca de la Marea. Cada uno tiene su diseño en `docs/mapas/` y su versión en bloques grises, hecha con Blender, en `arte/mapas/`. Sus reglas nuevas no están aprobadas ni en `Spec.md`. **Falta** que la persona los revise, traerlos a Unity y probar si divierten |
| Prueba jugable de Los Siete Tocones | `Assets/Escenas/Prueba_los-siete-tocones.unity`, menú **Primal Defense > Probar Los Siete Tocones**. En bloques grises: cámara, escuadrones, seis oleadas, torres, victoria y derrota, con bases y rutas leídas del JSON. El código está en `Codigo/SieteTocones/`, aparte del juego. De lejos usa copias ligeras de los modelos (`lejos_*.asset`), que se rehacen con **Rehacer prueba de Los Siete Tocones** si cambia un modelo. Con 1000 unidades andando y animadas, unos 175 FPS a 1920×1080 en un portátil con Intel Core Ultra 7 255H y gráfica Arc 140T, a batería. **Falta** que la persona la juegue y decida; los números de oleadas y torres son provisionales |
| Prueba jugable de La Boca de la Marea | `Assets/Escenas/Prueba_la-boca-de-la-marea.unity`, menú **Primal Defense > Prueba La Boca de la Marea**. En bloques grises a 1 u = 1 m, con bases, rutas, zonas, recursos y monolitos leídos del JSON. Cámara RTS 45°, selección con clic/recuadro, órdenes y formaciones en marcha (se comprimen en pasos estrechos y se recomponen), botón manual **Bajamar/Pleamar** (cambia navegación, destruye torres en arena baja y empuja tropas atrapadas con daño leve), oleadas de raptor/gallimimus/triceratops, torre básica, Gran Hoguera, victoria/derrota y bloque de referencia de Sarka. Código en `Codigo/PruebaMapa/`, aparte del juego. Medido suelto (1920×1080, Intel Core Ultra 7 255H, Arc 140T, a batería, **animadas**): 100 u. = 189,7 FPS, 500 u. = 55,3 FPS, 1000 u. = 28,1 FPS. **Falta** que la persona la pruebe y decida sobre los problemas detectados en el mapa (Nido 2 sobre ruta Este, rampas visuales oscuras) |
| Resto de reglas, los mapas de Godot, interfaz, sonido y efectos | Sin empezar |

**Fluidez de la escena de combate** (2 de enero de 2027, 1920×1080, Intel Arc 140T, **con batería**): 100 unidades, unas 200 imágenes por segundo; 500 unidades, de 75 a 86. Con el editor de Unity trabajando a la vez, 500 bajaban a 55. Falta repetirla con el cargador.

## Orden propuesto

Es una propuesta: confírmala antes de empezar.

1. ~~Dar esqueleto y animaciones al guerrero de maza 1.~~ Hecho.
2. ~~Comprobar la fluidez con 100 y 500 unidades.~~ Hecho con batería; falta con el cargador.
3. Pelea mínima: guerreros contra velocirraptores, hecha. Falta la hoguera.
4. El mapa de la selva, con sus mesetas y rampas.
5. Economía, chozas, órdenes y formaciones.
6. Las diez oleadas, los jefes y las bendiciones.
7. Madera, murallas y torretas.
8. Interfaz, menús, sonido, efectos y mural final.
9. Selva 2 y el valle nevado.

Los modelos avanzan a la vez: guerreros, resto de tropas, dinosaurios y lobo, jinetes, héroes y jefes, y edificios.

## Pasos para el siguiente enemigo

Son los que se siguieron con el raptor y el guerrero. Después del segundo enemigo se decide si se hace una skill, sobre todo con los pasos 5 a 12.

| Paso | ¿Se repetirá? |
|---|---|
| 1. Leer sus reglas en `Spec.md`, los valores y Godot | Sí |
| 2. Aprobar las fichas de efectos y el gasto de Meshy | Sí |
| 3. Conseguir esqueleto y animaciones | En parte: raptor, gallimimus y triceratops ya los tienen |
| 4. Animar, medir y mirar las fotos | En parte: igual que el anterior |
| 5. Importar, crear el prefab y revisarlo en el comparador | Sí |
| 6. Escribir su ficha de números en `Pelea.cs` | Sí |
| 7. Programar lo propio de su especie. Antes, leer el final de `combate-enemigos.md` | Sí, pero distinto cada vez |
| 8. Ajustar el ritmo del ataque, la carrera, la caída y la barra | Sí |
| 9. Añadir su golpe a las fichas de efectos | Sí |
| 10. Simular peleas sin dibujo: quién gana, atascos y resultado repetible | Sí |
| 11. Mirar fotos de cerca y a distancia normal, y retocar | Sí |
| 12. Medir con 100 y 500, con y sin efectos | Sí |
| 13. Apuntarlo, que la persona lo pruebe y guardar | Sí |

## Por decidir

Además de lo pendiente de `Spec.md`:

- [ ] Qué mapa principal se hace, Los Siete Tocones o La Boca de la Marea, o si se hacen los dos. Y si va antes que la selva del «Orden propuesto». Las demás dudas están en el documento de cada mapa.
- [ ] Si se corrige el color del triceratops de Meshy: es azul, que es solo de la tribu, y `Spec.md` lo pide malva con la cresta roja.
- [ ] Cómo se trabaja con Meshy: si crea las unidades enteras o solo las anima, y cómo se comprueba que se siguen reconociendo.
- [ ] Cuánto mide el gallimimus. Ahora 5,5 m de largo, provisional.
- [ ] Cómo se guardan los archivos grandes, porque GitHub no admite los de más de 100 MB.
- [ ] Si vale el premio por adelantar oleadas de `Spec.md` o el del código. Ver «Diferencias sin resolver» en `docs/valores-del-juego.md`.
