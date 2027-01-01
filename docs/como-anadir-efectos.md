# Cómo añadir un efecto visual

Vale para efectos nuevos y para pasar a Unity los de [`efectos-visuales.md`](efectos-visuales.md).

## 1. Propón la ficha y espera

Antes de escribir código, enseña una ficha con: nombre, unidad, cuándo sale, qué se ve, cantidad de partículas, duración, técnica, coste estimado, qué pasa en una oleada masiva y alternativa más económica. Pregunta «¿Quieres que implemente este efecto?» con estas opciones: **A** sí · **B** más económico · **C** más espectacular · **D** no · **E** modificarlo.

**El silencio no es un sí.** Haz solo lo aprobado: si se aprueban chispas, no añadas también una estela.

## 2. Hazlo

- Colores de hueso, fuego, piedra, madera, sangre y polvo. Nada de morado (salvo el veneno del dilofosaurio), neón ni círculos difuminados.
- Lo normal es discreto; lo especial, llamativo; los jefes, espectaculares. Tropas, barras de vida y proyectiles se distinguen siempre.
- Todo pasa por un único gestor con topes, prioridades y piezas que se reutilizan. Ninguna unidad crea sus propias partículas ni luces. **El gestor de Unity aún no existe:** el primer efecto tiene que hacerlo.
- **La pelea no puede depender del efecto:** ni el daño, ni los tiempos, ni el azar.
- Un jefe tiene su propio efecto, hecho a su tamaño. No se estira el de otro.
- Lo que vibre o destelle respeta los Ajustes, y la sangre se tiene que poder quitar.

## 3. Pruébalo y mídelo

1. Comprueba que la misma batalla acaba igual con el efecto y sin él.
2. Míralo en el juego a la distancia normal: la pelea se tiene que entender.
3. Mide con 100 y 500 unidades, con y sin él, tres veces y alternando. Cuenta el resultado aunque sea malo y, si empeora, ofrece una versión más barata.

## 4. Apúntalo

Añádelo con sus medidas a `efectos-visuales.md`. Enseña el antes y el después **solo con datos medidos** y pide que lo prueben. Solo entonces propón el siguiente.
