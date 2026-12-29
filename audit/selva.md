# Selva · Pruebas de progresión

## Segunda prueba · Más enemigos en fila india

La primera fila, con 88 enemigos en la décima, dejó a la hoguera con [1.750](datos/selva_fila_0,1,2.json) y [1.680](datos/selva_fila_0,2,1,3,4.json) puntos. Las tropas eliminaban con facilidad a los dinosaurios que iban llegando por separado.

Con la fila más compacta y 114 enemigos en la décima, [guerreros, lanceros y arqueros](datos/selva_reforzada_0,1,2.json) perdieron en la novena. La [estrategia mixta](datos/selva_reforzada_0,2,1,3,4.json) ganó con 1.470 de 1.800 puntos y sufrió diez bajas y la destrucción de una choza en la décima. Ambas usaron Fuerza. Son dos partidas con bendiciones diferentes y sin órdenes manuales. La dificultad aún depende mucho de la estrategia.

Las pruebas de órdenes comprobaron la espada, la persecución con clic izquierdo y derecho y la retirada. La prueba de selva comprobó los nuevos rangos, las estadísticas de los cinco héroes y la prioridad de los cazadores.

## Primera prueba de progresión

29 de diciembre de 2026 · Godot 4.8 · [Previsión de la oleada 9](capturas/selva_prevision.png) · [Muestra preparada de las cuatro variantes](capturas/selva_variantes.png)

La espera hasta el primer daño de la primera oleada bajó de 20,1 a 13,8 segundos. En la partida que intentó comprar las cinco chozas y eligió Fuerza, Sarka entró en combate a los 14,2 segundos, frente a los 38,6 anteriores. El conjunto de combates pasó de 441 a 374 segundos. El simulador apenas dedica tiempo a la preparación.

## Resultados

Cada fila enlaza con los datos por oleada. La columna de compras indica el orden de prioridad del robot. Puede quedarse sin recursos antes de reclutar todos los tipos. Las bajas cuentan tropas y edificios destruidos, incluida la hoguera. La primera serie solo registraba escuadrones caídos, por lo que faltan esas dos medidas.

| Serie | Prioridad de compra | Resultado | Hoguera de 1800 | Segundos | Bajas / edificios | Carne / huesos finales |
|---|---|---|---:|---:|---:|---:|
| [Antes](datos/selva_antes_0,1.json) | Guerreros, Lanceros | Victoria | 240 | 447 | — | 140 / 400 |
| [Antes](datos/selva_antes_0,2,1,3,4.json) | Guerreros, Arqueros, Lanceros, Hechiceros, Mamuts | Victoria | 790 | 441 | — | 140 / 40 |
| [Antes](datos/selva_antes_0,2.json) | Guerreros, Arqueros | Victoria | 625 | 415 | — | 206 / 360 |
| [Antes](datos/selva_antes_0,3.json) | Guerreros, Hechiceros | Derrota en 9 | 0 | 320 | — | 20 / 200 |
| [Antes](datos/selva_antes_0,4.json) | Guerreros, Mamuts | Derrota en 10 | 0 | 351 | — | 10 / 200 |
| [Antes](datos/selva_antes_0.json) | Guerreros | Derrota en 10 | 0 | 350 | — | 44 / 360 |
| [Sin rama](datos/selva_despues_0,1.json) | Guerreros, Lanceros | Derrota en 11 | 0 | 402 | 28 / 2 | 20 / 360 |
| [Sin rama](datos/selva_despues_0,2,1,3,4.json) | Guerreros, Arqueros, Lanceros, Hechiceros, Mamuts | Derrota en 11 | 0 | 382 | 21 / 3 | 40 / 0 |
| [Sin rama](datos/selva_despues_0,2.json) | Guerreros, Arqueros | Derrota en 9 | 0 | 300 | 16 / 4 | 70 / 240 |
| [Sin rama](datos/selva_despues_0,3.json) | Guerreros, Hechiceros | Derrota en 8 | 0 | 262 | 9 / 2 | 40 / 160 |
| [Sin rama](datos/selva_despues_0,4.json) | Guerreros, Mamuts | Derrota en 8 | 0 | 257 | 6 / 2 | 52 / 120 |
| [Sin rama](datos/selva_despues_0.json) | Guerreros | Derrota en 10 | 0 | 313 | 4 / 2 | 40 / 360 |
| [Fuerza](datos/selva_fuerza_0,1,2.json) | Guerreros, Lanceros, Arqueros | Victoria | 810 | 358 | 14 / 0 | 176 / 320 |
| [Fuerza](datos/selva_fuerza_0,1.json) | Guerreros, Lanceros | Victoria | 740 | 372 | 16 / 0 | 140 / 400 |
| [Fuerza](datos/selva_fuerza_0,2,1,3,4.json) | Guerreros, Arqueros, Lanceros, Hechiceros, Mamuts | Victoria | 610 | 374 | 13 / 0 | 140 / 40 |
| [Fuerza](datos/selva_fuerza_0,2.json) | Guerreros, Arqueros | Derrota en 9 | 0 | 288 | 13 / 4 | 58 / 240 |
| [Fuerza](datos/selva_fuerza_0,4,2.json) | Guerreros, Mamuts, Arqueros | Derrota en 10 | 0 | 317 | 6 / 2 | 10 / 120 |

## Interpretación

Las seis configuraciones que ignoraron la especialidad perdieron. Las tres victorias nuevas incluyeron lanceros entre las prioridades y eligieron Fuerza. Conviene comprobar con jugadores si descubren la elección al reclutar el tercer grupo, si encuentran utilidad a Fortaleza y si pueden superar la octava con mamuts o hechiceros. Las diferencias entre estrategias pueden depender del despliegue y de las bendiciones.

Una partida por fila, semilla 1, frente al poblado, primera bendición ofrecida, sin adelantar ni dar órdenes en combate. Las cartas varían incluso con la misma semilla porque cambia el consumo de números aleatorios. No se pueden estimar porcentajes de victoria con esta muestra. Fortaleza se probó en la comprobación de reglas y queda por comparar en partidas completas.

Para repetir la partida de tres chozas con Fuerza desde la carpeta del proyecto se puede ejecutar `godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s res://audit/selva.gd -- tipos=0,1,2 especializar=si semilla=1 carta=0`. Omitir `especializar=si` deja las chozas sin rama.
