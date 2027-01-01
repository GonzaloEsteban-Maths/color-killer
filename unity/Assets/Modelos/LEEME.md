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
| `raptor/raptor_meshy.fbx` | El de Meshy, más mandíbula | 63 | 5,0 |
| `gallimimus/gallimimus_meshy.fbx` | El de Meshy, más mandíbula | 49 | 5,7 |

Los dos llevan los clips Idle (2 s, bucle), Run (0,6 s, bucle, sin avanzar), Attack (0,8 s; muerde a los 0,43 s) y Death (1,2 s). Ya tienen el tamaño real, los pies en el suelo y miran hacia +Z. Usan el material de su carpeta. El prefab del raptor ya usa el suyo, con `raptor.controller`: un estado por animación, y empieza en Idle. El del gallimimus sigue con el modelo sin esqueleto.

Los genera `.claude/skills/animar-esqueletos/scripts/animar_dinosaurios.py` con Blender 5.3. El método completo está en `.claude/skills/animar-esqueletos/SKILL.md`. Los esqueletos de Meshy se descargan de su web, del modelo que lleva el icono de animación.

## Normas para modelos y animaciones

- **La unidad se tiene que seguir reconociendo.** Antes de cambiarla, apunta de tres a cinco rasgos que no se tocan. En el guerrero de maza: maza enorme con piedras, piel azul al hombro, moño con hueso y espalda encorvada.
- **El golpe cae a los 0,30 s y el ataque dura 0,60 s.** El daño lo decide la pelea, no la animación. La hoguera y las torretas tienen sus propios tiempos. Los ataques del raptor y del gallimimus (muerden a los 0,43 s de 0,8 s) todavía no lo cumplen.
- **Cuerpos creíbles:** codos y rodillas doblan solo hacia su lado y no pasan de unos 140°. Los pies no patinan.
- **Nada atraviesa nada:** se admiten roces de hasta 4 cm donde algo se apoya y de 1,5 cm en la cara. Mídelo en toda la animación y míralo a cámara lenta.
- **Niveles 2 y 3:** mismo cuerpo y esqueleto, con piezas añadidas.
- **Un solo material por unidad**, sin luces ni sombras pintadas en el color: la luz la pone Unity. Nada metálico.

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
