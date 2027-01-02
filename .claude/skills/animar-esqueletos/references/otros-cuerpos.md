# Personas y animales de cuatro patas

**Cuatro patas: hecho con el triceratops. Personas: hecho con el guerrero de maza.**

## Cuatro patas

```bash
"$B" -b --factory-startup -P $K/animar_cuadrupedos.py -- triceratops carpeta andar.glb fotos
```

- **El andar es de Meshy y es gratis.** Viene con el esqueleto: se pide con `download_model` y `animation: "walking"`. Ese `.glb` ya trae modelo, huesos y pesos. Las demás animaciones de su biblioteca cuestan créditos.
- **Sus pies no pisan bien:** en el triceratops los de delante quedaban de 13 a 37 cm por encima del suelo y los de atrás se hundían 10 cm. El programa conserva ritmo, zancada, cuerpo y cola, y rehace el apoyo con una sola velocidad para los cuatro pies. En la ficha van los fotogramas en que pisa cada uno: son aquellos en que el pie empieza a ir hacia atrás.
- **No te fíes de los nombres de Meshy:** lo que llama `jaw` era el colgante del collar. Pinta qué vértices mueve cada hueso antes de usarlo.
- El plano de doblez sale de la postura de reposo de cada pata: los codos doblan hacia atrás y las rodillas hacia delante.
- Un animal pesado no salta: agacha los cuernos, embiste con los pies de atrás clavados y da la cornada hacia arriba. Golpea a los 0,30 s, que es la norma.
- Al morir cae sobre las patas de un lado. Esos pies tienen que resbalar hacia fuera antes de que llegue el cuerpo; si no, se aplastan o lo levantan.
- Después se vencen el cuello y la cola hacia ese lado. En la cola baja la base y la punta se tiende. La gola del triceratops estorba: girar más la cabeza la levanta del suelo; lo que la apoya es bajar el cuello y ladear un poco la cabeza.
- Al lado de las medidas de la skill, mira `patina`: lo bueno es 0,1 cm por fotograma. En la muerte del triceratops la piel se estira un 46 % en el 1 % peor, y no se nota.

`inspeccionar_modelo.py` sí vale para cuadrúpedos: se probó con el triceratops. Meshy les pone nombres (`frontUpr.L`, `rearLwr.R`, `tail1`, `jaw`) en vez de números. Sus huesos salen dibujados como palitos verticales: fíate de dónde empieza cada uno, no de hacia dónde apunta.

## Personas

```bash
"$B" -b --factory-startup -P $K/animar_personas.py -- guerrero_maza carpeta carpeta_glb fotos
```

- **Parte de cuatro animaciones de Meshy** (`andar`, `correr`, `ataque` y `muerte`, en `carpeta_glb`). Andar y correr vienen gratis con el esqueleto, que cuesta 5 créditos; las otras dos, 3 cada una. El programa las ajusta a los tiempos del juego, apoya los pies y pone las dos manos en el arma.
- **Para ir rápido,** añade al final los clips que quieras (`Attack Death`): solo los mide, no exporta, y se pueden lanzar a la vez.
- **Los dedos:** Meshy no los pone en modelos de caras cuadradas. El programa los cierra en la propia malla.
- **El arma** cuelga del hueso `arma`, hijo de la mano derecha, y va en la misma malla con su propio material. La mano izquierda la busca: si no llega, sube el agarre derecho.
- **Al morir la suelta** en los primeros fotogramas. Si la sigue sujetando, la muñeca se dobla de forma imposible.
- **Tumbado,** apoya el torso y no el punto más bajo: si no, el cuerpo flota sobre la calavera del hombro.
- El cuerpo se hunde hasta 6,8 cm al final de la muerte y la piel se estira hasta un 79 % en el 1 % peor. No se nota a la distancia del juego.
- En Unity, su línea de `Figuras` lleva `mano = "maza_a"` para que tome los dos materiales.
- Comprueba que el arma no atraviesa el cuerpo en ningún fotograma: el programa lo mide.
- `inspeccionar_modelo.py` escala por el largo de nariz a cola: en una persona, ajusta `LARGO` hasta que mida 1,8 m de alto.
