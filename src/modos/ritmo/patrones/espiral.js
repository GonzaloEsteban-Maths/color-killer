// Tres brazos que giran, cada uno de un color.
export default {
  nombre: 'Espiral',
  pulsos: 48,
  alPulso(n, api) {
    for (let brazo = 0; brazo < 3; brazo++) {
      const angulo = n * 0.35 + (brazo * Math.PI * 2) / 3;
      api.disparar({ x: api.ancho / 2, y: 200, angulo, velocidad: 120, color: brazo });
    }
  },
};
