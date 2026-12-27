// Filas que caen con un hueco que se va moviendo de lado a lado.
const COLUMNAS = 9;

export default {
  nombre: 'Lluvia',
  pulsos: 32,
  alPulso(n, api) {
    if (n % 4 !== 0) return;
    const fila = n / 4;
    const hueco = Math.round((Math.sin(fila) * 0.5 + 0.5) * (COLUMNAS - 1));
    for (let columna = 0; columna < COLUMNAS; columna++) {
      if (columna === hueco) continue;
      api.disparar({ x: (columna + 0.5) * (api.ancho / COLUMNAS), y: -10, velocidad: 140, color: fila });
    }
  },
};
