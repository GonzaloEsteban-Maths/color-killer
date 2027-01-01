# Modelos hechos con Meshy

Bajados de la cuenta de Meshy el 1 de enero de 2027. Cada carpeta lleva el modelo en FBX, su textura en PNG, su material y un prefab. **En las escenas se usa siempre el prefab**, que ya tiene el tamaño real, los pies en el suelo y mira hacia +Z.

| Carpeta | Qué es | Triángulos | Nombre en Meshy |
|---|---|---:|---|
| `guerrero_maza` | Guerrero con maza: hombre corpulento con calavera al hombro | 6.941 | Barbarian Warlord with Warhammer |
| `lancero` | Lancero: hombre delgado con pluma y pintura de guerra | 8.983 | Tribal Warrior in Traditional Regalia |
| `maza_a` | Maza de piedra con pinchos, para el guerrero | 286 | Fantasy Claymore Sword with Spiked Mace Pommel |
| `raptor` | Velocirraptor rojo con rayas y cresta | 6.460 | Firejaw Saber-Tooth Lizard |
| `gallimimus` | Gallimimus naranja de cuello largo | 6.146 | A Majestic Raptor Stance |
| `triceratops` | Triceratops azul con dibujos morados | 6.424 | Neon-Runed Armored Rhino Beast |

## Qué les falta

- **No tienen esqueleto ni animaciones,** salvo el raptor y el gallimimus (ver abajo).
- **El guerrero y el lancero van con las manos vacías.** La maza está aparte y la lanza no está hecha.

## Modelos animados

| Archivo | Esqueleto | Huesos | Metros por segundo a los que Run no patina |
|---|---|---:|---:|
| `raptor/raptor_propio.fbx` | Hecho de cero en Blender | 27 | 4,5 |
| `raptor/raptor_meshy.fbx` | El de Meshy, más mandíbula | 63 | 5,0 |
| `gallimimus/gallimimus_meshy.fbx` | El de Meshy, más mandíbula | 49 | 5,7 |

Los tres llevan los clips Idle (2 s, bucle), Run (0,6 s, bucle, sin avanzar), Attack (0,8 s; muerde a los 0,43 s) y Death (1,2 s). Ya tienen el tamaño real, los pies en el suelo y miran hacia +Z. Usan el material de su carpeta.

Los genera `herramientas/animar_dinosaurios.py` con Blender 5.3; cómo usarlo está al principio del archivo. Los esqueletos de Meshy se descargan de su web, del modelo que lleva el icono de animación.

## Qué no se ha traído

- El bárbaro original («Barbarian Warrior»): tiene 2 millones de triángulos y su archivo pesa 96 MB.
- El bárbaro de pocos polígonos («Barbarian Warrior Low Poly») y el tribal descalzo («Native Warrior in Tribal Regalia»), descartados por decisión de la persona.
- La otra versión de la maza, casi idéntica, descartada por decisión de la persona.
- Las versiones sin color de estos mismos modelos.
- Los seis modelos de muestra que Meshy pone en todas las cuentas.

Siguen en la cuenta de Meshy.

## Licencia

Hechos con un plan de pago de Meshy. Según el apartado 3.2 de sus [condiciones](https://www.meshy.ai/terms-of-use), consultadas el 1 de enero de 2027, son de quien los crea y no hace falta citar a Meshy. Las imágenes de partida tienen que ser propias o con permiso. No se pueden usar para entrenar una IA que compita con Meshy.

## Tamaño y orientación

Están en la lista `Figuras` de `Assets/Editor/EscenaPrueba.cs`. Tras cambiarlos, pulsa en Unity el menú **Primal Defense > Rehacer escena de prueba**, que rehace los prefabs y la escena. Son provisionales el largo del gallimimus (5,5 m) y el alto de la maza (1,1 m), que no están en `Spec.md`.
