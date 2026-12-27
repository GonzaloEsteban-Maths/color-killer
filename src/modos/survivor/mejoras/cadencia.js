export default {
  nombre: 'Gatillo rápido',
  descripcion: 'Disparas un 15 % más rápido',
  aplicar(jugador) {
    jugador.cadencia *= 1.15;
  },
};
