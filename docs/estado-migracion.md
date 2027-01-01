# Estado de la migración a Unity

Actualízalo cada vez que se termine algo. Última revisión: 1 de enero de 2027.

## Decidido

- El juego pasa de Godot a **Unity 6.7** (instalada: 6000.7.1f1). Todos deben usar la misma versión.
- **Todo en 3D:** unidades, edificios y mapas. La cámara sigue inclinada 45°.
- **Los guerreros se hacen con Meshy** (1 de enero de 2027). El piloto hecho a mano en Blender se ha retirado.
- **Los modelos de Meshy se pueden publicar aquí:** con un plan de pago son de quien los crea (condiciones del 1 de enero de 2027). Con el plan gratis habría que citar a Meshy.
- **Todos los diseños antiguos están solo en `copia_godot/`**, también la interfaz, las pinturas, el menú, las letras y la paleta. El estilo que describe `Spec.md` no cambia: se traen del zip cuando haga falta.
- Las reglas no cambian: son las de `Spec.md` y `docs/valores-del-juego.md`.
- Se abandonan el modo visto desde arriba y el mapa del volcán, que era suyo.

## Dónde está lo de antes

- **Juego completo:** `copia_godot/primal-defense-godot-2027-01-01.zip`. Para jugarlo, descomprímelo **fuera de esta carpeta** y abre su `project.godot` con Godot 4.8. Lleva también los mapas y los sprites dibujados. La última versión de sus documentos está en `referencia_godot/docs/`.
- **Piloto del guerrero hecho a mano:** `copia_godot/primal-defense-piloto-guerrero-2027-01-01.zip`, con modelo, esqueleto, animaciones y vídeo. Va aparte porque junto con el otro pasaría de los 100 MB que admite GitHub.
- **Historial:** las versiones anteriores siguen en GitHub.
- **Código para consultar:** `referencia_godot/`. No se ejecuta ni se mejora. Se borra cuando Unity haga todo lo que hacía.

## Qué está hecho

| Parte | Estado |
|---|---|
| Guerreros | En marcha con Meshy. El guerrero y su maza, por separado, están en `unity/Assets/Modelos/`, sin esqueleto ni animaciones |
| Velocirraptor y gallimimus | **Con esqueleto y cuatro animaciones** (Idle, Run, Attack y Death). Del raptor hay dos versiones para comparar: con esqueleto hecho de cero y con el de Meshy más mandíbula. Se ven en `Assets/Escenas/CompararEsqueletos.unity` (menú **Primal Defense > Comparar esqueletos**). Falta elegir una y ponerla en su prefab |
| Resto de unidades y edificios | El lancero (sin lanza) y un triceratops de Meshy en `unity/Assets/Modelos/`, sin esqueleto ni animaciones. Lo demás, sin empezar |
| Proyecto de Unity | Creado en `unity/`, con URP y sin conectar a la nube de Unity. Escena de prueba `Assets/Escenas/Prueba.unity`: suelo, sol, cámara a 45° y los seis modelos a tamaño real, quietos |
| Reglas, mapas, interfaz, sonido y efectos | Sin empezar |

## Orden propuesto

Es una propuesta: confírmala antes de empezar.

1. Terminar el guerrero de maza 1 con Meshy y verlo en Unity.
2. Crear el proyecto de Unity con una escena de prueba: suelo, cámara a 45°, luz y el guerrero andando.
3. Comprobar cuanto antes la fluidez con 100, 250 y 500 unidades. En Godot, con 500 el límite era calcular la pelea, no dibujarla.
4. Pelea mínima: guerreros contra velocirraptores y la hoguera, con figuras provisionales donde falte el modelo.
5. El mapa de la selva, con sus mesetas y rampas.
6. Economía, chozas, órdenes y formaciones.
7. Las diez oleadas, los jefes y las bendiciones.
8. Madera, murallas y torretas.
9. Interfaz, menús, sonido, efectos y mural final.
10. Selva 2 y el valle nevado.

Los modelos avanzan a la vez: guerreros, resto de tropas, dinosaurios y lobo, jinetes, héroes y jefes, y edificios.

## Por decidir

Además de lo pendiente de `Spec.md`:

- [ ] Si se corrige el color del triceratops de Meshy: es azul, que es solo de la tribu, y `Spec.md` lo pide malva con la cresta roja.
- [ ] Cómo se trabaja con Meshy: si crea las unidades enteras o solo las anima, y cómo se comprueba que se siguen reconociendo.
- [ ] Con qué esqueleto se queda el raptor: el hecho de cero (27 huesos) o el de Meshy con mandíbula (63, con dedos). Al elegir, borrar el otro FBX y la escena de comparar.
- [ ] Cuánto mide el gallimimus. Ahora 5,5 m de largo, provisional.
- [ ] Cómo se guardan los archivos grandes, porque GitHub no admite los de más de 100 MB.
- [ ] Si vale el premio por adelantar oleadas de `Spec.md` o el del código. Ver «Diferencias sin resolver» en `docs/valores-del-juego.md`.
