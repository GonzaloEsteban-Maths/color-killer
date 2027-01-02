# La Boca de la Marea — Diseño del mapa principal

> **Estado:** propuesta de diseño (Fase 2). Todavía **no** hay código, escenas ni cambios en `Spec.md`.
> **Plano cenital:** [la-boca-de-la-marea.svg](file:///C:/Users/Gonzalo/Desktop/Collor%20killer/docs/mapas/la-boca-de-la-marea.svg)
> **Tono confirmado:** Paleolítico puro (fiel a `Spec.md`). **Azul claro solo para la tribu.** Sin morado en efectos.
> **Relación con las reglas actuales:** este mapa añade **recursos y objetivos en el mapa** (arrecifes, nidos y faro/atalayas), aprobados para este diseño como ampliación de `Spec.md`.

---

## 1. Idea central e historia visual

**En una frase:** cada cierto tiempo la marea inunda la enorme llanura central y convierte un campo abierto en tres diques estrechos de basalto —barriendo lo construido en la arena baja y aislando islotes con nidos enemigos que solo se pueden asaltar en bajamar.

**Historia que se entiende sin texto:**
- La tribu vive encaramada en un **peñón seco con forma de cráneo de coloso marino** al oeste.
- En la línea alta de espuma hay **pilotes de amarre comidos por la sal**, **balsas primitivas encalladas** y **costillas gigantes medio enterradas**: no es un páramo vacío, sino un arrecife sagrado que el mar reclama cada día.
- Tres **monolitos de piedra clara con franjas pintadas** (ocre, óxido, carbón y turquesa) miden el nivel del agua sin necesidad de leer un menú.
- Al otro lado de la ensenada, los dinosaurios anidan en tres islotes del arrecife y entran por tres bocas de costa abiertas al mar profundo.

---

## 2. Dimensiones medidas en anchos de escuadrón

Según [formaciones.gd](file:///C:/Users/Gonzalo/Desktop/Collor%20killer/referencia_godot/juego/formaciones.gd) y [valores-del-juego.md](file:///C:/Users/Gonzalo/Desktop/Collor%20killer/docs/valores-del-juego.md) (`12 u Godot = 1 casilla = 1 m`):

- **Unidad de diseño `1 E` = `9 m`** (ancho de 5 guerreros con maza en **Línea**: `5 × 1,50 m + 4 × 0,33 m` de holgura = `8,83 m`).

| Referencia real del juego | Ancho real | En `E` |
|---|---:|---:|
| 5 guerreros en **Línea** (referencia) | 8,83 m | **~1,0 E** |
| 5 guerreros en **Grupo** (3×2) | 5,17 m | 0,57 E |
| 3 Guardianes de Hueso en **Línea** | 5,67 m | 0,63 E |
| 2 jinetes de raptor en **Línea** | 5,00 m | 0,56 E |
| 1 jinete de mamut | 3,67 m | 0,41 E |
| Varios escuadrones en **Muro** | 7,5 – 20 m | 0,83 – 2,22 E |
| **Sarka, la Matriarca** (choque) | 9,33 m | **1,04 E** |
| Trozo de muralla / puerta | 8 m / 4 m | 0,89 E / 0,44 E |

### Medidas del mapa (`216 × 144 m` = `24 E × 16 E`, proporción 3:2)

| Elemento | Medida en metros | En `E` | Nota de maniobra / combate |
|---|---|---|---|
| **Mapa total** | `216 × 144 m` | **24 E × 16 E** | Comparable a `La selva` (200×112 m), más alto para lucir la cuenca |
| **Peñón del Cráneo** (poblado) | `66 × 74 m` (libre chozas `52 × 52 m`) | `7,3 × 8,2 E` (libre `5,8 × 5,8 E`) | Caben la Hoguera (`8 m`) y todas las chozas con margen para caminar (en línea con `valores-del-juego.md`: `51,6 × 43,6 m`) |
| **Cuello del Dique Norte** (2 tramos) | `12 m` de ancho | **1,33 E** | Sarka cabe; cierre barato (1,5 trozos = 30 madera) |
| **Cabeza del Dique Norte** | `16 m` de ancho | **1,78 E** | Permite girar y apoyar la Atalaya Norte |
| **Espolón Oeste** (Dique Central) | `18 × 33 m` | **2,0 × 3,7 E** | Plaza de contención frontal junto al Monolito M1 |
| **Garganta Central** (corte inundable) | `26 × 28 m` | **2,9 × 3,1 E** | Se convierte en mar en pleamar y parte el mapa |
| **Islote del Muelle** | `28 × 20 m` | **3,1 × 2,2 E** | Caben varios escuadrones o un pequeño fortín aislado |
| **Dique Sur** (cuerpo / Vado) | `16 m` / `20 m` | **1,78 E** / **2,22 E** | Flanqueable; muralla cara (2–3 trozos = 40–60 madera) |
| **Cuenca Norte** (bajamar) | `106 × 30 m` | **11,8 × 3,3 E** | Maniobra completa en **Muro**, **Cuña** y **Círculo** |
| **Cuenca Sur** (bajamar) | `108 × 28 m` | **12,0 × 3,1 E** | Abierta para jinetes de raptor y emboscadas |
| **Atalaya Norte** (`+6 m`) | `20 × 14 m` | **2,2 × 1,56 E** | Espacio para 2 escuadrones de arqueros + 1 torreta |
| **Atalaya Central y Sur** (`+6 m`) | `16 × 12 m` | **1,78 × 1,33 E** | 1–2 escuadrones de arqueros o 1 torreta |
| **Rampas anchas** (tribu y dinosaurios) | `10 – 12 m` | `1,1 – 1,33 E` | Transición fluida entre diques y arena baja |
| **Rampas de atalaya** (solo tribu) | `5 – 6 m` | `0,56 – 0,67 E` | Visualmente distintas (borde hueso claro, estrechas) |
| **Recorrido Boca → Hoguera** | `176 – 198 m` | `19,5 – 22 E` | **15,8 – 17,7 s** a `11,17 m/s` (igual que `La selva`) y ~12 s para gallimimus |

**Regla de cámara fija 45° (mirando desde el Sur):** el borde **Sur** no tiene ninguna pared ni acantilado alto (`+9 m` solo al NO y N). La **Atalaya Sur** está colocada en el **lado norte del Dique Sur** (`y = 92..104`), así nunca tapa el paso principal (`y = 106..122`) ni a las tropas que defienden la costa.

---

## 3. Zonas del mapa y decisiones que plantean

Origen `(0, 0)` en la esquina **Noroeste** (igual que [la-boca-de-la-marea.svg](file:///C:/Users/Gonzalo/Desktop/Collor%20killer/docs/mapas/la-boca-de-la-marea.svg)).

### A. Peñón del Cráneo (`z = +3 m`, siempre seco) — Centro `(36, 72)`
- **Qué es:** el claro del poblado. Aquí van la **Gran Hoguera** (`8 m`, 1.800 vida, alcance `17 m`) y la zona libre para las chozas (`x = 10..62, y = 46..98`, es decir, `52 × 52 m`). Tiene 3 salidas (N, E, S) y una plaza de reunión en `(66–74, 65–79)`.
- **Decisión:** *¿cómo repartes las chozas sabiendo que la Hoguera no llega a los diques?* Si agrupas todo atrás proteges economía y madera, pero dejas la boca del Espolón Oeste sin cobertura; si adelantas chozas, facilitas la defensa temprana pero te expones a paquicefalosaurios y Cuerno Rojo.

### B. Dique Norte — *La Calzada del Colmillo* (`z = +3 m`, siempre seco)
- **Qué es:** arco largo en el norte desde `(58, 42)` hasta el **Arco Norte** `(212, 29)`, con dos cuellos estrechos de `12 m` (`1,33 E`) y dos rampas anchas hacia la Cuenca Norte.
- **Decisión:** *¿cierras barato y olvidas el norte o inviertes en la Atalaya?* Cerrarlo con muralla + puerta cuesta solo **~30 madera**, la defensa más económica del mapa —pero si los dinosaurios ven abierto el centro o el sur en bajamar, rodearán el muro por la Cuenca Norte. Si subes arqueros a la Atalaya Norte, cubres dique y cuenca (+15 % daño), pero quedas expuesto a pterodáctilos en pleamar.

### C. Dique Central — *El Espinazo Partido* (`z = +3 m`, cortado por la marea)
- **Qué es:** el eje más corto hacia la Hoguera, dividido en tres tramos: **Espolón Oeste** (`x = 65..98`), **Garganta Central inundable** (`x = 98..124`, `26 m`) e **Islote del Muelle** (`x = 124..152`, siempre seco), más un banco inundable hasta el **Nido 2** y la **Boca del Arrecife** (`212, 72`).
- **Decisión:** *¿fortificas el Islote del Muelle sabiendo que quedará aislado en pleamar?* Tener un puesto avanzado allí corta el mapa en dos y da acceso al **Faro del Muelle** (`(138, 72)`), pero cualquier tropa o choza-torreta que dejes allí no puede recibir refuerzos terrestres durante la pleamar. En bajamar, además, la Garganta es una autopista recta para gallimimus y triceratops hacia la Hoguera.

### D. Dique Sur — *La Lengua de Sal* (`z = +3 m`, siempre seco)
- **Qué es:** el camino más ancho y abierto (`16–20 m`, `1,8–2,2 E`) hasta **Los Pilotes Rotos** (`212, 115`), con un ligero ensanche en el **Vado de los Pilotes** (`x = 112..140`).
- **Decisión:** *¿gastas mucha madera en murallas largas o defiendes con cuerpos?* Cerrarlo cuesta **40–60 madera** y los anquilosaurios encuentran hueco fácil. Es el flanco perfecto para jugar **en formación móvil** (Guardianes de Hueso + lanceros + jinetes de raptor) apoyándose en la **Atalaya Sur** (`(96, 98)`).

### E. Las 3 Atalayas (`z = +6 m`, solo tribu, rampas estrechas)
- **Atalaya Norte** `(96..116, 6..20)`: barre el cuello norte (`y = 22..34`) y la orilla de Cuenca Norte.
- **Atalaya Central** `(78..94, 47..59)`: cubre la Garganta Central (`x = 98..110`) y el hombro norte del Espolón Oeste.
- **Atalaya Sur** `(88..104, 92..104)`: doble alcance (Dique Sur al sur y Cuenca Sur / salida del Muelle al norte) sin tapar la vista a 45°.
- **Decisión:** *¿pones arqueros arriba (ventaja de +15 % de daño e inmunidad total a enemigos de tierra) o los guardas abajo junto a tus hechiceros?* En pleamar, los pterodáctilos cruzan directo sobre el agua hacia cualquier atalaya aislada: dejar tiradores solos arriba es un regalo para ellos si no subes lanceros o una torreta.

### F. Cuenca Norte y Cuenca Sur (`z = 0 m`, Arena Baja inundable)
- **Qué es:** las dos enormes llanuras abiertas (`~106 × 30 m` cada una) que **desaparecen bajo el agua en pleamar**. Aquí se permite construir murallas y trampas **con aviso visual turquesa** (*«Se inunda en pleamar»*).
- **Decisión:** *¿inviertes en obras de usar y tirar (estacas/fosos/muros de una ronda) para dominar la bajamar, o guardas toda la madera para los diques secos?* Además, en combate abierto las formaciones en **Muro** y **Cuña** lucen aquí como en ningún otro sitio — pero cada segundo que te quedas abajo arriesgas que te pille la subida.

### G. Los 3 Nidos de islote *(objetivos destruibles, se atacan en combate)*
Siguen vivos hasta que la tribu los destruye. **Conservan el daño recibido entre oleadas** (si no da tiempo a tumbar uno en una oleada, se remata en la siguiente). Cada uno tiene un pequeño grupo fijo de 3–4 raptores guardianes que no lo abandona.

| Nido | Posición | Vida aprox. | Si sigue vivo (desde su oleada) | Recompensa al caer | Bonus permanente del islote |
|---|---|---:|---|---|---|
| **N1. La Costilla** | `(148, 49)` | 250 | Oleada 2+: **+6 raptores** por oleada | **+50 huesos, +60 carne** | Baliza de ruta: revela siempre las manadas del **Arco Norte** |
| **N2. El Espinazo** | `(168, 72)` | 400 | Oleada 4+: **+1 triceratops** (o **+2 pterodáctilos** en ronda aérea) | **+70 huesos, +60 carne, +40 madera** | Libera el **Faro del Muelle** (`138, 72`): revela **todas las entradas** y quita la lentitud de arena húmeda cerca del Muelle |
| **N3. Bajo Sur** | `(146, 94)` | 300 | Oleada 3+: **+6 raptores, +2 gallimimus** por oleada | **+40 huesos, +80 carne** | Solar seco de piedra: habilita construir **1 torreta permanente** a prueba de marea |

*(Los números de vida y recompensas son provisionales, listos para ajustar tras la prueba en bloques grises.)*

### H. Los 4 Arrecifes de recursos *(solo recogibles en bajamar, durante el combate)*
Para recoger uno, un escuadrón aliado debe permanecer **4 s** sobre el arrecife (una barra circular discreta lo marca). **No** se recogen en preparación: sacar tropas a por ellos exige debilitar la línea defensiva durante unos segundos.

| Arrecife | Posición | Botín base | Riesgo |
|---|---|---|---|
| **A1. Vértebra Oeste** | `(104, 46)` | +30 madera **o** +25 huesos (sorteo) | **Bajo** (cerca de Atalaya Central y Espolón) |
| **A2. Balsa Varada Norte** | `(128, 53)` | +50 madera | **Medio** (centro de Cuenca Norte, junto a N1) |
| **A3. Esqueleto Bajo Sur** | `(116, 92)` | +45 huesos | **Medio** (ruta de flanqueo de gallimimus) |
| **A4. Costillar del Este** | `(168, 92)` | +60 huesos + 70 carne | **Alto** (pegado a las entradas del este y N3) |

### I. Los 3 Monolitos de Marea (`M1`, `M2`, `M3`)
Ubicados en `(78, 72)`, `(118, 39)` y `(122, 101)`. Son **solo relojes visuales en el mapa** (sin texto): llevan 4 franjas horizontales pintadas que se humedecen/oscurecen conforme se acerca la subida. `M1` está justo delante del punto de reunión para verse desde el primer fotograma.

---

## 4. Reglas exactas de la marea (claras y sin frustración)

| Fase | Qué nota el jugador | Dificultad de programar |
|---|---|---|
| **Bajamar** | Arena clara y seca. Cuencas, arrecifes y nidos transitables. | **Baja** |
| **Aviso (15 s antes)** | Franja roja/turquesa húmeda en los monolitos, ola de espuma en el borde este y sonido de cuerno/mar creciente. Sin carteles que tapen la pelea. | **Baja** |
| **Subida / Bajada (8 s)** | **Agua somera:** todas las unidades terrestres van al **65 % de velocidad** y levantan espuma al pisar. Aún da tiempo a escapar (`~18 m` incluso para guerreros). | **Media** |
| **Pleamar** | Cuencas, Garganta Central y banco este quedan **bloqueados** en el mapa de caminos. Toda obra o trampa dejada en arena baja **se pierde** (en pruebas de bloques grises: sin devolución). | **Alta** (mapa de paso dinámico + recalcular rutas sin tirones) |
| **Unidades atrapadas en pleamar** | **No mueren de golpe.** La corriente las empuja al suelo seco más cercano (si están junto a un islote de Nido, quedan **varadas allí** hasta la bajamar). Tribu: **20 % de daño + 2 s de desorden**; raptores/gallimimus: **30 % y pierden la carrera**; pesados: **15 % y pierden la embestida**. **Pterodáctilos: inmunes.** | **Media** |

*Nota de rendimiento:* en lugar de recalcular mallas de navegación complejas en tiempo real, basta con tener **dos mapas de paso precalculados** (Bajamar y Pleamar, como un `paso.png` doble) y conmutar entre ellos en el instante en que termina la transición de 8 s. Es rapidísimo incluso con **1.000 unidades**.

---

## 5. Evolución del mapa por oleadas

Al empezar cada partida se sortea la **Variante A** (tabla inferior) o la **Variante B** (invierte pleamar/bajamar en las oleadas 4–7) y qué dos arrecifes aparecen en cada ronda de bajamar. **El jugador siempre ve el estado de la próxima oleada en los Monolitos y el agua durante la preparación.**

| Oleada | Marea (Variante A) | Arrecifes | Nidos activos | Qué cambia en el juego |
|---|---|---|---|---|
| **1. Primeras huellas** | Bajamar fija | A1, A3 | — (dormidos) | Aprendes el terreno abierto y decides si salir ya por el primer botín o tantear un nido |
| **2. La manada** | Bajamar fija | A1, A2 | N1 (+6 raptores) | Primera presión por salir: cada ronda con N1 vivo regala raptores extra |
| **3. Ataque dividido** | Bajamar → aviso al final | A1, A3 | N1, N3 | Última oportunidad de rematar un nido antes de la primera pleamar. **Bendición #1 (tropa)** |
| **4. La embestida** | **Pleamar fija** | — | N1, N2, N3 | El Espinazo se corta; llegan **pterodáctilos** volando sobre el agua hacia las atalayas |
| **5. Cuerno Rojo** | Bajamar fija | A1, A3 | Según queden | **Cuerno Rojo** cruza el mapa abierto (o el dique); las trampas bajas vuelven a ser viables |
| **6. La contraofensiva** *(avalancha)* | **Pleamar fija** | — | Según queden | 80 enemigos comprimidos en solo dos diques. **Bendición #2 (héroe)** |
| **7. La estampida** *(terrestre)* | Bajamar fija | A1, A3 | Según queden | 120 enemigos terrestres sin voladores: **el gran momento de las formaciones en Muro** y del asalto final a los nidos |
| **8. La emboscada** *(+12 s desfase)* | **Bajamar → Pleamar (a los 30 s)** | A2, A4 | Según queden | **Primera subida en vivo:** la segunda tanda entra justo con el aviso de espuma. Anquilosaurios buscan torretas |
| **9. El asedio** *(13 triceratops)* | **Pleamar → Bajamar (a los 35 s)** | A1, A3 (tras bajar) | Según queden | Empieza cercado y a mitad de pelea se abre el mapa entero. **Bendición #3 (poder)** |
| **10. La gran horda** *(216 en.)* | **Bajamar → Pleamar (30 s) → Bajamar (65 s)** | A2, A4 | Según queden | Clímax total de 216 enemigos cambiando de abierto a embudo y de nuevo a abierto |
| **11. Sarka, la Matriarca** | **Ciclo cada 35 s** (15 s aviso incl.) | — | Según queden | Si sube la marea, los refuerzos del Centro se desvían a Norte y Sur mientras contienes a Sarka |

---

## 6. Dos estrategias opuestas (ambas viables)

1. **Bastión de la línea seca:** cero obras en arena baja; murallas permanentes + puertas en los dos cuellos de `12 m` del Dique Norte (30 madera) y en el hombro del Espolón Oeste; torretas y arqueros subidos a las tres Atalayas. Aguanta sin sustos la pleamar y la avalancha de la oleada 6, a cambio de renunciar a los arrecifes y sufrir el goteo extra de los nidos vivos.
2. **Marea roja (incursión y campo abierto):** poca madera en muros permanentes; prioridad a escuadrones móviles (guerreros, lanceros, jinetes de raptor, Ruk) y trampas baratas en arena baja. Cada bajamar barre A1–A4 y ataca N1–N3 para ahogar los refuerzos y cobrar montañas de hueso y madera —corriendo el riesgo constante de que una subida de marea parta al ejército o que los pterodáctilos castiguen una base poco fortificada.

---

## 7. Paleta, iluminación y piezas 3D low poly

### Paleta (fiel a `Spec.md`: azul claro exclusivo de la tribu, sin morado)

| Uso | Sombra | Medio | Luz |
|---|---|---|---|
| **Arena seca (bajamar)** | `#7A6446` | `#A68B66` | `#C8AE82` |
| **Arena húmeda (franja de aviso)** | `#3D3022` | `#5C4A33` | `#7A6446` |
| **Agua somera / espuma** | `#4E8A8A` | `#8CB8B2` | `#E6E4D4` |
| **Agua profunda (pleamar y borde)** | `#1D3F48` | `#2C5D68` | `#3D7C84` |
| **Diques y Peñón (basalto `z = +3 m`)** | `#3A3531` | `#574F49` | `#7A7065` |
| **Atalayas (`z = +6 m`)** | `#4B4036` | `#7D6E5E` | `#A89783` |
| **Huesos y fósiles** | `#8F7F62` | `#CDBD98` | `#F0E6C8` |
| **Nidos enemigos** | `#541B20` | `#913128` | `#C85A32` |
| **Pintura rupestre (monolitos)** | `#3E2820` | `#C2402E` | `#D89748` |
| **Tribu (referencia)** | `#2F6FC4` | `#4F92DC` | `#8CC8F5` |

- **Iluminación:** un único sol arriba a la izquierda (noroeste, ~40° de altura, `#FFF1D0`), sombras nítidas hacia abajo a la derecha (relleno frío sutil `#24353C`). En pleamar el ambiente se enfría apenas un 5–8 % (sin oscurecer jamás las barras ni las siluetas). Fuego de la hoguera y balizas con emisión propia (`#FF942E / #FFE27A`).
- **Trazado en 8 direcciones:** todos los tramos principales de diques, rampas y atalayas siguen ejes H/V/45° con esquinas ligeramente suavizadas, respetando `Spec.md`.

### Lista de piezas 3D reutilizables (low poly, triángulos grandes — ~18 piezas)

| Familia | Pieza | Uso | Triángulos aprox. |
|---|---|---|---:|
| Terreno | `bloque_basalto_recto` (8×8 m, 3 m alto) | Diques, Peñón, Islote del Muelle | 24–40 |
| Terreno | `bloque_basalto_diag` (8×8 m, corte 45°) | Tramos diagonales en 8 direcciones | 28–44 |
| Terreno | `rampa_ancha_arena` (16×8 m) | Subidas para tribu y dinosaurios | 32–48 |
| Terreno | `rampa_atalaya` (6×8 m) | Subidas estrechas solo para la tribu | 24–36 |
| Terreno | `bloque_atalaya_borde` (8×8 m) | Paredes de `+6 m` con hierba colgante | 36–52 |
| Terreno | `acantilado_fondo` (16×16 m) | Encuadre NO/N (`+9 m`, solo decorado) | 40–70 |
| Terreno | `malla_arena_baja` | Cuenca completa con color de vértice seco/húmedo | 400–800 |
| Agua | `plano_agua_marea` | Malla única que sube/baja en `Y` con espuma | 200–400 |
| Clave | `monolito_marea` (4×4×7 m) | M1, M2, M3 con 4 franjas pintadas | 80–120 |
| Clave | `nido_dinosaurios` (3 estados) | Intacto, dañado, destruido (N1–N3) | 180–260 |
| Clave | `baliza_hueso` | Faro del Muelle y baliza de N1 | 90–140 |
| Historia | `vertebra_gigante` (3 tamaños) | Arrecife A1, borde del Peñón y arena | 60–110 |
| Historia | `costillar_titan` | Arrecife A4 y silueta del Peñón | 140–220 |
| Historia | `balsa_varada` | Arrecife A2 y línea de espuma | 120–180 |
| Historia | `pilote_amarre` | Vado de los Pilotes y línea de pleamar | 24–40 |
| Historia | `monton_recurso` (hueso / madera / carne) | Indicador de botín recogible | 60–100 |
| Adorno | `palmera_costera` / `arbusto_salino` (2 var.) | Solo en `+6 m` y `+9 m`, nunca tapan rutas | 80–160 |
| Adorno | `roca_baja_musgo` (3 var.) y `conchas_plano` | Orillas y transición del poblado | 12–48 |

*(Efectos nuevos como la espuma al pisar agua somera, el oleaje de empuje, la destrucción de nidos o la recogida de arrecifes requerirán antes su ficha aprobada según [como-anadir-efectos.md](file:///C:/Users/Gonzalo/Desktop/Collor%20killer/docs/como-anadir-efectos.md).)*

---

## 8. Resumen de mecánicas nuevas a programar

| Mecánica | Dificultad | Motivo / nota |
|---|---|---|
| Dos mapas de paso precalculados (Bajamar / Pleamar) + cambio en vivo | **Alta** | Clave para que 500–1.000 unidades no se atasquen ni tiren los FPS |
| Empuje a orilla + daño leve al quedar atrapado en pleamar (sin matar de golpe) | **Media** | Evita la frustración de perder escuadrones por un segundo de retraso |
| Destrucción / desactivación de obras en arena baja + aviso turquesa al construir | **Media** | Conecta la madera y las trampas existentes con el ciclo de marea |
| Nidos destruibles que generan refuerzos, conservan daño y liberan bonus | **Media** | Incluye grupo fijo de 3–4 guardianes y los 3 premios de islote |
| Arrecifes recogibles (4 s quieto en bajamar) + sorteo A/B por partida | **Baja** | Incentivo sencillo de salida sin crear un sistema de recolección completo |
| Monolitos de marea + aviso visual/sonoro 15 s antes | **Baja** | Hace legible el reloj desde cualquier punto del mapa sin añadir HUD |
| Agua somera (65 % velocidad durante 8 s) | **Baja** | Ventana justa de retirada durante la subida |
| Formaciones que se colocan en marcha sin perder velocidad (*Imperium 3*) | **Media** | Pendiente en Unity; imprescindible probarla pronto en los diques de 12–16 m |

---

## 9. Orden de construcción (empezando por bloques grises)

1. **Bloque gris v1 — Escala y legibilidad (sin marea ni nidos):**
   Cajas grises a `0 / 3 / 6 / 9 m`, hoguera provisional (`8 m`) y 3 entradas. Meter 100, 500 y 1.000 unidades en formación y verificar: *¿caben en los pasos de `12 m` y `16 m` sin atascarse? ¿la cámara fija de 45° deja ver todo el Dique Sur y las rampas? ¿se reconoce la silueta al instante?*
2. **Bloque gris v2 — Ciclo de marea jugable:**
   Plano semitransparente que sube/baja, doble mapa de paso (Bajamar/Pleamar), aviso de 15 s en los 3 monolitos, 8 s de agua somera lenta, empuje a la orilla y borrado de obras en arena baja. **Probar oleadas 4, 6, 8 y 9:** si la marea frustra en lugar de emocionar, ajustar tiempos, ancho de la Garganta y daño del oleaje aquí mismo antes de seguir.
3. **Bloque gris v3 — Nidos, Faro y Arrecifes:**
   Añadir los 3 cubos rojos (N1–N3 con refuerzos y daño persistente), el rombo del Faro del Muelle y los 4 arrecifes (A1–A4). **Prueba de equilibrio:** jugar una partida con *Bastión de la línea seca* y otra con *Marea roja*; comprobar que **ambas se sienten divertidas y competitivas**.
4. **Prueba de especies y rendimiento:**
   Meter `Cuerno Rojo`, `anquilosaurios`, `paquicefalosaurios`, `gallimimus`, `pterodáctilos` y `Sarka`. Vigilar que los anquilosaurios no se bloqueen mirando una torreta aislada en pleamar y medir **60 FPS con el cargador puesto** (100, 500 y prueba de carga hasta 1.000).
5. **Piezas 3D low poly e iluminación:**
   Sustituir las cajas por las ~18 piezas modulares, ajustar sol arriba-izquierda y contraste arena/basalto/tribu (revisando que el triceratops deje de ser azul, pendiente en `docs/estado-migracion.md`).
6. **Historia visual y efectos aprobados:**
   Colocar fósiles, balsas, pilotes y flora solo en zonas altas. Redactar y aprobar las fichas de espuma, ola de marea, destrucción de nidos y recogida de arrecifes antes de programarlos.
