# Versión de Godot: solo para consultar

Aquí está el código del juego antes de pasar a Unity. **No se ejecuta, no se mejora y no se arregla:** le faltan los dibujos. El juego completo está en `copia_godot/`.

| Carpeta | Qué hay |
|---|---|
| `juego/` | El código. Las reglas de la pelea están sobre todo en `unidad.gd`, `movimiento.gd`, `terreno.gd` y `nivel_oblicuo.gd` |
| `mapas/` | Los datos de la selva, Selva 2 y el valle nevado, sin los dibujos |
| `herramientas/` | Las pruebas. Dicen qué tenía que cumplir cada parte: sirven de lista para comprobar la de Unity |
| `audit/` | El robot que jugaba solo para medir la dificultad |
| `docs/` | Los documentos de entonces. `guia-del-codigo.md` explica dónde está cada cosa |

Las rutas de esos documentos y del código son las de antes: `juego/unidad.gd` es ahora `referencia_godot/juego/unidad.gd`. **Las normas de esos documentos ya no mandan:** mandan `AGENTS.md` y `Spec.md`, en la carpeta principal.
