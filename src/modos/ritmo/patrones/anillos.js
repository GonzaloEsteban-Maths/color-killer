// Anillos completos de un color: ponte de ese color o cuélate entre dos balas.
export default {
  nombre: 'Anillos',
  pulsos: 32,
  alPulso(n, api) {
    if (n % 4 !== 0) return;
    const anillo = n / 4;
    api.anillo({ x: api.ancho / 2, y: 180, cantidad: 16, giro: anillo * 0.2, velocidad: 110, color: anillo });
  },
};
