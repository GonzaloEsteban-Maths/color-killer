// Se acerca hasta cierta distancia y dispara balas de su color.
import { anguloHacia, distancia } from '../../../nucleo/utiles.js';

const DISTANCIA = 190;
const ENTRE_DISPAROS = 2.2;

export default {
  nombre: 'Tirador',
  desdeSegundo: 20,
  peso: 3,
  vida: 3,
  velocidad: 50,
  radio: 12,
  xp: 2,
  mover(e, dt, api) {
    const angulo = anguloHacia(e, api.jugador);
    if (distancia(e, api.jugador) > DISTANCIA) {
      e.x += Math.cos(angulo) * this.velocidad * dt;
      e.y += Math.sin(angulo) * this.velocidad * dt;
      return;
    }
    e.recarga = (e.recarga ?? 0.5) - dt;
    if (e.recarga <= 0) {
      e.recarga = ENTRE_DISPAROS;
      api.dispararEnemigo({ x: e.x, y: e.y, angulo, velocidad: 130, color: e.color });
    }
  },
};
