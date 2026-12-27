// Dispara al enemigo mas cercano. Cada nivel anade dano.
import { anguloHacia } from '../../../nucleo/utiles.js';
import { efectos } from '../../../nucleo/sonido.js';

export default {
  nombre: 'Pistola',
  descripcion: 'al más cercano',
  espera: 0.45,
  disparar(api, nivel) {
    const objetivo = api.objetivo();
    if (!objetivo) return;
    api.disparar({ angulo: anguloHacia(api.jugador, objetivo), dano: 1 + (nivel - 1) * 0.6 });
    efectos.disparo();
  },
};
