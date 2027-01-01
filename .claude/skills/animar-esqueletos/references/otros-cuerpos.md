# Personas y animales de cuatro patas

**Todavía no se ha hecho ninguno con este método.** El orden de trabajo y las comprobaciones valen; los movimientos hay que escribirlos. Haz uno, enséñalo y entonces actualiza esta página con lo aprendido.

## Qué se aprovecha de `animar_dinosaurios.py`

- **Igual:** `cargar_meshy` (sin la parte de la boca), `curva`, `c`, `onda`, la clase `Suelo`, las medidas de `animar`, `fotos` y `exportar`.
- **Distinto:** los nombres de los huesos, `Poses.pata` y las cuatro animaciones.

Hazlo en un programa nuevo al lado. Si los dos acaban compartiendo mucho, saca lo común a un tercer archivo, y comprueba que el raptor y el gallimimus dan las mismas medidas que antes.

`inspeccionar_modelo.py` sí vale para cuadrúpedos: se probó con el triceratops. Meshy les pone nombres (`frontUpr.L`, `rearLwr.R`, `tail1`, `jaw`) en vez de números, y ese ya trae mandíbula. Sus huesos salen dibujados como palitos verticales: fíate de dónde empieza cada uno, no de hacia dónde apunta.

## Personas

- Pata de dos tramos (muslo y espinilla) más el pie; la rodilla dobla hacia delante. Los codos necesitan el mismo cuidado que las rodillas.
- El arma va aparte y cuelga de un hueso de la mano. Comprueba que no atraviesa el cuerpo en ningún fotograma.
- `LARGO` mide de nariz a cola: para una persona hay que ajustar por altura, 1,8 m.
- Mira si Meshy ya ofrece la animación antes de escribirla. Gasta créditos: pide permiso.

## Cuatro patas

- Dos pares de patas, cada uno con su largo. El plano de doblez se saca de la postura de reposo de cada pata, no se supone.
- El paso cambia con la velocidad: al andar hay siempre dos o tres pies en el suelo; al trotar van en diagonal.
- Un animal pesado no salta: el triceratops ataca bajando la cabeza y embistiendo con los cuernos.
