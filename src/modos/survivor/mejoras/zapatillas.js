export default {
  nombre: 'Zapatillas',
  descripcion: 'Te mueves un 12 % más rápido',
  aplicar(jugador) {
    jugador.velocidad *= 1.12;
  },
};
