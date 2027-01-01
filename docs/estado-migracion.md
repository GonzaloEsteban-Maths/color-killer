# Estado de la migración a Unity

Actualízalo cada vez que se termine algo. Última revisión: 1 de enero de 2027.

## Decidido

- El juego pasa de Godot a **Unity 6.7** (instalada: 6000.7.1f1). Todos deben usar la misma versión.
- **Todo en 3D:** unidades, edificios y mapas. La cámara sigue inclinada 45°.
- Las reglas no cambian: son las de `Spec.md` y `docs/valores-del-juego.md`.
- Se abandonan el modo visto desde arriba y el mapa del volcán, que era suyo.

## Dónde está lo de antes

- **Juego completo:** `copia_godot/primal-defense-godot-2027-01-01.zip`. Para jugarlo, descomprímelo **fuera de esta carpeta** y abre su `project.godot` con Godot 4.8. Lleva también los mapas y los sprites dibujados. La última versión de sus documentos está en `referencia_godot/docs/`.
- **Historial:** las versiones anteriores siguen en GitHub.
- **Código para consultar:** `referencia_godot/`. No se ejecuta ni se mejora. Se borra cuando Unity haga todo lo que hacía.

## Qué está hecho

| Parte | Estado |
|---|---|
| Guerrero de maza 1 | Modelo, esqueleto y cámara hechos. Animación hecha, **pendiente de que una persona la apruebe**. Faltan color y mapas, y llevarlo a Unity. Ver `disenos/migracion/guerrero_maza_1/ficha.md` |
| Triceratops (el otro piloto) | Sin empezar |
| Resto de unidades y edificios | Sin empezar. Sus modelos de Blender están en `disenos/modelos/` |
| Proyecto de Unity | Sin crear |
| Reglas, mapas, interfaz, sonido y efectos | Sin empezar |

## Orden propuesto

Es una propuesta: confírmala antes de empezar.

1. Terminar el guerrero de maza 1 y verlo en Unity.
2. Crear el proyecto de Unity con una escena de prueba: suelo, cámara a 45°, luz y el guerrero andando.
3. Comprobar cuanto antes la fluidez con 100, 250 y 500 unidades. En Godot, con 500 el límite era calcular la pelea, no dibujarla.
4. Pelea mínima: guerreros contra velocirraptores y la hoguera, con figuras provisionales donde falte el modelo.
5. El mapa de la selva, con sus mesetas y rampas.
6. Economía, chozas, órdenes y formaciones.
7. Las diez oleadas, los jefes y las bendiciones.
8. Madera, murallas y torretas.
9. Interfaz, menús, sonido, efectos y mural final.
10. Selva 2 y el valle nevado.

Los modelos avanzan a la vez, en el orden de `skills/migrar-unidad-3d-unity/SKILL.md`.

## Por decidir

Además de lo pendiente de `Spec.md`:

- [ ] En qué carpeta va el proyecto de Unity y qué archivos se comparten.
- [ ] Cómo se guardan los archivos grandes, porque GitHub no admite los de más de 100 MB.
- [ ] Si vale el premio por adelantar oleadas de `Spec.md` o el del código. Ver «Diferencias sin resolver» en `docs/valores-del-juego.md`.
