export default {
  nombre: 'Corazón',
  descripcion: '+1 vida máxima y te curas 2',
  aplicar(jugador) {
    jugador.vidaMax += 1;
    jugador.vida = Math.min(jugador.vida + 2, jugador.vidaMax);
  },
};
